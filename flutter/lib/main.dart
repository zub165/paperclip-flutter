import 'package:flutter/material.dart';

import 'screens/companies_screen.dart';
import 'screens/issue_detail_screen.dart';
import 'screens/issues_screen.dart';
import 'screens/settings_screen.dart';
import 'state/app_state.dart';
import 'theme/paperclip_theme.dart';
import 'widgets/error_banner.dart';

void main() {
  runApp(const PaperclipApp());
}

class PaperclipApp extends StatefulWidget {
  const PaperclipApp({super.key});

  @override
  State<PaperclipApp> createState() => _PaperclipAppState();
}

class _PaperclipAppState extends State<PaperclipApp> {
  final AppState state = AppState();

  @override
  void initState() {
    super.initState();
    state.restoreEndpoint().then((_) async {
      await state.loadCompanies();
      await state.loadRouting();
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        return MaterialApp(
          title: 'Paperclip',
          debugShowCheckedModeBanner: false,
          theme: PaperclipTheme.dark(),
          home: PaperclipShell(state: state),
        );
      },
    );
  }
}

class PaperclipShell extends StatelessWidget {
  const PaperclipShell({super.key, required this.state});

  final AppState state;

  int get _index => state.navIndex < 0 || state.navIndex > 2 ? 0 : state.navIndex;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final detailOpen = _index == 1 && state.issue != null;
    final labels = const <String>['Companies', 'Issues', 'Settings'];
    final icons = const <IconData>[
      Icons.business_outlined,
      Icons.assignment_outlined,
      Icons.settings_outlined,
    ];
    final activeIcons = const <IconData>[
      Icons.business,
      Icons.assignment,
      Icons.settings,
    ];

    final view = switch (_index) {
      0 => CompaniesScreen(state: state),
      1 => detailOpen
          ? IssueDetailScreen(key: ValueKey(state.issue!.id), state: state, issue: state.issue!)
          : IssuesScreen(state: state),
      _ => SettingsScreen(state: state),
    };

    return PopScope(
      canPop: !detailOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && detailOpen) state.closeIssue();
      },
      child: Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(detailOpen ? (state.issue?.identifier ?? 'Issue') : 'Paperclip'),
        leading: detailOpen ? IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Back to issues',
          onPressed: state.closeIssue,
        ) : null,
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () {
              if (detailOpen) {
                state.loadComments();
              } else if (_index == 0) {
                state.loadCompanies();
              } else if (_index == 1) {
                state.loadCompanyData();
              } else if (_index == 2) {
                state.loadRouting();
              }
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Row(
        children: [
          if (wide)
            NavigationRail(
              selectedIndex: _index,
              onDestinationSelected: state.setNav,
              backgroundColor: PaperclipTheme.surface,
              indicatorColor: PaperclipTheme.primary.withValues(alpha: 0.18),
              selectedIconTheme: const IconThemeData(color: PaperclipTheme.primary),
              unselectedIconTheme: const IconThemeData(color: PaperclipTheme.muted),
              selectedLabelTextStyle: const TextStyle(color: PaperclipTheme.primary),
              unselectedLabelTextStyle: const TextStyle(color: PaperclipTheme.muted),
              labelType: NavigationRailLabelType.all,
              destinations: List<NavigationRailDestination>.generate(3, (index) {
                return NavigationRailDestination(
                  icon: Icon(icons[index]),
                  selectedIcon: Icon(activeIcons[index]),
                  label: Text(labels[index]),
                );
              }),
            ),
          if (wide) const VerticalDivider(width: 1),
          Expanded(
            child: Column(
              children: [
                if (state.error != null)
                  ErrorBanner(
                    message: state.error!,
                    onDismiss: state.clearError,
                  ),
                Expanded(child: view),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: state.setNav,
              backgroundColor: PaperclipTheme.surface,
              indicatorColor: PaperclipTheme.primary.withValues(alpha: 0.18),
              destinations: List<NavigationDestination>.generate(3, (index) {
                return NavigationDestination(
                  icon: Icon(icons[index]),
                  selectedIcon: Icon(activeIcons[index]),
                  label: labels[index],
                );
              }),
            ),
      ),
    );
  }
}
