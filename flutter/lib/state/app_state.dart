import 'dart:async';

import 'package:flutter/foundation.dart';

import '../api/paperclip_api.dart';
import '../models/paperclip_models.dart';

class AppState extends ChangeNotifier {
  AppState() : _api = PaperclipApi(baseUrl: defaultPaperclipBaseUrl) {
    _refreshTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (navIndex == 1 && company != null && !loading) {
        loadCompanyData();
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

  void setNav(int index) {
    navIndex = index;
    notifyListeners();
  }

  void clearError() {
    error = null;
    notifyListeners();
  }

  void _startLoading() {
    loading = true;
    error = null;
    notifyListeners();
  }

  void _finishLoading() {
    loading = false;
    notifyListeners();
  }

  void _fail(Object exception) {
    error = exception.toString().replaceFirst('Exception: ', '');
    loading = false;
    sending = false;
    notifyListeners();
  }

  Future<void> loadCompanies() async {
    _startLoading();
    try {
      companies = await _api.getCompanies();
      if (company == null && companies.isNotEmpty) {
        company = companies.first;
      }
      error = null;
    } catch (exception) {
      _fail(exception);
      return;
    }
    _finishLoading();
  }

  Future<void> selectCompany(Company selected) async {
    company = selected;
    navIndex = 1;
    notifyListeners();
    await loadCompanyData();
  }

  Future<void> loadCompanyData() async {
    final selected = company;
    if (selected == null) return;
    _startLoading();
    try {
      issues = await _api.getIssues(selected.id);
      agents = await _api.getAgents(selected.id);
      error = null;
    } catch (exception) {
      _fail(exception);
      return;
    }
    _finishLoading();
  }

  Future<void> openIssue(Issue selected) async {
    issue = selected;
    comments = const <IssueComment>[];
    error = null;
    notifyListeners();
    await loadComments();
  }

  Future<void> loadComments() async {
    final selected = issue;
    if (selected == null) return;
    _startLoading();
    try {
      comments = await _api.getComments(selected.id);
      error = null;
    } catch (exception) {
      _fail(exception);
      return;
    }
    _finishLoading();
  }

  Future<void> postComment(String body) async {
    final selected = issue;
    final text = body.trim();
    if (selected == null || text.isEmpty) return;
    sending = true;
    error = null;
    notifyListeners();
    try {
      await _api.addComment(selected.id, text);
      sending = false;
      notifyListeners();
      await loadComments();
      await loadCompanyData();
    } catch (exception) {
      _fail(exception);
    }
  }

  Future<void> setEndpoint({required String newBaseUrl, String? newToken}) async {
    baseUrl = newBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    token = newToken != null && newToken.trim().isNotEmpty ? newToken.trim() : null;
    _api = PaperclipApi(baseUrl: baseUrl, token: token);
    company = null;
    issue = null;
    companies = const <Company>[];
    issues = const <Issue>[];
    agents = const <Agent>[];
    comments = const <IssueComment>[];
    navIndex = 0;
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
