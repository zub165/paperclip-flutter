import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/paperclip_models.dart';

const String defaultPaperclipBaseUrl = kIsWeb ? '' : 'http://127.0.0.1:3100';

class PaperclipApiException implements Exception {
  const PaperclipApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class PaperclipApi {
  PaperclipApi({
    required this.baseUrl,
    this.token,
    http.Client? client,
    this.requestTimeout = const Duration(seconds: 20),
  }) : _client = client ?? http.Client();

  final String baseUrl;
  final String? token;
  final Duration requestTimeout;
  final http.Client _client;

  Map<String, String> get _headers {
    final headers = <String, String>{
      'accept': 'application/json',
      'content-type': 'application/json',
    };
    if (token != null && token!.trim().isNotEmpty) {
      headers['authorization'] = 'Bearer ${token!.trim()}';
    }
    return headers;
  }

  Uri _uri(String path) {
    final root = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    return Uri.parse('$root$path');
  }

  dynamic _decode(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isEmpty) return null;
      return jsonDecode(response.body);
    }
    if (baseUrl.isEmpty && response.statusCode == 404) {
      throw const PaperclipApiException(
        'No Paperclip server is running at this site. Open Settings and enter your server URL.',
      );
    }
    String message = 'Request failed (${response.statusCode})';
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map) {
        message = (decoded['error'] ?? decoded['message'] ?? message).toString();
      }
    } catch (_) {}
    throw PaperclipApiException(message);
  }

  String get _serverLabel => baseUrl.isEmpty ? 'this site' : baseUrl;

  Future<dynamic> _send(Future<http.Response> Function() request) async {
    final http.Response response;
    try {
      response = await request().timeout(requestTimeout);
    } on TimeoutException {
      throw PaperclipApiException('Paperclip server at $_serverLabel did not respond in time.');
    } on http.ClientException {
      throw PaperclipApiException('Cannot reach the Paperclip server at $_serverLabel. Check the URL in Settings.');
    }
    return _decode(response);
  }

  Future<dynamic> _get(String path) {
    return _send(() => _client.get(_uri(path), headers: _headers));
  }

  Future<dynamic> _post(String path, Object body) {
    return _send(() => _client.post(_uri(path), headers: _headers, body: jsonEncode(body)));
  }

  Future<dynamic> _patch(String path, Object body) {
    return _send(() => _client.patch(_uri(path), headers: _headers, body: jsonEncode(body)));
  }

  Uri routingControlUri([String path = '/status']) {
    final source = baseUrl.trim().isEmpty ? Uri.base : Uri.parse(baseUrl.trim());
    final host = source.host.isEmpty ? '127.0.0.1' : source.host;
    final scheme = source.scheme == 'https' ? 'http' : (source.scheme.isEmpty ? 'http' : source.scheme);
    return Uri(scheme: scheme, host: host, port: 11437, path: path);
  }

  Future<List<Company>> getCompanies() async {
    final data = await _get('/api/companies');
    if (data is! List) return const <Company>[];
    return data
        .whereType<Map>()
        .map((item) => Company.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<List<Issue>> getIssues(String companyId) async {
    final data = await _get('/api/companies/$companyId/issues?limit=200');
    if (data is! List) return const <Issue>[];
    return data
        .whereType<Map>()
        .map((item) => Issue.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<List<Agent>> getAgents(String companyId) async {
    final data = await _get('/api/companies/$companyId/agents');
    if (data is! List) return const <Agent>[];
    return data
        .whereType<Map>()
        .map((item) => Agent.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<List<IssueComment>> getComments(String issueId) async {
    final data = await _get('/api/issues/$issueId/comments?order=asc');
    if (data is! List) return const <IssueComment>[];
    return data
        .whereType<Map>()
        .map((item) => IssueComment.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<Map<String, dynamic>> getAgent(String agentId) async {
    final data = await _get('/api/agents/$agentId');
    if (data is Map) return Map<String, dynamic>.from(data);
    throw const PaperclipApiException('Agent details were not returned.');
  }

  Future<void> patchAgent(String agentId, Map<String, dynamic> body) async {
    await _patch('/api/agents/$agentId', body);
  }

  Future<void> clearAgentError(String agentId) async {
    try {
      await _post('/api/agents/$agentId/clear-error', <String, dynamic>{});
    } catch (_) {}
  }

  Future<List<AiConnection>> getAiConnections(String companyId) async {
    final data = await _get('/api/companies/$companyId/ai-connections');
    final rows = data is Map ? data['connections'] : data;
    if (rows is! List) return const <AiConnection>[];
    return rows
        .whereType<Map>()
        .map((item) => AiConnection.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<void> createAiConnection(String companyId, Map<String, dynamic> body) async {
    await _post('/api/companies/$companyId/ai-connections', body);
  }

  Future<RoutingStatus> getRoutingStatus() async {
    try {
      final response = await _client.get(routingControlUri(), headers: _headers).timeout(const Duration(seconds: 8));
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map) {
          return RoutingStatus.fromJson(Map<String, dynamic>.from(decoded), watcherReachable: true);
        }
      }
      if (response.statusCode == 401 || response.statusCode == 403) {
        return RoutingStatus.offline();
      }
    } on PaperclipApiException {
      rethrow;
    } catch (_) {}
    return RoutingStatus.offline();
  }

  Future<RoutingStatus> connectRouting({
    required String mode,
    String? llamaBaseUrl,
    String? connectionId,
    String? grantId,
  }) async {
    final response = await _client
        .post(
          routingControlUri('/connect'),
          headers: _headers,
          body: jsonEncode({
            'mode': mode,
            if (llamaBaseUrl != null && llamaBaseUrl.trim().isNotEmpty) 'llamaBaseUrl': llamaBaseUrl.trim(),
            ?connectionId: connectionId,
            ?grantId: grantId,
          }),
        )
        .timeout(const Duration(seconds: 45));
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body);
      if (decoded is Map) {
        return RoutingStatus.fromJson(Map<String, dynamic>.from(decoded), watcherReachable: true);
      }
    }
    String message = 'Could not switch AI routing (${response.statusCode})';
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map && decoded['error'] != null) message = decoded['error'].toString();
    } catch (_) {}
    throw PaperclipApiException(message);
  }

  Future<IssueComment> addComment(String issueId, String body) async {
    final data = await _post('/api/issues/$issueId/comments', {
      'clientRequestId': _uuidV4(),
      'body': body,
    });
    if (data is Map) {
      return IssueComment.fromJson(Map<String, dynamic>.from(data));
    }
    return IssueComment(id: '', body: body, authorType: 'user', createdAt: null);
  }
}

String _uuidV4() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
  return [
    hex.substring(0, 8),
    hex.substring(8, 12),
    hex.substring(12, 16),
    hex.substring(16, 20),
    hex.substring(20, 32),
  ].join('-');
}
