import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperclip_client/api/paperclip_api.dart';
import 'package:paperclip_client/main.dart';
import 'package:paperclip_client/models/paperclip_models.dart';
import 'package:paperclip_client/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _ScriptedApi extends PaperclipApi {
  _ScriptedApi() : super(baseUrl: '');

  final Map<String, Completer<List<IssueComment>>> pendingComments = {};
  final Map<String, Completer<List<Issue>>> pendingIssues = {};
  bool deferComments = false;
  bool deferIssues = false;
  List<Issue> issues = const <Issue>[];
  List<IssueComment> comments = const <IssueComment>[];
  Object? commentsError;
  final List<String> posted = <String>[];

  @override
  Future<List<Issue>> getIssues(String companyId) {
    if (!deferIssues) return Future.value(issues);
    return (pendingIssues[companyId] = Completer<List<Issue>>()).future;
  }

  @override
  Future<List<Agent>> getAgents(String companyId) async => const <Agent>[];

  @override
  Future<RoutingStatus> getRoutingStatus() async => RoutingStatus.offline();

  @override
  Future<List<AiConnection>> getAiConnections(String companyId) async => const <AiConnection>[];

  @override
  Future<Map<String, dynamic>> getAgent(String agentId) async => <String, dynamic>{'id': agentId};

  @override
  Future<void> patchAgent(String agentId, Map<String, dynamic> body) async {}

  @override
  Future<void> clearAgentError(String agentId) async {}

  @override
  Future<List<IssueComment>> getComments(String issueId) {
    if (commentsError != null) return Future.error(commentsError!);
    if (!deferComments) return Future.value(comments);
    return (pendingComments[issueId] = Completer<List<IssueComment>>()).future;
  }

  @override
  Future<IssueComment> addComment(String issueId, String body) async {
    posted.add(body);
    return IssueComment(id: 'n', body: body, authorType: 'user', createdAt: null);
  }
}

Issue _issue(String id, {String status = 'todo'}) => Issue(
      id: id,
      identifier: id.toUpperCase(),
      title: 'Issue $id',
      status: status,
      priority: 'medium',
      description: '',
      assigneeAgentId: null,
      updatedAt: null,
    );

IssueComment _comment(String body) =>
    IssueComment(id: body, body: body, authorType: 'user', createdAt: null);

class _FakeAppState extends AppState {
  @override
  Future<void> loadCompanies() async {}

  @override
  Future<void> loadCompanyData({bool silent = false}) async {}

  @override
  Future<void> loadRouting() async {}

  @override
  Future<void> selectCompany(Company selected) async {
    company = selected;
    navIndex = 1;
    issue = null;
    notifyListeners();
  }

  @override
  Future<void> openIssue(Issue selected) async {
    issue = selected;
    comments = const <IssueComment>[];
    notifyListeners();
  }

  @override
  void closeIssue() {
    issue = null;
    comments = const <IssueComment>[];
    notifyListeners();
  }
}

Widget _shell(AppState state) {
  return MaterialApp(
    home: AnimatedBuilder(
      animation: state,
      builder: (context, _) => PaperclipShell(state: state),
    ),
  );
}

