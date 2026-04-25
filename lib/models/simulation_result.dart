class SimulationResult {
  final String taskId;
  final String taskName;

  /// Execution timing
  final int startTime;
  final int endTime;

  /// Delay from expected schedule
  final int delay;

  /// Risk analysis
  final double riskScore;
  final String agentNotes;

  /// Parallel execution grouping
  /// Index of the group this task belongs to
  final int parallelGroupIndex;

  /// Number of tasks in the same group (>1 means parallel)
  final int parallelGroupSize;

  const SimulationResult({
    required this.taskId,
    required this.taskName,
    required this.startTime,
    required this.endTime,
    required this.delay,
    required this.riskScore,
    required this.agentNotes,
    this.parallelGroupIndex = 0,
    this.parallelGroupSize = 1,
  });

  /// Duration of the task
  int get duration => endTime - startTime;

  /// Whether this task runs in parallel with others
  bool get isParallel => parallelGroupSize > 1;

  /// Whether this task experienced delay
  bool get hasDelay => delay > 0;

  /// Risk label for UI display
  String get riskLabel {
    if (riskScore > 0.7) return 'High';
    if (riskScore > 0.4) return 'Medium';
    return 'Low';
  }

  /// Copy method for immutability (used when assigning parallel groups)
  SimulationResult copyWith({
    String? taskId,
    String? taskName,
    int? startTime,
    int? endTime,
    int? delay,
    double? riskScore,
    String? agentNotes,
    int? parallelGroupIndex,
    int? parallelGroupSize,
  }) {
    return SimulationResult(
      taskId: taskId ?? this.taskId,
      taskName: taskName ?? this.taskName,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      delay: delay ?? this.delay,
      riskScore: riskScore ?? this.riskScore,
      agentNotes: agentNotes ?? this.agentNotes,
      parallelGroupIndex: parallelGroupIndex ?? this.parallelGroupIndex,
      parallelGroupSize: parallelGroupSize ?? this.parallelGroupSize,
    );
  }

  /// Convert to Map (for database storage / Supabase)
  Map<String, dynamic> toMap() {
    return {
      'task_id': taskId,
      'task_name': taskName,
      'start_time': startTime,
      'end_time': endTime,
      'delay': delay,
      'risk_score': riskScore,
      'agent_notes': agentNotes,
      'parallel_group_index': parallelGroupIndex,
      'parallel_group_size': parallelGroupSize,
    };
  }

  /// Create from Map (database → object)
  factory SimulationResult.fromMap(Map<String, dynamic> map) {
    return SimulationResult(
      taskId: map['task_id'],
      taskName: map['task_name'],
      startTime: map['start_time'],
      endTime: map['end_time'],
      delay: map['delay'] ?? 0,
      riskScore: (map['risk_score'] as num).toDouble(),
      agentNotes: map['agent_notes'] ?? '',
      parallelGroupIndex: map['parallel_group_index'] ?? 0,
      parallelGroupSize: map['parallel_group_size'] ?? 1,
    );
  }

  @override
  String toString() {
    return 'SimulationResult(task: $taskName, '
        'start: $startTime, end: $endTime, '
        'parallelGroup: $parallelGroupIndex, '
        'groupSize: $parallelGroupSize)';
  }
}
