import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/task.dart';
import '../services/simulation_engine.dart';

class SimulationResultScreen extends StatelessWidget {
  final SimulationOutput output;
  final List<Task> tasks;

  const SimulationResultScreen({
    super.key,
    required this.output,
    required this.tasks,
  });

  String _taskName(String id) => tasks
      .firstWhere(
        (t) => t.id == id,
        orElse: () => Task(workflowId: '', name: id),
      )
      .name;

  Color _riskColor(double risk) {
    if (risk > 0.7) return Colors.red;
    if (risk > 0.4) return Colors.orange;
    return Colors.green;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Simulation Results'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Top summary cards ──
            Row(
              children: [
                _SummaryCard(
                  label: 'Total Time',
                  value: '${output.totalExecutionTime}u',
                  icon: Icons.timer,
                  color: Colors.deepPurple,
                ),
                const SizedBox(width: 12),
                _SummaryCard(
                  label: 'Resource Use',
                  value:
                      '${(output.resourceUtilization * 100).toStringAsFixed(0)}%',
                  icon: Icons.memory,
                  color: output.resourceUtilization > 0.7
                      ? Colors.red
                      : Colors.teal,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _SummaryCard(
                  label: 'Tasks Run',
                  value: '${output.results.length}',
                  icon: Icons.check_circle,
                  color: Colors.green,
                ),
                const SizedBox(width: 12),
                _SummaryCard(
                  label: 'Critical Path',
                  value: '${output.criticalPath.length} tasks',
                  icon: Icons.warning_amber,
                  color: Colors.orange,
                ),
              ],
            ),

            const SizedBox(height: 24),

            // ── Critical Path ──
            _SectionTitle(' Critical Path'),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red[50],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.red[200]!),
              ),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: output.criticalPath.map((id) {
                  return Chip(
                    label: Text(_taskName(id)),
                    backgroundColor: Colors.red[100],
                    avatar: const Icon(
                      Icons.circle,
                      size: 12,
                      color: Colors.red,
                    ),
                  );
                }).toList(),
              ),
            ),

            const SizedBox(height: 24),

            // ── Gantt-style Bar Chart ──
            _SectionTitle(' Task Execution Timeline'),
            const SizedBox(height: 12),
            SizedBox(
              height: output.results.length * 50.0 + 40,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.start,
                  maxY: output.totalExecutionTime.toDouble() + 2,
                  barTouchData: BarTouchData(
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        final r = output.results[group.x.toInt()];
                        return BarTooltipItem(
                          '${r.taskName}\n'
                          'Start: ${r.startTime}  End: ${r.endTime}\n'
                          'Delay: ${r.delay}',
                          const TextStyle(color: Colors.white, fontSize: 12),
                        );
                      },
                    ),
                  ),
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 100,
                        getTitlesWidget: (value, meta) {
                          final i = value.toInt();
                          if (i >= 0 && i < output.results.length) {
                            return Padding(
                              padding: const EdgeInsets.only(right: 4),
                              child: Text(
                                output.results[i].taskName,
                                style: const TextStyle(fontSize: 10),
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          }
                          return const SizedBox();
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) => Text(
                          '${value.toInt()}',
                          style: const TextStyle(fontSize: 10),
                        ),
                      ),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  barGroups: output.results.asMap().entries.map((entry) {
                    final i = entry.key;
                    final r = entry.value;
                    final isOnCriticalPath = output.criticalPath.contains(
                      r.taskId,
                    );
                    return BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          fromY: r.startTime.toDouble(),
                          toY: r.endTime.toDouble(),
                          color: isOnCriticalPath
                              ? Colors.red
                              : _riskColor(r.riskScore),
                          width: 20,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),

            const SizedBox(height: 24),

            // ── Risk Score Chart ──
            _SectionTitle(' Risk Score per Task'),
            const SizedBox(height: 12),
            SizedBox(
              height: 200,
              child: BarChart(
                BarChartData(
                  maxY: 1.0,
                  barTouchData: BarTouchData(enabled: true),
                  titlesData: FlTitlesData(
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          final i = value.toInt();
                          if (i >= 0 && i < output.results.length) {
                            return Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                output.results[i].taskName.length > 6
                                    ? '${output.results[i].taskName.substring(0, 6)}..'
                                    : output.results[i].taskName,
                                style: const TextStyle(fontSize: 9),
                              ),
                            );
                          }
                          return const SizedBox();
                        },
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 32,
                        getTitlesWidget: (value, meta) => Text(
                          value.toStringAsFixed(1),
                          style: const TextStyle(fontSize: 10),
                        ),
                      ),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  barGroups: output.results.asMap().entries.map((entry) {
                    final i = entry.key;
                    final r = entry.value;
                    return BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          fromY: 0,
                          toY: r.riskScore,
                          color: _riskColor(r.riskScore),
                          width: 20,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),

            const SizedBox(height: 24),

            // ── Agent Report ──
            _SectionTitle(' Agent Analysis Report'),
            const SizedBox(height: 8),
            _AgentCard(
              title: ' Performance',
              content: output.agentReport.performanceSummary,
              color: Colors.deepPurple,
            ),
            const SizedBox(height: 8),
            _AgentCard(
              title: ' Bottleneck',
              content: output.agentReport.bottleneckAnalysis,
              color: Colors.orange,
            ),
            const SizedBox(height: 8),
            _AgentCard(
              title: ' Risk',
              content: output.agentReport.riskAnalysis,
              color: Colors.red,
            ),
            const SizedBox(height: 8),
            _AgentCard(
              title: ' Optimization Tips',
              content: output.agentReport.optimizationTips.join('\n• '),
              color: Colors.green,
            ),

            const SizedBox(height: 24),

            // ── Per task results ──
            _SectionTitle('Task Breakdown'),
            const SizedBox(height: 8),
            ...output.results.map(
              (r) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: _riskColor(r.riskScore).withOpacity(0.2),
                    child: Icon(Icons.task_alt, color: _riskColor(r.riskScore)),
                  ),
                  title: Text(
                    r.taskName,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '⏱ ${r.startTime} → ${r.endTime}  '
                        '| Duration: ${r.duration}u'
                        '${r.delay > 0 ? '  | ⚠️ Delay: ${r.delay}' : ''}',
                      ),
                      Text(
                        r.agentNotes,
                        style: TextStyle(
                          color: _riskColor(r.riskScore),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Risk',
                        style: TextStyle(fontSize: 10, color: Colors.grey[600]),
                      ),
                      Text(
                        r.riskScore.toStringAsFixed(2),
                        style: TextStyle(
                          color: _riskColor(r.riskScore),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

// ── Helper Widgets ──

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _SummaryCard({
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
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                Text(
                  label,
                  style: TextStyle(color: color.withOpacity(0.8), fontSize: 12),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AgentCard extends StatelessWidget {
  final String title;
  final String content;
  final Color color;

  const _AgentCard({
    required this.title,
    required this.content,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: color,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 6),
          Text(content, style: const TextStyle(fontSize: 13, height: 1.5)),
        ],
      ),
    );
  }
}
