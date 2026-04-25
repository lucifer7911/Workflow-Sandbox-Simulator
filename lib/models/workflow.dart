class Workflow {
  final String? id;
  final String name;
  final String description;
  final String status;

  Workflow({
    this.id,
    required this.name,
    this.description = '',
    this.status = 'draft',
  });

  /// Returns true if this workflow has been simulated at least once.
  bool get isSimulated => status == 'completed';

  /// Returns true if still in draft / not yet run.
  bool get isDraft => status == 'draft';

  Map<String, dynamic> toMap() => {
    'name': name,
    'description': description,
    'status': status,
  };

  factory Workflow.fromMap(Map<String, dynamic> map) => Workflow(
    id: map['id'],
    name: map['name'],
    description: map['description'] ?? '',
    status: map['status'] ?? 'draft',
  );

  Workflow copyWith({
    String? id,
    String? name,
    String? description,
    String? status,
  }) => Workflow(
    id: id ?? this.id,
    name: name ?? this.name,
    description: description ?? this.description,
    status: status ?? this.status,
  );
}
