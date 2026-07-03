import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/providers/auth_provider.dart';

final kpiProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  final auth = ref.read(authProvider);
  if (auth == null) return {'todo_completion_rate': 0.0, 'habit_completion_rate': 0.0};
  try {
    final res = await ApiClient.dio.get('/analytics/kpi/${auth.id}');
    return res.data;
  } catch (e) {
    print('KPI error: $e');
    return {'todo_completion_rate': 0.0, 'habit_completion_rate': 0.0};
  }
});

class KpiDashboardPage extends ConsumerWidget {
  const KpiDashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kpiAsync = ref.watch(kpiProvider);
    
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text('Performance KPI', style: TextStyle(fontWeight: FontWeight.w900, color: Colors.black87, fontSize: 24)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.black87),
          onPressed: () => context.pop(),
        ),
      ),
      body: kpiAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
        data: (kpi) {
          final double todoSla = (kpi['todo_completion_rate'] as num?)?.toDouble() ?? 0.0;
          final double habitSla = (kpi['habit_completion_rate'] as num?)?.toDouble() ?? 0.0;
          final double overallSla = (todoSla + habitSla) / 2;

          Widget buildKpiCard(String title, double percentage, Color color, IconData icon) {
            return Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.grey.shade100, width: 2),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4)),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle),
                    child: Icon(icon, color: color, size: 32),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87)),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: LinearProgressIndicator(
                            value: percentage,
                            backgroundColor: Colors.grey.shade200,
                            color: color,
                            minHeight: 8,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Text(
                    '${(percentage * 100).toStringAsFixed(1)}%',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 24, color: color),
                  ),
                ],
              ),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Overall SLA Banner
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E293B),
                    borderRadius: BorderRadius.circular(32),
                    boxShadow: [
                      BoxShadow(color: const Color(0xFF1E293B).withOpacity(0.2), blurRadius: 20, offset: const Offset(0, 10))
                    ],
                  ),
                  child: Column(
                    children: [
                      const Text('OVERALL SLA', style: TextStyle(color: Colors.white70, fontSize: 14, letterSpacing: 2, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Text(
                        '${(overallSla * 100).toStringAsFixed(1)}%',
                        style: const TextStyle(fontSize: 64, fontWeight: FontWeight.w900, color: Colors.white),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        overallSla >= 0.8 ? 'Excellent Performance! Keep it up.' : 'Requires Improvement. Stay focused.',
                        style: TextStyle(color: overallSla >= 0.8 ? Colors.greenAccent : Colors.orangeAccent, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                const Text('Metrics Breakdown', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.black87)),
                const SizedBox(height: 16),
                
                buildKpiCard('Task Resolution Rate', todoSla, const Color(0xFF6B4EFF), Icons.task_alt),
                buildKpiCard('Habit Compliance', habitSla, const Color(0xFF00B4D8), Icons.loop),
              ],
            ),
          );
        },
      ),
    );
  }
}
