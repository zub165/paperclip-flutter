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
  String? error;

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
