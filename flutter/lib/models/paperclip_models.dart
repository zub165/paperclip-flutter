class Company {
  const Company({required this.id, required this.name});

  final String id;
  final String name;

  factory Company.fromJson(Map<String, dynamic> json) {
    return Company(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? json['identifier'] ?? json['id'] ?? 'Untitled company').toString(),
    );
  }
}

class Issue {
  const Issue({
    required this.id,
    required this.identifier,
    required this.title,
    required this.status,
    required this.priority,
    required this.description,
    required this.assigneeAgentId,
    required this.updatedAt,
  });

  final String id;
  final String identifier;
  final String title;
  final String status;
  final String priority;
  final String description;
  final String? assigneeAgentId;
  final String? updatedAt;

  factory Issue.fromJson(Map<String, dynamic> json) {
    return Issue(
      id: (json['id'] ?? '').toString(),
      identifier: (json['identifier'] ?? '').toString(),
      title: (json['title'] ?? 'Untitled issue').toString(),
      status: (json['status'] ?? 'todo').toString(),
      priority: (json['priority'] ?? 'medium').toString(),
      description: (json['description'] ?? '').toString(),
      assigneeAgentId: json['assigneeAgentId']?.toString(),
      updatedAt: json['updatedAt']?.toString(),
    );
  }
}

class Agent {
  const Agent({
    required this.id,
    required this.name,
    required this.status,
    required this.adapterType,
    required this.model,
    required this.provider,
    required this.runtimeProvider,
  });

  final String id;
  final String name;
  final String status;
  final String adapterType;
  final String? model;
  final String? provider;
  final String? runtimeProvider;

  String get routingLabel {
    final resolvedModel = model ?? 'no model';
    final resolvedProvider = provider ?? runtimeProvider;
    if (resolvedProvider == null || resolvedProvider.isEmpty) return resolvedModel;
    return '$resolvedProvider/$resolvedModel';
  }

  factory Agent.fromJson(Map<String, dynamic> json) {
    final adapterConfig = json['adapterConfig'];
    final runtimeConfig = json['runtimeConfig'];
    final aiConnection = runtimeConfig is Map ? runtimeConfig['aiConnection'] : null;
    return Agent(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? 'Unnamed agent').toString(),
      status: (json['status'] ?? 'idle').toString(),
      adapterType: (json['adapterType'] ?? '').toString(),
      model: adapterConfig is Map ? adapterConfig['model']?.toString() : null,
      provider: adapterConfig is Map ? adapterConfig['provider']?.toString() : null,
      runtimeProvider: aiConnection is Map ? aiConnection['provider']?.toString() : null,
    );
  }
}

class AiConnection {
  const AiConnection({
    required this.id,
    required this.grantId,
    required this.provider,
    required this.method,
    required this.name,
    required this.status,
    required this.routingBaseUrl,
  });

  final String id;
  final String grantId;
  final String provider;
  final String method;
  final String name;
  final String status;
  final String? routingBaseUrl;

  bool get isDeepseek =>
      (routingBaseUrl ?? '').toLowerCase().contains('deepseek.com') ||
      name.toLowerCase().contains('deepseek');

  bool get isChatGpt => provider == 'openai' && method == 'subscription';

  factory AiConnection.fromJson(Map<String, dynamic> json) {
    final routing = json['routing'];
    return AiConnection(
      id: (json['id'] ?? '').toString(),
      grantId: (json['grantId'] ?? '').toString(),
      provider: (json['provider'] ?? '').toString(),
      method: (json['method'] ?? '').toString(),
      name: (json['name'] ?? json['accountLabel'] ?? 'Connection').toString(),
      status: (json['status'] ?? '').toString(),
      routingBaseUrl: routing is Map ? routing['baseUrl']?.toString() : null,
    );
  }
}

class ProviderProbe {
  const ProviderProbe({required this.available, this.detail, this.model});

  final bool available;
  final String? detail;
  final String? model;

  factory ProviderProbe.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const ProviderProbe(available: false);
    return ProviderProbe(
      available: json['available'] == true,
      detail: json['detail']?.toString(),
      model: json['model']?.toString(),
    );
  }
}

class RoutingStatus {
  const RoutingStatus({
    required this.preferredMode,
    required this.mode,
    required this.llamaBaseUrl,
    required this.llama,
    required this.deepseek,
    required this.openai,
    required this.watcherReachable,
    required this.updatedAt,
  });

  final String preferredMode;
  final String? mode;
  final String llamaBaseUrl;
  final ProviderProbe llama;
  final ProviderProbe deepseek;
  final ProviderProbe openai;
  final bool watcherReachable;
  final String? updatedAt;

  factory RoutingStatus.fromJson(Map<String, dynamic> json, {required bool watcherReachable}) {
    return RoutingStatus(
      preferredMode: (json['preferredMode'] ?? 'auto').toString(),
      mode: json['mode']?.toString(),
      llamaBaseUrl: (json['llamaBaseUrl'] ?? 'http://192.168.4.113:11434').toString(),
      llama: ProviderProbe.fromJson(json['llama'] is Map ? Map<String, dynamic>.from(json['llama'] as Map) : null),
      deepseek: ProviderProbe.fromJson(json['deepseek'] is Map ? Map<String, dynamic>.from(json['deepseek'] as Map) : null),
      openai: ProviderProbe.fromJson(json['openai'] is Map ? Map<String, dynamic>.from(json['openai'] as Map) : null),
      watcherReachable: watcherReachable,
      updatedAt: json['updatedAt']?.toString(),
    );
  }

  factory RoutingStatus.offline({String llamaBaseUrl = 'http://192.168.4.113:11434'}) {
    return RoutingStatus(
      preferredMode: 'auto',
      mode: null,
      llamaBaseUrl: llamaBaseUrl,
      llama: const ProviderProbe(available: false, detail: 'Routing service is not running'),
      deepseek: const ProviderProbe(available: false),
      openai: const ProviderProbe(available: false),
      watcherReachable: false,
      updatedAt: null,
    );
  }
}

class IssueComment {
  const IssueComment({
    required this.id,
    required this.body,
    required this.authorType,
    required this.createdAt,
  });

  final String id;
  final String body;
  final String authorType;
  final String? createdAt;

  factory IssueComment.fromJson(Map<String, dynamic> json) {
    return IssueComment(
      id: (json['id'] ?? '').toString(),
      body: (json['body'] ?? '').toString(),
      authorType: (json['authorType'] ?? json['author']?['type'] ?? 'user').toString(),
      createdAt: json['createdAt']?.toString(),
    );
  }
}
