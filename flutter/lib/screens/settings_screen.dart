import 'package:flutter/material.dart';

import 'package:url_launcher/url_launcher.dart';

import '../api/paperclip_api.dart';
import '../config/legal_urls.dart';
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
    final failure = widget.state.error;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(failure == null ? 'Endpoint saved' : 'Endpoint saved, but connecting failed: $failure'),
      ),
    );
  }

  Future<void> _open(String url) async {
    final opened = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open $url')),
      );
    }
  }

  Future<void> _confirmClear() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete saved data?'),
        content: const Text(
          'This removes the server URL and access token stored by this app on this device. '
          'Data on your Paperclip server is not affected.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true) return;
    await widget.state.clearSavedData();
    if (!mounted) return;
    _baseUrlController.text = widget.state.baseUrl;
    _tokenController.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(widget.state.error ?? 'Saved data deleted from this device')),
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
                  'Mac mini Ollama (qwen2.5:7b) → DeepSeek V4 Pro → ChatGPT. The fallback watcher re-checks the Mac mini every minute; the board refreshes agent routing every 15 seconds.',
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
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.privacy_tip_outlined),
                title: const Text('Privacy policy'),
                onTap: () => _open(LegalUrls.privacy),
              ),
              ListTile(
                leading: const Icon(Icons.support_agent_outlined),
                title: const Text('Support'),
                onTap: () => _open(LegalUrls.support),
              ),
              ListTile(
                leading: const Icon(Icons.description_outlined),
                title: const Text('Data deletion'),
                onTap: () => _open(LegalUrls.deleteData),
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline, color: PaperclipTheme.danger),
                title: const Text('Delete saved data on this device'),
                onTap: _confirmClear,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const Center(
          child: Text(
            '${LegalUrls.appName} · ${LegalUrls.developerLegalName} · ${LegalUrls.contactEmail}',
            style: TextStyle(color: PaperclipTheme.muted, fontSize: 11),
          ),
        ),
      ],
    );
  }
}
