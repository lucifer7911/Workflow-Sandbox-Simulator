import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/workflow.dart';
import '../models/task.dart';

class SupabaseService {
  final _client = Supabase.instance.client;

  // --- Workflows ---
  Future<List<Workflow>> getWorkflows() async {
    final res = await _client
        .from('workflows')
        .select()
        .order('created_at', ascending: false);
    return (res as List).map((e) => Workflow.fromMap(e)).toList();
  }

  Future<Workflow?> createWorkflow(Workflow workflow) async {
    try {
      final res = await _client
          .from('workflows')
          .insert(workflow.toMap())
          .select()
          .single();
      print(' Created workflow: $res');
      return Workflow.fromMap(res);
    } catch (e) {
      print(' Error creating workflow: $e');
      return null;
    }
  }

  Future<void> deleteWorkflow(String id) async {
    await _client.from('workflows').delete().eq('id', id);
  }

  // --- Tasks ---
  Future<List<Task>> getTasks(String workflowId) async {
    final res = await _client
        .from('tasks')
        .select()
        .eq('workflow_id', workflowId)
        .order('created_at');
    return (res as List).map((e) => Task.fromMap(e)).toList();
  }

  Future<Task> createTask(Task task) async {
    final res = await _client
        .from('tasks')
        .insert(task.toMap())
        .select()
        .single();
    return Task.fromMap(res);
  }

  Future<void> deleteTask(String id) async {
    await _client.from('tasks').delete().eq('id', id);
  }

  // --- Dependencies ---
  Future<List<Map<String, dynamic>>> getDependencies(String workflowId) async {
    final res = await _client
        .from('task_dependencies')
        .select()
        .eq('workflow_id', workflowId);
    return List<Map<String, dynamic>>.from(res);
  }

  Future<void> addDependency({
    required String workflowId,
    required String fromTaskId,
    required String toTaskId,
  }) async {
    await _client.from('task_dependencies').insert({
      'workflow_id': workflowId,
      'from_task_id': fromTaskId,
      'to_task_id': toTaskId,
    });
  }

  Future<void> deleteDependency(String id) async {
    await _client.from('task_dependencies').delete().eq('id', id);
  }

  // --- Simulation Run ---
  Future<String> createSimulationRun({
    required String workflowId,
    required int totalTime,
    required double resourceUtil,
    required String bottleneckTaskId,
  }) async {
    final res = await _client
        .from('simulation_runs')
        .insert({
          'workflow_id': workflowId,
          'status': 'completed',
          'completed_at': DateTime.now().toIso8601String(),
          'total_execution_time': totalTime,
          'resource_utilization': resourceUtil,
          'bottleneck_task_id': bottleneckTaskId,
        })
        .select()
        .single();
    return res['id'];
  }

  Future<void> saveSimulationResults({
    required String runId,
    required List<Map<String, dynamic>> results,
  }) async {
    await _client.from('simulation_results').insert(results);
  }
}
