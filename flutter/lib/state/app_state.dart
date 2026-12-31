import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/paperclip_api.dart';
import '../models/paperclip_models.dart';

class AppState extends ChangeNotifier {
  AppState({PaperclipApi? api, bool autoRefresh = true})
      : _api = api ?? PaperclipApi(baseUrl: defaultPaperclipBaseUrl) {
    if (!autoRefresh) return;
    _refreshTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (navIndex == 1 && company != null && !loading) {
        refreshInBackground();
      }
    });
  }

  Timer? _refreshTimer;
  PaperclipApi _api;

  PaperclipApi get api => _api;

  String baseUrl = defaultPaperclipBaseUrl;
  String? token;
  int navIndex = 0;

  List<Company> companies = const <Company>[];
  Company? company;
  List<Issue> issues = const <Issue>[];
  List<Agent> agents = const <Agent>[];
  Issue? issue;
  List<IssueComment> comments = const <IssueComment>[];

  bool loading = false;
  bool sending = false;
  bool connecting = false;
  String? error;
  RoutingStatus routing = RoutingStatus.offline();
  List<AiConnection> connections = const <AiConnection>[];
  String llamaBaseUrl = 'http://192.168.4.113:11434';

  // Responses that arrive after a newer request of the same kind are dropped,
  // so switching issue/company/endpoint mid-request never shows stale data.
  int _activeLoads = 0;
  int _companiesRequest = 0;
  int _companyDataRequest = 0;
  int _commentsRequest = 0;

  void setNav(int index) {
    if (index != navIndex) {
      issue = null;
      comments = const <IssueComment>[];
      error = null;
    }
    navIndex = index;
    notifyListeners();
  }

  void clearError() {
    error = null;
    notifyListeners();
  }

  void closeIssue() {
    issue = null;
    comments = const <IssueComment>[];
    error = null;
    notifyListeners();
  }

  static String _message(Object exception) {
    return exception.toString().replaceFirst('Exception: ', '');
  }

  void _beginLoad() {
    _activeLoads++;
    loading = true;
    error = null;
    notifyListeners();
  }

  void _endLoad([Object? failure]) {
    if (_activeLoads > 0) _activeLoads--;
    loading = _activeLoads > 0;
    if (failure != null) error = _message(failure);
    notifyListeners();
  }

  Future<void> loadCompanies() async {
    final request = ++_companiesRequest;
    _beginLoad();
    Object? failure;
    try {
      final result = await _api.getCompanies();
      if (request == _companiesRequest) {
        companies = result;
        if (company == null && companies.isNotEmpty) {
          company = companies.first;
        }
      }
    } catch (exception) {
      if (request == _companiesRequest) failure = exception;
    }
    _endLoad(failure);
  }

  Future<void> selectCompany(Company selected) async {
    company = selected;
    navIndex = 1;
    issue = null;
    issues = const <Issue>[];
    agents = const <Agent>[];
    comments = const <IssueComment>[];
    error = null;
    notifyListeners();
    await loadCompanyData();
  }

  /// Polling entry point: never toggles the spinner and never clears an error
  /// the user has not dismissed.
  Future<void> refreshInBackground() async {
    await loadCompanyData(silent: true);
    if (issue != null) await loadComments(silent: true);
  }

  Future<void> loadCompanyData({bool silent = false}) async {
    final selected = company;
    if (selected == null) return;
    final request = ++_companyDataRequest;
    if (!silent) _beginLoad();
    Object? failure;
    try {
      final results = await Future.wait<Object>([
        _api.getIssues(selected.id),
        _api.getAgents(selected.id),
      ]);
      if (request == _companyDataRequest && company?.id == selected.id) {
        issues = results[0] as List<Issue>;
        agents = results[1] as List<Agent>;
        final open = issue;
        if (open != null) {
          for (final candidate in issues) {
            if (candidate.id == open.id) issue = candidate;
          }
        }
      }
    } catch (exception) {
      if (request == _companyDataRequest && company?.id == selected.id) failure = exception;
    }
    if (silent) {
      if (failure != null && error == null) error = _message(failure);
      notifyListeners();
    } else {
      _endLoad(failure);
    }
  }

  Future<void> openIssue(Issue selected) async {
    issue = selected;
    comments = const <IssueComment>[];
    error = null;
    notifyListeners();
    await loadComments();
  }

  Future<void> loadComments({bool silent = false}) async {
    final selected = issue;
    if (selected == null) return;
    final request = ++_commentsRequest;
    if (!silent) _beginLoad();
    Object? failure;
    try {
      final result = await _api.getComments(selected.id);
      if (request == _commentsRequest && issue?.id == selected.id) {
        comments = result;
      }
    } catch (exception) {
      if (request == _commentsRequest && issue?.id == selected.id) failure = exception;
    }
    if (silent) {
      if (failure != null && error == null) error = _message(failure);
      notifyListeners();
    } else {
      _endLoad(failure);
    }
  }

  /// Returns whether the comment was saved on the server, even if the
  /// follow-up reload fails, so the composer is not left holding sent text.
  Future<bool> postComment(String body) async {
    final selected = issue;
    final text = body.trim();
    if (selected == null || text.isEmpty) return false;
    sending = true;
    error = null;
    notifyListeners();
    try {
      await _api.addComment(selected.id, text);
    } catch (exception) {
      sending = false;
      error = _message(exception);
      notifyListeners();
      return false;
    }
    sending = false;
    notifyListeners();
    await loadComments();
    unawaited(loadCompanyData(silent: true));
    return true;
  }

  static const _baseUrlKey = 'paperclip_base_url';
  static const _tokenKey = 'paperclip_token';

  /// Loads the server URL and token saved by [setEndpoint] on a previous run.
  Future<void> restoreEndpoint() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedUrl = prefs.getString(_baseUrlKey);
      if (savedUrl == null) return;
      baseUrl = savedUrl;
      token = prefs.getString(_tokenKey);
      _api = PaperclipApi(baseUrl: baseUrl, token: token);
      notifyListeners();
    } catch (exception) {
      debugPrint('Could not restore saved server settings: $exception');
    }
  }

  /// Removes everything this app stores on the device and returns to defaults.
  Future<void> clearSavedData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_baseUrlKey);
      await prefs.remove(_tokenKey);
    } catch (exception) {
      error = 'Could not clear saved data: $exception';
      notifyListeners();
      return;
    }
    baseUrl = defaultPaperclipBaseUrl;
    token = null;
    _api = PaperclipApi(baseUrl: baseUrl);
    company = null;
    issue = null;
    companies = const <Company>[];
    issues = const <Issue>[];
    agents = const <Agent>[];
    comments = const <IssueComment>[];
    connections = const <AiConnection>[];
    routing = RoutingStatus.offline();
    error = null;
    notifyListeners();
  }

  Future<void> setEndpoint({required String newBaseUrl, String? newToken}) async {
    baseUrl = newBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    token = newToken != null && newToken.trim().isNotEmpty ? newToken.trim() : null;
    _api = PaperclipApi(baseUrl: baseUrl, token: token);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_baseUrlKey, baseUrl);
      final savedToken = token;
      if (savedToken == null) {
        await prefs.remove(_tokenKey);
      } else {
        await prefs.setString(_tokenKey, savedToken);
      }
    } catch (exception) {
      debugPrint('Could not save server settings: $exception');
    }
    company = null;
    issue = null;
    companies = const <Company>[];
    issues = const <Issue>[];
    agents = const <Agent>[];
    comments = const <IssueComment>[];
    navIndex = 0;
    error = null;
    notifyListeners();
    await loadCompanies();
    await loadRouting();
  }

  Future<void> loadRouting() async {
    try {
      routing = await _api.getRoutingStatus();
      if (routing.llamaBaseUrl.isNotEmpty) llamaBaseUrl = routing.llamaBaseUrl;
      final selected = company ?? (companies.isNotEmpty ? companies.first : null);
      if (selected != null) {
        connections = await _api.getAiConnections(selected.id);
      }
      notifyListeners();
    } catch (exception) {
      error = _message(exception);
      notifyListeners();
    }
  }

  Map<String, dynamic> _instructionFields(Map<String, dynamic> adapterConfig) {
    final fields = <String, dynamic>{};
    for (final key in [
      'graceSec',
      'timeoutSec',
      'instructionsFilePath',
      'instructionsRootPath',
      'instructionsEntryFile',
      'instructionsBundleMode',
    ]) {
      if (adapterConfig[key] != null) fields[key] = adapterConfig[key];
    }
    return fields;
  }

  Map<String, dynamic> _llamaBody(Map<String, dynamic> agent) {
    final previous = agent['adapterConfig'] is Map ? Map<String, dynamic>.from(agent['adapterConfig'] as Map) : <String, dynamic>{};
    return {
      'adapterType': 'opencode_local',
      'runner': 'legacy',
      'adapterConfig': {
        'command': previous['command'] ?? '/Users/zubairmalik/.opencode/bin/opencode',
        'model': 'ollama/qwen2.5:7b',
        'dangerouslySkipPermissions': true,
        'env': {'OPENCODE_ALLOW_ALL_MODELS': '1'},
        ..._instructionFields(previous),
      },
      'runtimeConfig': {
        'heartbeat': {'enabled': false, 'maxConcurrentRuns': 20},
      },
      'replaceAdapterConfig': true,
    };
  }

  Map<String, dynamic> _deepseekBody(Map<String, dynamic> agent, AiConnection connection) {
    final previous = agent['adapterConfig'] is Map ? Map<String, dynamic>.from(agent['adapterConfig'] as Map) : <String, dynamic>{};
    return {
      'adapterType': 'opencode_local',
      'runner': 'legacy',
      'adapterConfig': {
        'command': previous['command'] ?? '/Users/zubairmalik/.opencode/bin/opencode',
        'model': 'paperclip/deepseek-v4-pro',
        'dangerouslySkipPermissions': true,
        'env': {'OPENCODE_ALLOW_ALL_MODELS': '1'},
        ..._instructionFields(previous),
      },
      'runtimeConfig': {
        'heartbeat': {'enabled': false, 'maxConcurrentRuns': 20},
        'aiConnection': {
          'provider': 'openai',
          'method': 'api_key',
          'mode': 'shared',
          'connectionId': connection.id,
          'grantId': connection.grantId,
        },
      },
      'replaceAdapterConfig': true,
    };
  }

  Map<String, dynamic> _chatGptBody(Map<String, dynamic> agent) {
    final previous = agent['adapterConfig'] is Map ? Map<String, dynamic>.from(agent['adapterConfig'] as Map) : <String, dynamic>{};
    return {
      'adapterType': 'paperclip_runner',
      'runner': 'paperclip',
      'adapterConfig': {
        'model': 'gpt-5.6-sol',
        'provider': 'codex',
        'env': <String, dynamic>{},
        'acpxPermissionMode': 'approve-all',
        'codexPermissionMode': 'never',
        'opencodePermissionMode': 'allow',
        ..._instructionFields(previous),
      },
      'runtimeConfig': {
        'heartbeat': {'enabled': false, 'maxConcurrentRuns': 20},
        'aiConnection': {'mode': 'responsible_user', 'method': 'subscription', 'provider': 'openai'},
      },
      'replaceAdapterConfig': true,
    };
  }

  Map<String, dynamic> _connectionBody(Map<String, dynamic> agent, AiConnection connection) {
    if (connection.isDeepseek) return _deepseekBody(agent, connection);
    if (connection.isChatGpt) return _chatGptBody(agent);
    final previous = agent['adapterConfig'] is Map ? Map<String, dynamic>.from(agent['adapterConfig'] as Map) : <String, dynamic>{};
    final model = connection.provider == 'openrouter' ? 'openrouter/auto' : (previous['model']?.toString() ?? 'gpt-5.6-sol');
    return {
      'adapterType': connection.provider == 'anthropic' ? 'claude_local' : 'opencode_local',
      'runner': 'legacy',
      'adapterConfig': {
        'command': previous['command'] ?? '/Users/zubairmalik/.opencode/bin/opencode',
        'model': model,
        'dangerouslySkipPermissions': true,
        'env': {'OPENCODE_ALLOW_ALL_MODELS': '1'},
        ..._instructionFields(previous),
      },
      'runtimeConfig': {
        'heartbeat': {'enabled': false, 'maxConcurrentRuns': 20},
        'aiConnection': {
          'provider': connection.provider,
          'method': connection.method,
          'mode': 'shared',
          'connectionId': connection.id,
          'grantId': connection.grantId,
        },
      },
      'replaceAdapterConfig': true,
    };
  }

  Future<void> _applyModeToAgents(String mode, {AiConnection? connection}) async {
    final targets = companies.isEmpty ? (company == null ? const <Company>[] : <Company>[company!]) : companies;
    if (targets.isEmpty) {
    await loadCompanies();
    await loadRouting();
  }
    final companiesToUse = companies.isEmpty ? targets : companies;
    var updated = 0;
    for (final item in companiesToUse) {
      final companyConnections = await _api.getAiConnections(item.id);
      AiConnection? deepseek = connection;
      if (deepseek == null) {
        for (final entry in companyConnections) {
          if (entry.isDeepseek && entry.status == 'connected') {
            deepseek = entry;
            break;
          }
        }
      }
      final agents = await _api.getAgents(item.id);
      for (final agent in agents) {
        final current = await _api.getAgent(agent.id);
        late final Map<String, dynamic> body;
        if (mode == 'llama') {
          body = _llamaBody(current);
        } else if (mode == 'deepseek') {
          body = deepseek == null ? _llamaBody(current) : _deepseekBody(current, deepseek);
        } else if (mode == 'openai') {
          body = _chatGptBody(current);
        } else if (mode == 'manual') {
          body = connection == null ? _llamaBody(current) : _connectionBody(current, connection);
        } else if (deepseek != null && routing.deepseek.available && !routing.llama.available) {
          body = _deepseekBody(current, deepseek);
        } else {
          body = _llamaBody(current);
        }
        await _api.patchAgent(agent.id, body);
        await _api.clearAgentError(agent.id);
        updated++;
      }
    }
    if (updated == 0) {
      throw Exception('No agents found to connect. Choose a company after the Paperclip server is reachable.');
    }
  }

  Future<void> connectProvider(String mode, {AiConnection? connection, String? llamaUrl}) async {
    connecting = true;
    error = null;
    notifyListeners();
    try {
      if (llamaUrl != null && llamaUrl.trim().isNotEmpty) llamaBaseUrl = llamaUrl.trim();
      try {
        routing = await _api.connectRouting(
          mode: mode,
          llamaBaseUrl: llamaBaseUrl,
          connectionId: connection?.id,
          grantId: connection?.grantId,
        );
      } catch (_) {
        await _applyModeToAgents(mode == 'auto' ? (routing.llama.available ? 'llama' : (routing.deepseek.available ? 'deepseek' : 'openai')) : mode, connection: connection);
        routing = RoutingStatus(
          preferredMode: mode,
          mode: mode == 'auto' ? routing.mode : mode,
          llamaBaseUrl: llamaBaseUrl,
          llama: routing.llama,
          deepseek: routing.deepseek,
          openai: routing.openai,
          watcherReachable: false,
          updatedAt: DateTime.now().toIso8601String(),
        );
      }
      if (company != null) await loadCompanyData(silent: true);
      await loadRouting();
    } catch (exception) {
      error = _message(exception);
    }
    connecting = false;
    notifyListeners();
  }

  Future<void> addProviderConnection({
    required String name,
    required String provider,
    required String apiKey,
    String? baseUrl,
  }) async {
    final selected = company ?? (companies.isNotEmpty ? companies.first : null);
    if (selected == null) {
      error = 'Connect to a Paperclip server and choose a company first.';
      notifyListeners();
      return;
    }
    connecting = true;
    error = null;
    notifyListeners();
    try {
      final routing = baseUrl == null || baseUrl.trim().isEmpty
          ? null
          : {
              'kind': 'gateway',
              'protocol': 'chat',
              'baseUrl': baseUrl.trim(),
              'auth': 'bearer',
              'models': <Map<String, String>>[],
            };
      await _api.createAiConnection(selected.id, {
        'provider': provider,
        'method': 'api_key',
        'name': name.trim().isEmpty ? provider : name.trim(),
        'ownership': 'shared',
        'apiKey': apiKey.trim(),
        'routing': ?routing,
        'allAgents': false,
        'agentIds': <String>[],
      });
      await loadRouting();
    } catch (exception) {
      error = _message(exception);
    }
    connecting = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  String? agentName(String? agentId) {
    if (agentId == null || agentId.isEmpty) return null;
    for (final agent in agents) {
      if (agent.id == agentId) return agent.name;
    }
    return agentId.substring(0, agentId.length < 8 ? agentId.length : 8);
  }

  String? agentRouting(String? agentId) {
    if (agentId == null || agentId.isEmpty) return null;
    for (final agent in agents) {
      if (agent.id == agentId) return agent.routingLabel;
    }
    return null;
  }
}
