import 'package:flutter/material.dart';
import '../models/workflow.dart';
import '../models/task.dart';
import '../services/supabase_service.dart';
import '../services/simulation_engine.dart';
import 'simulation_result_screen.dart';

class WorkflowDetailScreen extends StatefulWidget {
  final Workflow workflow;
  const WorkflowDetailScreen({super.key, required this.workflow});

  @override
  State<WorkflowDetailScreen> createState() => _WorkflowDetailScreenState();
}

class _WorkflowDetailScreenState extends State<WorkflowDetailScreen> {
  final _service = SupabaseService();
  List<Task> _tasks = [];
  List<Map<String, dynamic>> _dependencies = [];
  bool _loading = true;
  bool _simulating = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final tasks = await _service.getTasks(widget.workflow.id!);
    final deps = await _service.getDependencies(widget.workflow.id!);
    setState(() {
      _tasks = tasks;
      _dependencies = deps;
      _loading = false;
    });
  }

  // Get task name by id
  String _taskName(String id) => _tasks
      .firstWhere(
        (t) => t.id == id,
        orElse: () => Task(workflowId: '', name: 'Unknown'),
      )
      .name;

  void _showAddTaskDialog() {
    final nameCtrl = TextEditingController();
    int execTime = 1;
    int resource = 1;
    int priority = 1;

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Add Task'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Task Name',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                // Execution time slider
                Text('Execution Time: $execTime units'),
                Slider(
                  value: execTime.toDouble(),
                  min: 1,
                  max: 20,
                  divisions: 19,
                  label: '$execTime',
                  onChanged: (v) => setS(() => execTime = v.toInt()),
                ),
                // Resource requirement slider
                Text('Resource Requirement: $resource / 10'),
                Slider(
                  value: resource.toDouble(),
                  min: 1,
                  max: 10,
                  divisions: 9,
                  label: '$resource',
                  activeColor: resource > 7 ? Colors.red : Colors.deepPurple,
                  onChanged: (v) => setS(() => resource = v.toInt()),
                ),
                // Priority slider
                Text('Priority: $priority'),
                Slider(
                  value: priority.toDouble(),
                  min: 1,
                  max: 5,
                  divisions: 4,
                  label: '$priority',
                  activeColor: Colors.orange,
                  onChanged: (v) => setS(() => priority = v.toInt()),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.isEmpty) return;
                await _service.createTask(
                  Task(
                    workflowId: widget.workflow.id!,
                    name: nameCtrl.text,
                    executionTime: execTime,
                    resourceRequirement: resource,
                    priority: priority,
                  ),
                );
                Navigator.pop(context);
                _loadData();
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddDependencyDialog() {
    if (_tasks.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Need at least 2 tasks to add dependency'),
        ),
      );
      return;
    }

    String? fromId = _tasks[0].id;
    String? toId = _tasks[1].id;

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Add Dependency'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'This task must finish FIRST:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              DropdownButton<String>(
                value: fromId,
                isExpanded: true,
                items: _tasks
                    .map(
                      (t) => DropdownMenuItem(value: t.id, child: Text(t.name)),
                    )
                    .toList(),
                onChanged: (v) => setS(() => fromId = v),
              ),
              const SizedBox(height: 12),
              const Text(
                'Before THIS task starts:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              DropdownButton<String>(
                value: toId,
                isExpanded: true,
                items: _tasks
                    .map(
                      (t) => DropdownMenuItem(value: t.id, child: Text(t.name)),
                    )
                    .toList(),
                onChanged: (v) => setS(() => toId = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (fromId == toId) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('A task cannot depend on itself'),
                    ),
                  );
                  return;
                }
                await _service.addDependency(
                  workflowId: widget.workflow.id!,
                  fromTaskId: fromId!,
                  toTaskId: toId!,
                );
                Navigator.pop(context);
                _loadData();
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _runSimulation() async {
    if (_tasks.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least one task first')),
      );
      return;
    }

    setState(() => _simulating = true);

    // Run simulation engine
    final engine = SimulationEngine(tasks: _tasks, dependencies: _dependencies);
    final output = engine.simulate();

    if (output.hasCycle) {
      setState(() => _simulating = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            ' Circular dependency detected! Fix before simulating.',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Save to Supabase
    final runId = await _service.createSimulationRun(
      workflowId: widget.workflow.id!,
      totalTime: output.totalExecutionTime,
      resourceUtil: output.resourceUtilization,
      bottleneckTaskId: output.bottleneckTaskId,
    );

    final resultsToSave = output.results
        .map(
          (r) => {
            'run_id': runId,
            'task_id': r.taskId,
            'start_time': r.startTime,
            'end_time': r.endTime,
            'delay': r.delay,
            'risk_score': r.riskScore,
            'agent_notes': r.agentNotes,
          },
        )
        .toList();

    await _service.saveSimulationResults(runId: runId, results: resultsToSave);

    setState(() => _simulating = false);

    // Navigate to results
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SimulationResultScreen(output: output, tasks: _tasks),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.workflow.name),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        actions: [
          if (_simulating)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              ),
            )
          else
            TextButton.icon(
              onPressed: _runSimulation,
              icon: const Icon(Icons.play_arrow, color: Colors.white),
              label: const Text(
                'Simulate',
                style: TextStyle(color: Colors.white),
              ),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Summary cards
                  Row(
                    children: [
                      _StatCard(
                        label: 'Tasks',
                        value: '${_tasks.length}',
                        icon: Icons.task,
                        color: Colors.deepPurple,
                      ),
                      const SizedBox(width: 12),
                      _StatCard(
                        label: 'Dependencies',
                        value: '${_dependencies.length}',
                        icon: Icons.link,
                        color: Colors.teal,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Tasks section
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Tasks',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      ElevatedButton.icon(
                        onPressed: _showAddTaskDialog,
                        icon: const Icon(Icons.add, size: 16),
                        label: const Text('Add Task'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.deepPurple,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _tasks.isEmpty
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(16),
                            child: Text(
                              'No tasks yet',
                              style: TextStyle(color: Colors.grey),
                            ),
                          ),
                        )
                      : ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _tasks.length,
                          itemBuilder: (_, i) {
                            final t = _tasks[i];
                            final risk =
                                ((t.resourceRequirement / 10.0) * 0.5 +
                                        (t.executionTime / 20.0).clamp(
                                          0.0,
                                          0.5,
                                        ))
                                    .clamp(0.0, 1.0);
                            return Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: risk > 0.7
                                      ? Colors.red[100]
                                      : risk > 0.4
                                      ? Colors.orange[100]
                                      : Colors.green[100],
                                  child: Text(
                                    '${i + 1}',
                                    style: TextStyle(
                                      color: risk > 0.7
                                          ? Colors.red
                                          : risk > 0.4
                                          ? Colors.orange
                                          : Colors.green,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                title: Text(t.name),
                                subtitle: Text(
                                  ' ${t.executionTime}u  '
                                  ' ${t.resourceRequirement}/10  '
                                  ' P${t.priority}',
                                ),
                                trailing: IconButton(
                                  icon: const Icon(
                                    Icons.delete,
                                    color: Colors.red,
                                    size: 20,
                                  ),
                                  onPressed: () async {
                                    await _service.deleteTask(t.id!);
                                    _loadData();
                                  },
                                ),
                              ),
                            );
                          },
                        ),

                  const SizedBox(height: 20),

                  // Dependencies section
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Dependencies',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      ElevatedButton.icon(
                        onPressed: _showAddDependencyDialog,
                        icon: const Icon(Icons.link, size: 16),
                        label: const Text('Add Link'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.teal,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _dependencies.isEmpty
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(16),
                            child: Text(
                              'No dependencies yet',
                              style: TextStyle(color: Colors.grey),
                            ),
                          ),
                        )
                      : ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _dependencies.length,
                          itemBuilder: (_, i) {
                            final d = _dependencies[i];
                            return Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                leading: const Icon(
                                  Icons.arrow_forward,
                                  color: Colors.teal,
                                ),
                                title: Text(
                                  '${_taskName(d['from_task_id'])}  →  '
                                  '${_taskName(d['to_task_id'])}',
                                ),
                                subtitle: const Text(
                                  'First task must complete before second',
                                ),
                                trailing: IconButton(
                                  icon: const Icon(
                                    Icons.delete,
                                    color: Colors.red,
                                    size: 20,
                                  ),
                                  onPressed: () async {
                                    await _service.deleteDependency(d['id']);
                                    _loadData();
                                  },
                                ),
                              ),
                            );
                          },
                        ),
                ],
              ),
            ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                Text(label, style: TextStyle(color: color.withOpacity(0.8))),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
