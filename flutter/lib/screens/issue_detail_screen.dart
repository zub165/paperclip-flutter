import 'package:flutter/material.dart';

import '../models/paperclip_models.dart';
import '../state/app_state.dart';
import '../theme/paperclip_theme.dart';
import '../widgets/status_badge.dart';

class IssueDetailScreen extends StatefulWidget {
  const IssueDetailScreen({super.key, required this.state, required this.issue});

  final AppState state;
  final Issue issue;

  @override
  State<IssueDetailScreen> createState() => _IssueDetailScreenState();
}

class _IssueDetailScreenState extends State<IssueDetailScreen> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || widget.state.sending) return;
    await widget.state.postComment(text);
    if (widget.state.error == null) {
      _controller.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final issue = widget.issue;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          issue.identifier.isEmpty ? 'Issue' : issue.identifier,
          style: const TextStyle(fontFamily: 'monospace'),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              children: [
                Text(
                  issue.title,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: PaperclipTheme.foreground,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    StatusBadge(status: issue.status),
                    _MetaChip(label: issue.priority),
                    _MetaChip(
                      label: widget.state.agentName(issue.assigneeAgentId) ?? 'Unassigned',
                    ),
                    _MetaChip(
                      label: widget.state.agentRouting(issue.assigneeAgentId) ?? 'no model',
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Card(
                  color: PaperclipTheme.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(color: PaperclipTheme.border),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      issue.description.isEmpty ? 'No description.' : issue.description,
                      style: const TextStyle(
                        color: PaperclipTheme.foreground,
                        height: 1.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Text(
                      'Activity',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: PaperclipTheme.foreground,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${widget.state.comments.length}',
                      style: const TextStyle(color: PaperclipTheme.muted, fontSize: 12),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (widget.state.comments.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(
                      child: Text(
                        'No comments yet',
                        style: TextStyle(color: PaperclipTheme.muted),
                      ),
                    ),
                  ),
                ...widget.state.comments.map(
                  (comment) => Card(
                    color: PaperclipTheme.surface,
                    margin: const EdgeInsets.only(bottom: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: const BorderSide(color: PaperclipTheme.border),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                comment.authorType.replaceAll('_', ' '),
                                style: const TextStyle(
                                  color: PaperclipTheme.primary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                ),
                              ),
                              const Spacer(),
                              if (comment.createdAt != null)
                                Text(
                                  comment.createdAt!.length > 16
                                      ? comment.createdAt!.substring(0, 16).replaceFirst('T', ' ')
                                      : comment.createdAt!,
                                  style: const TextStyle(
                                    color: PaperclipTheme.muted,
                                    fontSize: 11,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            comment.body,
                            style: const TextStyle(
                              color: PaperclipTheme.foreground,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            decoration: const BoxDecoration(
              color: PaperclipTheme.surface,
              border: Border(top: BorderSide(color: PaperclipTheme.border)),
            ),
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            child: SafeArea(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      minLines: 1,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        hintText: 'Write a comment',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: widget.state.sending ? null : _send,
                    icon: widget.state.sending
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send, size: 16),
                    label: const Text('Send'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: PaperclipTheme.surfaceAlt,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: PaperclipTheme.border),
      ),
      child: Text(
        label,
        style: const TextStyle(color: PaperclipTheme.muted, fontSize: 11),
      ),
    );
  }
}
