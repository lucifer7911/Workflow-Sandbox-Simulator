class Task {
  final String? id;
  final String workflowId;
  final String name;
  final int executionTime;
  final int resourceRequirement;
  final int priority;
  String status;

  Task({
    this.id,
    required this.workflowId,
    required this.name,
    this.executionTime = 1,
    this.resourceRequirement = 1,
    this.priority = 1,
    this.status = 'pending',
  });

  /// Risk score derived from resource requirement and execution time.
  /// Matches the formula used in SimulationEngine.
  double get riskScore =>
      ((resourceRequirement / 10.0) * 0.5 +
              (executionTime / 20.0).clamp(0.0, 0.5))
          .clamp(0.0, 1.0);

  /// Human-readable risk level label.
  String get riskLabel {
    if (riskScore > 0.7) return 'High';
    if (riskScore > 0.4) return 'Medium';
    return 'Low';
  }

  Map<String, dynamic> toMap() => {
    'workflow_id': workflowId,
    'name': name,
    'execution_time': executionTime,
    'resource_requirement': resourceRequirement,
    'priority': priority,
    'status': status,
  };

  factory Task.fromMap(Map<String, dynamic> map) => Task(
    id: map['id'],
    workflowId: map['workflow_id'],
    name: map['name'],
    executionTime: map['execution_time'] ?? 1,
    resourceRequirement: map['resource_requirement'] ?? 1,
    priority: map['priority'] ?? 1,
    status: map['status'] ?? 'pending',
  );

  Task copyWith({
    String? id,
    String? workflowId,
    String? name,
    int? executionTime,
    int? resourceRequirement,
    int? priority,
    String? status,
  }) => Task(
    id: id ?? this.id,
    workflowId: workflowId ?? this.workflowId,
    name: name ?? this.name,
    executionTime: executionTime ?? this.executionTime,
    resourceRequirement: resourceRequirement ?? this.resourceRequirement,
    priority: priority ?? this.priority,
    status: status ?? this.status,
  );
}
