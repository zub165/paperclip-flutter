import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme/paperclip_theme.dart';

class CompaniesScreen extends StatelessWidget {
  const CompaniesScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    if (state.companies.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (state.loading) const LinearProgressIndicator(minHeight: 3),
          Expanded(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.business_outlined, size: 40, color: PaperclipTheme.muted),
                  const SizedBox(height: 12),
                  Text(
                    state.loading ? 'Loading companies…' : 'No companies found',
                    style: const TextStyle(color: PaperclipTheme.foreground),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: state.loading ? null : state.loadCompanies,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.loading) const LinearProgressIndicator(minHeight: 3),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Companies',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: PaperclipTheme.foreground,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              TextButton.icon(
                onPressed: state.loadCompanies,
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('Refresh'),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
            itemCount: state.companies.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final company = state.companies[index];
              final selected = state.company?.id == company.id;
              return Card(
                color: selected ? PaperclipTheme.surfaceAlt : PaperclipTheme.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: selected ? PaperclipTheme.primary : PaperclipTheme.border,
                  ),
                ),
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: PaperclipTheme.surfaceAlt,
                    child: Icon(Icons.business, size: 18, color: PaperclipTheme.primary),
                  ),
                  title: Text(company.name),
                  subtitle: Text(
                    company.id,
                    style: const TextStyle(
                      color: PaperclipTheme.muted,
                      fontFamily: 'monospace',
                      fontSize: 11,
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right, color: PaperclipTheme.muted),
                  onTap: () => state.selectCompany(company),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
