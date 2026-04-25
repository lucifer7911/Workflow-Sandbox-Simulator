import '../models/task.dart';
import '../models/simulation_result.dart';

class SimulationEngine {
  final List<Task> tasks;
  final List<Map<String, dynamic>> dependencies;

  SimulationEngine({required this.tasks, required this.dependencies});

  Map<String, dynamic> _buildGraph() {
    final adjacency = <String, List<String>>{};
    final inDegree = <String, int>{};
    final reverseAdj = <String, List<String>>{};

    for (final task in tasks) {
      adjacency[task.id!] = [];
      reverseAdj[task.id!] = [];
      inDegree[task.id!] = 0;
    }

    for (final dep in dependencies) {
      final from = dep['from_task_id'];
      final to = dep['to_task_id'];
      adjacency[from]?.add(to);
      reverseAdj[to]?.add(from);
      inDegree[to] = (inDegree[to] ?? 0) + 1;
    }

    return {
      'adjacency': adjacency,
      'inDegree': inDegree,
      'reverseAdj': reverseAdj,
    };
  }

  List<String> _topologicalSort(
    Map<String, List<String>> adjacency,
    Map<String, int> inDegree,
  ) {
    final queue = <String>[];
    final sorted = <String>[];
    final degree = Map<String, int>.from(inDegree);

    for (final id in degree.keys) {
      if (degree[id] == 0) queue.add(id);
    }

    while (queue.isNotEmpty) {
      final node = queue.removeAt(0);
      sorted.add(node);
      for (final neighbor in adjacency[node] ?? []) {
        degree[neighbor] = (degree[neighbor] ?? 1) - 1;
        if (degree[neighbor] == 0) queue.add(neighbor);
      }
    }

    return sorted;
  }

  Map<String, int> _computeEarliestFinish(
    List<String> topoOrder,
    Map<String, List<String>> reverseAdj,
    Map<String, int> execTimeMap,
  ) {
    final earliestFinish = <String, int>{};
    for (final id in topoOrder) {
      final parents = reverseAdj[id] ?? [];
      final maxParentFinish = parents.isEmpty
          ? 0
          : parents
                .map((p) => earliestFinish[p] ?? 0)
                .reduce((a, b) => a > b ? a : b);
      earliestFinish[id] = maxParentFinish + (execTimeMap[id] ?? 1);
    }
    return earliestFinish;
  }

  List<String> _extractCriticalPath(
    Map<String, int> earliestFinish,
    Map<String, List<String>> reverseAdj,
  ) {
    String current = earliestFinish.entries
        .reduce((a, b) => a.value > b.value ? a : b)
        .key;

    final path = <String>[];
    while (true) {
      path.insert(0, current);
      final parents = reverseAdj[current] ?? [];
      if (parents.isEmpty) break;

      current = parents.reduce(
        (a, b) => (earliestFinish[a] ?? 0) > (earliestFinish[b] ?? 0) ? a : b,
      );
    }
    return path;
  }

  SimulationOutput simulate() {
    final graph = _buildGraph();
    final adjacency = graph['adjacency'] as Map<String, List<String>>;
    final inDegree = graph['inDegree'] as Map<String, int>;
    final reverseAdj = graph['reverseAdj'] as Map<String, List<String>>;

    final taskMap = {for (final t in tasks) t.id!: t};
    final execTimeMap = {for (final t in tasks) t.id!: t.executionTime};

    final topoOrder = _topologicalSort(adjacency, inDegree);
    final hasCycle = topoOrder.length < tasks.length;

    if (hasCycle) {
      return SimulationOutput(
        results: [],
        totalExecutionTime: 0,
        resourceUtilization: 0,
        criticalPath: [],
        bottleneckTaskId: '',
        hasCycle: true,
        agentReport: AgentReport(
          performanceSummary:
              'Simulation failed: circular dependency detected.',
          bottleneckAnalysis: 'Fix circular dependencies before simulating.',
          riskAnalysis: 'High risk — workflow cannot complete.',
          optimizationTips: ['Remove circular dependencies.'],
        ),
      );
    }

    final earliestFinish = _computeEarliestFinish(
      topoOrder,
      reverseAdj,
      execTimeMap,
    );
    final earliestStart = <String, int>{};
    for (final id in topoOrder) {
      final parents = reverseAdj[id] ?? [];
      earliestStart[id] = parents.isEmpty
          ? 0
          : parents
                .map((p) => earliestFinish[p] ?? 0)
                .reduce((a, b) => a > b ? a : b);
    }

    final results = <SimulationResult>[];
    for (final id in topoOrder) {
      final task = taskMap[id]!;
      final start = earliestStart[id] ?? 0;
      final end = earliestFinish[id] ?? 0;

      final riskScore =
          ((task.resourceRequirement / 10.0) * 0.5 +
                  (task.executionTime / 20.0).clamp(0.0, 0.5))
              .clamp(0.0, 1.0);

      final delay = task.resourceRequirement > 7 ? 2 : 0;

      results.add(
        SimulationResult(
          taskId: id,
          taskName: task.name,
          startTime: start,
          endTime: end + delay,
          delay: delay,
          riskScore: riskScore,
          agentNotes: _generateTaskNote(task, riskScore),
        ),
      );
    }

    final criticalPath = _extractCriticalPath(earliestFinish, reverseAdj);
    final totalTime = earliestFinish.values.reduce((a, b) => a > b ? a : b);
    final bottleneckId = earliestFinish.entries
        .reduce((a, b) => a.value > b.value ? a : b)
        .key;

    final avgResource = tasks.isEmpty
        ? 0.0
        : tasks.map((t) => t.resourceRequirement).reduce((a, b) => a + b) /
              tasks.length;
    final resourceUtil = avgResource / 10.0;

    final agentReport = _generateAgentReport(
      results: results,
      criticalPath: criticalPath,
      taskMap: taskMap,
      totalTime: totalTime,
      resourceUtil: resourceUtil,
    );

    return SimulationOutput(
      results: results,
      totalExecutionTime: totalTime,
      resourceUtilization: resourceUtil,
      criticalPath: criticalPath,
      bottleneckTaskId: bottleneckId,
      hasCycle: false,
      agentReport: agentReport,
    );
  }

