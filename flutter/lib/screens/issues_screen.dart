import 'package:flutter/material.dart';

import '../models/paperclip_models.dart';
import '../state/app_state.dart';
import '../theme/paperclip_theme.dart';
import '../widgets/status_badge.dart';
import 'issue_detail_screen.dart';

int _statusOrder(String status) {
  const order = <String>[
    'blocked',
    'in_progress',
    'in_review',
    'todo',
    'paused',
    'pending',
    'done',
    'completed',
    'cancelled',
  ];
  final index = order.indexOf(status);
  return index < 0 ? 50 : index;
}

class IssuesScreen extends StatelessWidget {
  const IssuesScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final selected = state.company;
    if (selected == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.business_outlined, size: 40, color: PaperclipTheme.muted),
            const SizedBox(height: 12),
            const Text('Choose a company first', style: TextStyle(color: PaperclipTheme.foreground)),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () => state.setNav(0),
              icon: const Icon(Icons.arrow_back),
              label: const Text('Go to companies'),
            ),
          ],
        ),
      );
    }

    final grouped = <String, List<Issue>>{};
    for (final issue in state.issues) {
      grouped.putIfAbsent(issue.status, () => <Issue>[]).add(issue);
    }
    final statuses = grouped.keys.toList()..sort((a, b) => _statusOrder(a).compareTo(_statusOrder(b)));

    return RefreshIndicator(
      onRefresh: state.loadCompanyData,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 16),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        selected.name,
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              color: PaperclipTheme.foreground,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${state.issues.length} issues · ${state.agents.length} agents',
                        style: const TextStyle(color: PaperclipTheme.muted, fontSize: 12),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        state.agents.isEmpty
                            ? 'No routing data'
                            : state.agents.map((agent) => '${agent.name}: ${agent.routingLabel}').join(' · '),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: PaperclipTheme.primary, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Refresh',
                  onPressed: state.loadCompanyData,
                  icon: const Icon(Icons.refresh, color: PaperclipTheme.muted),
                ),
              ],
            ),
          ),
          if (state.loading && state.issues.isEmpty)
            const Padding(
              padding: EdgeInsets.all(48),
              child: Center(child: CircularProgressIndicator()),
            ),
          if (!state.loading && state.issues.isEmpty)
            const Padding(
              padding: EdgeInsets.all(48),
              child: Center(
                child: Text(
                  'No issues yet',
                  style: TextStyle(color: PaperclipTheme.muted),
                ),
              ),
            ),
          for (final status in statuses)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                    child: Row(
                      children: [
                        StatusBadge(status: status),
                        const SizedBox(width: 8),
                        Text(
                          '${grouped[status]!.length}',
                          style: const TextStyle(color: PaperclipTheme.muted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  ...grouped[status]!.map(
                    (issue) => Card(
                      color: PaperclipTheme.surface,
                      margin: const EdgeInsets.only(bottom: 6),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: const BorderSide(color: PaperclipTheme.border),
                      ),
                      child: ListTile(
                        title: Row(
                          children: [
                            Text(
                              issue.identifier.isEmpty ? issue.id.substring(0, issue.id.length < 8 ? issue.id.length : 8) : issue.identifier,
                              style: const TextStyle(
                                color: PaperclipTheme.muted,
                                fontFamily: 'monospace',
                                fontSize: 11,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                issue.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: PaperclipTheme.foreground),
                              ),
                            ),
                          ],
                        ),
                        subtitle: Text(
                          '${state.agentName(issue.assigneeAgentId) ?? 'Unassigned'} · ${state.agentRouting(issue.assigneeAgentId) ?? 'no model'} · ${issue.priority}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: PaperclipTheme.muted, fontSize: 11),
                        ),
                        trailing: StatusBadge(status: issue.status),
                        onTap: () {
                          state.openIssue(issue);
                          Navigator.of(context).push<void>(
                            MaterialPageRoute<void>(
                              builder: (_) => IssueDetailScreen(state: state, issue: issue),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
