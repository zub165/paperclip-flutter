import 'package:flutter/material.dart';

import '../api/paperclip_api.dart';
import '../state/app_state.dart';
import '../theme/paperclip_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.state});

  final AppState state;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _baseUrlController;
  late final TextEditingController _tokenController;

  @override
  void initState() {
    super.initState();
    _baseUrlController = TextEditingController(text: widget.state.baseUrl);
    _tokenController = TextEditingController(text: widget.state.token ?? '');
  }

  @override
  void dispose() {
    _baseUrlController.dispose();
    _tokenController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await widget.state.setEndpoint(
      newBaseUrl: _baseUrlController.text.trim().isEmpty
          ? defaultPaperclipBaseUrl
          : _baseUrlController.text.trim(),
      newToken: _tokenController.text.trim(),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Endpoint saved')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Text(
          'Settings',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: PaperclipTheme.foreground,
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Point the client at a running Paperclip server.',
          style: TextStyle(color: PaperclipTheme.muted, fontSize: 13),
        ),
        const SizedBox(height: 20),
        TextField(
          controller: _baseUrlController,
          decoration: const InputDecoration(
            labelText: 'Paperclip base URL',
            prefixIcon: Icon(Icons.link),
          ),
          keyboardType: TextInputType.url,
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _tokenController,
          decoration: const InputDecoration(
            labelText: 'Access token (optional)',
            prefixIcon: Icon(Icons.key_outlined),
          ),
          obscureText: true,
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: widget.state.loading ? null : _save,
          icon: const Icon(Icons.save, size: 16),
          label: Text(widget.state.loading ? 'Saving...' : 'Save endpoint'),
        ),
        const SizedBox(height: 20),
        Card(
          color: PaperclipTheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: PaperclipTheme.border),
          ),
          child: const Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Local access',
                  style: TextStyle(
                    color: PaperclipTheme.foreground,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'The default local_trusted server needs no token. From a phone or emulator, use the host machine IP instead of 127.0.0.1.',
                  style: TextStyle(color: PaperclipTheme.muted, height: 1.5),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          color: PaperclipTheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: PaperclipTheme.border),
          ),
          child: const Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Fallback routing',
                  style: TextStyle(
                    color: PaperclipTheme.foreground,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'GPT → DeepSeek V4 Pro → LAN llama3.2 → local qwen2.5-coder → GPT when quota resets. The board refreshes agent routing every 15 seconds.',
                  style: TextStyle(color: PaperclipTheme.muted, height: 1.5),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
