import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/planner_entities.dart';
import '../providers/planner_providers.dart';
import '../widgets/item_detail_sheet.dart';
import '../widgets/planner_theme.dart';

class GoalsProjectsPage extends ConsumerWidget {
  const GoalsProjectsPage({super.key});

  Future<void> _showCreateGoalDialog(BuildContext context, WidgetRef ref) async {
    final titleCtrl = TextEditingController();
    String horizon = 'QUARTERLY';
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Goal / OKR Baru'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Target Goal'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: horizon,
                decoration: const InputDecoration(labelText: 'Horizon'),
                items: const ['YEARLY', 'QUARTERLY', 'MONTHLY']
                    .map((h) => DropdownMenuItem(value: h, child: Text(h)))
                    .toList(),
                onChanged: (v) => setState(() => horizon = v ?? horizon),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
            ElevatedButton(
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty) return;
                await ref.read(plannerRepositoryProvider).createGoal(
                      title: titleCtrl.text.trim(),
                      horizon: horizon,
                    );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showCreateProjectDialog(
    BuildContext context,
    WidgetRef ref,
    List<PlannerGoal> goals,
  ) async {
    final nameCtrl = TextEditingController();
    String? goalId;
    String defaultView = 'KANBAN';
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Project Baru'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Nama Project'),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String?>(
                initialValue: goalId,
                decoration: const InputDecoration(labelText: 'Tautkan Goal'),
                items: [
                  const DropdownMenuItem<String?>(value: null, child: Text('None')),
                  ...goals.map((g) => DropdownMenuItem<String?>(
                        value: g.id,
                        child: Text(g.title, overflow: TextOverflow.ellipsis),
                      )),
                ],
                onChanged: (v) => setState(() => goalId = v),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: defaultView,
                decoration: const InputDecoration(labelText: 'Default View'),
                items: const ['LIST', 'KANBAN', 'TIMELINE']
                    .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                    .toList(),
                onChanged: (v) => setState(() => defaultView = v ?? defaultView),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                await ref.read(plannerRepositoryProvider).createProject(
                      name: nameCtrl.text.trim(),
                      goalId: goalId,
                      defaultView: defaultView,
                    );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goals = ref.watch(plannerGoalsProvider).valueOrNull ?? const [];
    final projects = ref.watch(plannerProjectsProvider).valueOrNull ?? const [];
    final items = ref.watch(plannerItemsProvider).valueOrNull ?? const [];
    final triageInbox = items
        .where((i) => !i.isSubtask && i.status == 'INBOX' && !i.isCompleted)
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      children: [
        // Strategic Goals Hierarchy
        Row(
          children: [
            const Text(
              'Multi-Horizon Goals / OKRs',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const Spacer(),
            TextButton.icon(
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Goal'),
              onPressed: () => _showCreateGoalDialog(context, ref),
            ),
          ],
        ),
        if (goals.isEmpty)
          _emptyCard('Belum ada Goal. Buat Yearly Vision, Quarterly OKR, atau Monthly Milestone.')
        else
          ...['YEARLY', 'QUARTERLY', 'MONTHLY'].map((horizon) {
            final group = goals.where((g) => g.horizon == horizon).toList();
            if (group.isEmpty) return const SizedBox.shrink();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 8, bottom: 6),
                  child: Text(
                    horizon,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: PlannerTheme.accent,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
                ...group.map((g) {
                  final color = PlannerTheme.parseHex(g.colorHex);
                  final linkedCount = items.where((i) => i.goalId == g.id && !i.isSubtask).length;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                g.title,
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                              ),
                            ),
                            Text(
                              '${g.progressPct}%',
                              style: TextStyle(fontWeight: FontWeight.w800, color: color),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: (g.progressPct / 100.0).clamp(0.0, 1.0),
                            minHeight: 6,
                            backgroundColor: const Color(0xFFE2E8F0),
                            valueColor: AlwaysStoppedAnimation<Color>(color),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '$linkedCount tugas terhubung',
                          style: const TextStyle(fontSize: 11, color: PlannerTheme.textMuted),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            );
          }),

        const SizedBox(height: 18),
        // Projects Grid
        Row(
          children: [
            const Text(
              'Projects',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const Spacer(),
            TextButton.icon(
              icon: const Icon(Icons.create_new_folder_outlined, size: 18),
              label: const Text('Project'),
              onPressed: () => _showCreateProjectDialog(context, ref, goals),
            ),
          ],
        ),
        if (projects.isEmpty)
          _emptyCard('Belum ada Project. Kelompokkan tugas Anda untuk Kanban & Timeline.')
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.55,
            ),
            itemCount: projects.length,
            itemBuilder: (_, idx) {
              final p = projects[idx];
              final color = PlannerTheme.parseHex(p.colorHex);
              final count = items.where((i) => i.projectId == p.id && !i.isSubtask).length;
              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: color.withValues(alpha: 0.2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.folder_rounded, color: color, size: 20),
                        const Spacer(),
                        Text(
                          p.defaultView,
                          style: const TextStyle(fontSize: 10, color: PlannerTheme.textMuted),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                        ),
                        Text(
                          '$count item',
                          style: const TextStyle(fontSize: 11, color: PlannerTheme.textMuted),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),

        const SizedBox(height: 18),
        // Someday / Triage Inbox
        const Text(
          'Triage Inbox / Parking Lot',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        if (triageInbox.isEmpty)
          _emptyCard('Inbox Zero! Semua tugas sudah diprioritaskan.')
        else
          ...triageInbox.map((i) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: ListTile(
                  title: Text(i.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  subtitle: Text('${PlannerTheme.priorityLabel(i.priority)} · ${i.estimatedMinutes}m · ${i.energyLevel}'),
                  trailing: TextButton(
                    child: const Text('Schedule'),
                    onPressed: () => ItemDetailSheet.show(context, i),
                  ),
                ),
              )),
      ],
    );
  }

  Widget _emptyCard(String text) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          text,
          style: const TextStyle(fontSize: 12.5, color: PlannerTheme.textMuted),
        ),
      );
}