void _setWideViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(1200, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  const detailBody = 'DETAIL_BODY_MARKER';
  final company = Company(id: 'c1', name: 'Acme');
  final issue = Issue(
    id: 'i1',
    identifier: 'ACP-1',
    title: 'Fix the thing',
    status: 'todo',
    priority: 'high',
    description: detailBody,
    assigneeAgentId: null,
    updatedAt: null,
  );

  testWidgets('all modules render in one shell', (tester) async {
    _setWideViewport(tester);
    final state = _FakeAppState();
    state.companies = <Company>[company];
    state.company = company;
    state.issues = <Issue>[issue];

    await tester.pumpWidget(_shell(state));

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.text(company.id), findsOneWidget);

    state.setNav(1);
    await tester.pump();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.text('1 issues · 0 agents'), findsOneWidget);

    state.setNav(2);
    await tester.pump();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(
      find.text('Point the client at a running Paperclip server.'),
      findsOneWidget,
    );
    expect(find.text('AI providers'), findsOneWidget);

    state.setNav(0);
    await tester.pump();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.text(company.id), findsOneWidget);
    state.dispose();
  });

  testWidgets('issue detail stays in the shell and can go back', (
    tester,
  ) async {
    _setWideViewport(tester);
    final state = _FakeAppState();
    state.company = company;
    state.issues = <Issue>[issue];
    state.navIndex = 1;

    await tester.pumpWidget(_shell(state));

    await tester.tap(find.text(issue.title));
    await tester.pumpAndSettle();

    expect(find.text(detailBody), findsOneWidget);
    expect(find.text('ACP-1'), findsOneWidget);
    expect(find.byType(NavigationRail), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    expect(find.text(detailBody), findsNothing);
    expect(find.text(issue.title), findsOneWidget);
    expect(find.byType(NavigationRail), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(
      find.text('Point the client at a running Paperclip server.'),
      findsOneWidget,
    );
    expect(find.text('Mac mini Llama'), findsWidgets);
    expect(find.text('Connect'), findsWidgets);
    expect(find.byType(NavigationRail), findsOneWidget);
    state.dispose();
  });

  testWidgets('system back closes issue detail instead of leaving the app', (
    tester,
  ) async {
    final state = _FakeAppState();
    state.company = company;
    state.issues = <Issue>[issue];
    state.navIndex = 1;
    state.issue = issue;

    await tester.pumpWidget(_shell(state));
    expect(find.text(detailBody), findsOneWidget);

    final handled = await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(handled, isTrue);
    expect(state.issue, isNull);
    expect(find.text(issue.title), findsOneWidget);
    state.dispose();
  });

  testWidgets('companies loading shows content, not a spinner-only body', (
    tester,
  ) async {
    final state = _FakeAppState();
    state.loading = true;

    await tester.pumpWidget(_shell(state));

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    state.dispose();
  });

  testWidgets('comment text clears once posted even if the reload fails', (
    tester,
  ) async {
    final api = _ScriptedApi();
    final state = AppState(api: api, autoRefresh: false);
    state.company = company;
    state.navIndex = 1;
    state.issue = issue;

    await tester.pumpWidget(_shell(state));
    api.commentsError = Exception('reload failed');
    await tester.enterText(find.byType(TextField), 'hello');
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();

    expect(api.posted, <String>['hello']);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, isEmpty);
    state.dispose();
  });

  group('AppState', () {
    test('late comments for a previously opened issue are ignored', () async {
      final api = _ScriptedApi()..deferComments = true;
      final state = AppState(api: api, autoRefresh: false);
      final a = _issue('a');
      final b = _issue('b');

      final openA = state.openIssue(a);
      final openB = state.openIssue(b);
      api.pendingComments['b']!.complete(<IssueComment>[_comment('for b')]);
      await openB;
      api.pendingComments['a']!.complete(<IssueComment>[_comment('for a')]);
      await openA;

      expect(state.issue?.id, 'b');
      expect(state.comments.map((c) => c.body), <String>['for b']);
      expect(state.loading, isFalse);
      state.dispose();
    });

    test('late issues for a previously selected company are ignored', () async {
      final api = _ScriptedApi()..deferIssues = true;
      final state = AppState(api: api, autoRefresh: false);

      final first = state.selectCompany(const Company(id: 'c1', name: 'One'));
      final second = state.selectCompany(const Company(id: 'c2', name: 'Two'));
      api.pendingIssues['c2']!.complete(<Issue>[_issue('two')]);
      await second;
      api.pendingIssues['c1']!.complete(<Issue>[_issue('one')]);
      await first;

      expect(state.company?.id, 'c2');
      expect(state.issues.map((i) => i.id), <String>['two']);
      expect(state.loading, isFalse);
      state.dispose();
    });

    test('refreshing issues updates the open issue detail', () async {
      final api = _ScriptedApi();
      final state = AppState(api: api, autoRefresh: false);
      state.company = company;
      await state.openIssue(_issue('a'));

      api.issues = <Issue>[_issue('a', status: 'done')];
      await state.loadCompanyData();

      expect(state.issue?.status, 'done');
      state.dispose();
    });

    test('saved server URL and token survive an app restart', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final first = AppState(api: _ScriptedApi(), autoRefresh: false);
      await first.setEndpoint(newBaseUrl: 'http://127.0.0.1:9/', newToken: ' secret ');
      first.dispose();

      final restarted = AppState(api: _ScriptedApi(), autoRefresh: false);
      await restarted.restoreEndpoint();

      expect(restarted.baseUrl, 'http://127.0.0.1:9');
      expect(restarted.token, 'secret');
      expect(restarted.api.baseUrl, 'http://127.0.0.1:9');
      restarted.dispose();
    });

    test('deleting saved data forgets the server URL and token', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'paperclip_base_url': 'http://127.0.0.1:9',
        'paperclip_token': 'secret',
      });
      final state = AppState(api: _ScriptedApi(), autoRefresh: false);
      await state.restoreEndpoint();
      await state.clearSavedData();

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('paperclip_base_url'), isNull);
      expect(prefs.getString('paperclip_token'), isNull);
      expect(state.token, isNull);
      expect(state.company, isNull);
      state.dispose();
    });

    test('background refresh keeps an error the user has not dismissed', () async {
      final api = _ScriptedApi();
      final state = AppState(api: api, autoRefresh: false);
      state.company = company;
      state.navIndex = 1;
      state.error = 'Could not post comment';

      final seenLoading = <bool>[];
      state.addListener(() => seenLoading.add(state.loading));
      await state.refreshInBackground();

      expect(state.error, 'Could not post comment');
      expect(seenLoading, isNot(contains(true)));
      state.dispose();
    });
  });
}
