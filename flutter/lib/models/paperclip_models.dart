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
