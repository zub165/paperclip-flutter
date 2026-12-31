import 'package:flutter/material.dart';

import 'package:url_launcher/url_launcher.dart';

import '../api/paperclip_api.dart';
import '../config/legal_urls.dart';
import '../models/paperclip_models.dart';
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
  late final TextEditingController _llamaUrlController;
  late final TextEditingController _otherNameController;
  late final TextEditingController _otherKeyController;
  late final TextEditingController _otherBaseUrlController;
  String _otherProvider = 'openai';

  @override
  void initState() {
    super.initState();
    _baseUrlController = TextEditingController(text: widget.state.baseUrl);
    _tokenController = TextEditingController(text: widget.state.token ?? '');
    _llamaUrlController = TextEditingController(text: widget.state.llamaBaseUrl);
    _otherNameController = TextEditingController();
    _otherKeyController = TextEditingController();
    _otherBaseUrlController = TextEditingController();
    widget.state.loadRouting();
  }

  @override
  void dispose() {
    _baseUrlController.dispose();
    _tokenController.dispose();
    _llamaUrlController.dispose();
    _otherNameController.dispose();
    _otherKeyController.dispose();
    _otherBaseUrlController.dispose();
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
    _llamaUrlController.text = widget.state.llamaBaseUrl;
    final failure = widget.state.error;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(failure == null ? 'Endpoint saved' : 'Endpoint saved, but connecting failed: $failure'),
      ),
    );
  }

  Future<void> _connect(String mode, {AiConnection? connection}) async {
    await widget.state.connectProvider(
      mode,
      connection: connection,
      llamaUrl: _llamaUrlController.text.trim(),
    );
    if (!mounted) return;
    final failure = widget.state.error;
    final label = switch (mode) {
      'llama' => 'Mac mini Llama',
      'deepseek' => 'DeepSeek',
      'openai' => 'ChatGPT',
      'manual' => connection?.name ?? 'selected provider',
      _ => 'automatic routing',
    };
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(failure ?? 'Connected agents to $label'),
      ),
    );
  }

  Future<void> _addOther() async {
    final key = _otherKeyController.text.trim();
    if (key.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter an API key for this provider.')),
      );
      return;
    }
    await widget.state.addProviderConnection(
      name: _otherNameController.text.trim(),
      provider: _otherProvider,
      apiKey: key,
      baseUrl: _otherBaseUrlController.text.trim(),
    );
    if (!mounted) return;
    if (widget.state.error == null) {
      _otherKeyController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Provider saved. Tap Connect to route agents to it.')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.state.error!)),
      );
    }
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

  Widget _card({required Widget child}) {
    return Card(
      color: PaperclipTheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: PaperclipTheme.border),
      ),
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    );
  }

  Widget _statusChip(String label, bool available) {
    final color = available ? PaperclipTheme.success : PaperclipTheme.warning;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        '$label · ${available ? 'reachable' : 'not connected'}',
        style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _providerTile({
    required String title,
    required String subtitle,
    required bool available,
    required bool selected,
    required VoidCallback onConnect,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: selected ? PaperclipTheme.surfaceAlt : PaperclipTheme.background,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: selected ? PaperclipTheme.primary : PaperclipTheme.border),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(color: PaperclipTheme.foreground, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(subtitle, style: const TextStyle(color: PaperclipTheme.muted, fontSize: 12, height: 1.4)),
                    const SizedBox(height: 6),
                    _statusChip(title, available),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: widget.state.connecting ? null : onConnect,
                child: Text(widget.state.connecting ? 'Connecting…' : 'Connect'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _activeLabel(RoutingStatus routing) {
    final mode = routing.preferredMode == 'auto' ? (routing.mode ?? 'auto') : routing.preferredMode;
    return switch (mode) {
      'llama' => 'Mac mini Llama',
      'deepseek' => 'DeepSeek',
      'openai' => 'ChatGPT',
      'manual' => 'Manual provider',
      _ => 'Automatic',
    };
  }

  @override
  Widget build(BuildContext context) {
    final routing = widget.state.routing;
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
        if (widget.state.connecting) const LinearProgressIndicator(minHeight: 3),
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'AI providers',
                style: TextStyle(color: PaperclipTheme.foreground, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(
                'Automatic routing is not staying connected on its own. Choose a provider and tap Connect. Current: ${_activeLabel(routing)}.',
                style: const TextStyle(color: PaperclipTheme.muted, height: 1.5),
              ),
              const SizedBox(height: 8),
              Text(
                routing.watcherReachable
                    ? 'Routing service is running. Auto still prefers Mac mini Llama, then DeepSeek, then ChatGPT.'
                    : 'Routing service is not running. Connect still updates agents on the Paperclip server.',
                style: const TextStyle(color: PaperclipTheme.muted, height: 1.5, fontSize: 12),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _llamaUrlController,
                decoration: const InputDecoration(
                  labelText: 'Mac mini Llama / Ollama URL',
                  prefixIcon: Icon(Icons.memory),
                ),
                keyboardType: TextInputType.url,
              ),
              const SizedBox(height: 12),
              _providerTile(
                title: 'Automatic',
                subtitle: 'Mac mini Llama → DeepSeek → ChatGPT',
                available: routing.llama.available || routing.deepseek.available || routing.openai.available,
                selected: routing.preferredMode == 'auto',
                onConnect: () => _connect('auto'),
              ),
              _providerTile(
                title: 'Mac mini Llama',
                subtitle: routing.llama.model == null
                    ? 'Local Ollama on the Mac mini (qwen2.5:7b)'
                    : 'Local Ollama · ${routing.llama.model}',
                available: routing.llama.available,
                selected: routing.preferredMode == 'llama' || routing.mode == 'llama',
                onConnect: () => _connect('llama'),
              ),
              _providerTile(
                title: 'DeepSeek',
                subtitle: routing.deepseek.available
                    ? 'DeepSeek V4 Pro'
                    : (routing.deepseek.detail == null
                        ? 'Needs a funded DeepSeek API key on the Paperclip server'
                        : 'DeepSeek unavailable: ${routing.deepseek.detail}'),
                available: routing.deepseek.available,
                selected: routing.preferredMode == 'deepseek' || routing.mode == 'deepseek',
                onConnect: () => _connect('deepseek'),
              ),
              _providerTile(
                title: 'ChatGPT',
                subtitle: routing.openai.available
                    ? 'ChatGPT / Codex subscription'
                    : 'Connect ChatGPT in Paperclip with this same account, then tap Connect',
                available: routing.openai.available,
                selected: routing.preferredMode == 'openai' || routing.mode == 'openai',
                onConnect: () => _connect('openai'),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: widget.state.connecting ? null : widget.state.loadRouting,
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text('Refresh provider status'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Other providers',
                style: TextStyle(color: PaperclipTheme.foreground, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              const Text(
                'Save an API key for OpenAI, Claude, OpenRouter, Grok, Google, or a custom Chat Completions URL, then Connect agents to it.',
                style: TextStyle(color: PaperclipTheme.muted, height: 1.5),
              ),
              const SizedBox(height: 12),
              if (widget.state.connections.isEmpty)
                const Text('No saved AI connections yet.', style: TextStyle(color: PaperclipTheme.muted)),
              for (final connection in widget.state.connections)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(connection.name, style: const TextStyle(color: PaperclipTheme.foreground)),
                  subtitle: Text(
                    '${connection.provider} · ${connection.method} · ${connection.status}',
                    style: const TextStyle(color: PaperclipTheme.muted, fontSize: 12),
                  ),
                  trailing: TextButton(
                    onPressed: widget.state.connecting ? null : () => _connect('manual', connection: connection),
                    child: const Text('Connect'),
                  ),
                ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _otherProvider,
                decoration: const InputDecoration(labelText: 'Provider'),
                items: const [
                  DropdownMenuItem(value: 'openai', child: Text('OpenAI / ChatGPT API')),
                  DropdownMenuItem(value: 'anthropic', child: Text('Claude')),
                  DropdownMenuItem(value: 'openrouter', child: Text('OpenRouter')),
                  DropdownMenuItem(value: 'xai', child: Text('Grok')),
                  DropdownMenuItem(value: 'google', child: Text('Google')),
                ],
                onChanged: widget.state.connecting
                    ? null
                    : (value) {
                        if (value != null) setState(() => _otherProvider = value);
                      },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _otherNameController,
                decoration: const InputDecoration(labelText: 'Connection name'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _otherKeyController,
                decoration: const InputDecoration(labelText: 'API key'),
                obscureText: true,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _otherBaseUrlController,
                decoration: const InputDecoration(
                  labelText: 'Custom base URL (optional)',
                  hintText: 'https://api.deepseek.com',
                ),
                keyboardType: TextInputType.url,
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: widget.state.connecting ? null : _addOther,
                icon: const Icon(Icons.add_link, size: 16),
                label: const Text('Save provider'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _card(
          child: const Column(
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
                'From a phone or emulator, use the host machine IP instead of 127.0.0.1. Enter the same access token the routing service expects.',
                style: TextStyle(color: PaperclipTheme.muted, height: 1.5),
              ),
            ],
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