  String _generateTaskNote(Task task, double riskScore) {
    if (riskScore > 0.7) return '⚠️ High risk task — monitor closely';
    if (riskScore > 0.4) return '🔶 Moderate risk — has resource pressure';
    return '✅ Low risk — stable execution expected';
  }

  AgentReport _generateAgentReport({
    required List<SimulationResult> results,
    required List<String> criticalPath,
    required Map<String, Task> taskMap,
    required int totalTime,
    required double resourceUtil,
  }) {
    final highRisk = results.where((r) => r.riskScore > 0.7).toList();
    final delayed = results.where((r) => r.delay > 0).toList();
    final criticalNames = criticalPath
        .map((id) => taskMap[id]?.name ?? id)
        .toList();

    final performance =
        'Total execution time: $totalTime units. '
        'Resource utilization: ${(resourceUtil * 100).toStringAsFixed(1)}%. '
        '${totalTime > 15 ? "⚠️ Workflow is long — consider parallelizing tasks." : "✅ Execution time is acceptable."}';

    final bottleneck =
        'Critical path: ${criticalNames.join(" → ")}. '
        'These tasks directly impact completion time. '
        '${criticalPath.length > 3 ? "Consider breaking down large tasks on this path." : "Critical path length is manageable."}';

    final risk = highRisk.isEmpty
        ? ' No high-risk tasks detected.'
        : ' High-risk tasks: ${highRisk.map((r) => r.taskName).join(", ")}. '
              'These have high resource demands and may cause delays.';

    final tips = <String>[];
    if (resourceUtil > 0.7) {
      tips.add('Reduce resource requirements on heavy tasks');
    }
    if (delayed.isNotEmpty) {
      tips.add(
        'Investigate delays in: ${delayed.map((d) => d.taskName).join(", ")}',
      );
    }
    if (criticalPath.length > 3) {
      tips.add('Parallelize tasks not on the critical path');
    }
    if (tips.isEmpty) tips.add('Workflow looks well optimized!');

    return AgentReport(
      performanceSummary: performance,
      bottleneckAnalysis: bottleneck,
      riskAnalysis: risk,
      optimizationTips: tips,
    );
  }
}

class SimulationOutput {
  final List<SimulationResult> results;
  final int totalExecutionTime;
  final double resourceUtilization;
  final List<String> criticalPath;
  final String bottleneckTaskId;
  final bool hasCycle;
  final AgentReport agentReport;

  SimulationOutput({
    required this.results,
    required this.totalExecutionTime,
    required this.resourceUtilization,
    required this.criticalPath,
    required this.bottleneckTaskId,
    required this.hasCycle,
    required this.agentReport,
  });
}

class AgentReport {
  final String performanceSummary;
  final String bottleneckAnalysis;
  final String riskAnalysis;
  final List<String> optimizationTips;

  AgentReport({
    required this.performanceSummary,
    required this.bottleneckAnalysis,
    required this.riskAnalysis,
    required this.optimizationTips,
  });
}
