import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/planner_entities.dart';
import '../providers/planner_providers.dart';
import '../widgets/planner_theme.dart';

class RitualWizardPage extends ConsumerStatefulWidget {
  const RitualWizardPage({super.key});

  @override
  ConsumerState<RitualWizardPage> createState() => _RitualWizardPageState();
}

class _RitualWizardPageState extends ConsumerState<RitualWizardPage> {
  int _section = 0; // 0 Startup, 1 Shutdown, 2 Weekly, 3 Blueprints
  final Set<String> _selectedMitIds = {};
  int _energyRating = 4;
  final _reflectionCtrl = TextEditingController();

  @override
  void dispose() {
    _reflectionCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(plannerItemsProvider).valueOrNull ?? const [];
    final date = ref.watch(selectedPlannerDateProvider);
    final openTasks = items.where((i) => !i.isSubtask && !i.isCompleted && i.status != 'CANCELED').toList();
    final doneToday = items.where((i) => !i.isSubtask && i.isCompleted).toList();
    final plannedMins = items.where((i) => !i.isSubtask).fold<int>(0, (s, i) => s + i.estimatedMinutes);
    final completedMins = doneToday.fold<int>(0, (s, i) => s + (i.actualMinutes > 0 ? i.actualMinutes : i.estimatedMinutes));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _tabChip(0, 'Daily Startup', Icons.wb_sunny_rounded),
              const SizedBox(width: 8),
              _tabChip(1, 'Daily Shutdown', Icons.nightlight_round),
              const SizedBox(width: 8),
              _tabChip(2, 'Weekly Review', Icons.checklist_rounded),
              const SizedBox(width: 8),
              _tabChip(3, 'Blueprints', Icons.auto_stories_rounded),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (_section == 0) _buildStartup(openTasks, date, plannedMins),
        if (_section == 1) _buildShutdown(date, plannedMins, completedMins),
        if (_section == 2) _buildWeeklyReview(items, openTasks),
        if (_section == 3) _buildBlueprints(date),
      ],
    );
  }

  Widget _tabChip(int idx, String label, IconData icon) {
    final selected = _section == idx;
    return ChoiceChip(
      avatar: Icon(icon, size: 16, color: selected ? Colors.white : PlannerTheme.accent),
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: selected ? Colors.white : PlannerTheme.textDark,
        ),
      ),
      selected: selected,
      selectedColor: PlannerTheme.accent,
      backgroundColor: Colors.white.withValues(alpha: 0.85),
      showCheckmark: false,
      onSelected: (_) => setState(() => _section = idx),
    );
  }

  Widget _buildStartup(List<PlannerItem> openTasks, DateTime date, int plannedMins) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Daily Startup Ritual',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          const Text(
            'Pilih maksimal 3 Most Important Tasks (MITs) untuk hari ini.',
            style: TextStyle(fontSize: 12, color: PlannerTheme.textMuted),
          ),
          const SizedBox(height: 12),
          Text('Energi Pagi: $_energyRating/5', style: const TextStyle(fontWeight: FontWeight.w700)),
          Slider(
            min: 1,
            max: 5,
            divisions: 4,
            value: _energyRating.toDouble(),
            onChanged: (v) => setState(() => _energyRating = v.round()),
          ),
          const SizedBox(height: 8),
          if (openTasks.isEmpty)
            const Text('Tambahkan tugas dulu dari Quick Add.', style: TextStyle(color: PlannerTheme.textMuted))
          else
            ...openTasks.take(12).map((task) {
              final selected = _selectedMitIds.contains(task.id);
              return CheckboxListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                value: selected,
                title: Text(task.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text('${PlannerTheme.priorityLabel(task.priority)} · ${task.estimatedMinutes}m'),
                onChanged: (v) {
                  setState(() {
                    if (v == true) {
                      if (_selectedMitIds.length < 3) _selectedMitIds.add(task.id);
                    } else {
                      _selectedMitIds.remove(task.id);
                    }
                  });
                },
              );
            }),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: PlannerTheme.accent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              icon: const Icon(Icons.check_rounded),
              label: Text('Simpan Startup (${_selectedMitIds.length}/3 MIT)'),
              onPressed: () async {
                await ref.read(plannerRepositoryProvider).saveRitual(
                      ritualType: 'DAILY_STARTUP',
                      ritualDate: date,
                      mitItemIds: _selectedMitIds.toList(),
                      energyRating: _energyRating,
                      plannedMinutes: plannedMins,
                    );
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Daily Startup Ritual tersimpan!')),
                  );
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShutdown(DateTime date, int plannedMins, int completedMins) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Daily Shutdown Ritual',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _miniStat('Planned', PlannerTheme.formatMinutes(plannedMins), PlannerTheme.accent)),
              const SizedBox(width: 10),
              Expanded(child: _miniStat('Completed', PlannerTheme.formatMinutes(completedMins), const Color(0xFF10B981))),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _reflectionCtrl,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: 'Refleksi & catatan penutup',
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.next_plan_rounded, size: 18),
                  label: const Text('Rollover Sisa'),
                  onPressed: () async {
                    final moved = await ref.read(plannerRepositoryProvider).smartRollover();
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('$moved tugas di-rollover.')),
                      );
                    }
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: PlannerTheme.accent,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Selesai Shutdown'),
                  onPressed: () async {
                    await ref.read(plannerRepositoryProvider).saveRitual(
                          ritualType: 'DAILY_SHUTDOWN',
                          ritualDate: date,
                          reflectionMd: _reflectionCtrl.text.trim(),
                          plannedMinutes: plannedMins,
                          completedMinutes: completedMins,
                        );
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Daily Shutdown Ritual selesai!')),
                      );
                    }
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklyReview(List<PlannerItem> all, List<PlannerItem> openTasks) {
    final inboxCount = openTasks.where((i) => i.status == 'INBOX').length;
    final doneCount = all.where((i) => !i.isSubtask && i.isCompleted).length;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Weekly Review Wizard',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          ListTile(
            leading: const Icon(Icons.inbox_rounded, color: PlannerTheme.accent),
            title: Text('Triage Inbox ($inboxCount tersisa)'),
            subtitle: const Text('Bersihkan ide mentah ke jadwal atau archive.'),
          ),
          ListTile(
            leading: const Icon(Icons.verified_rounded, color: Color(0xFF10B981)),
            title: Text('Review Kemenangan ($doneCount tugas selesai)'),
            subtitle: const Text('Catat pembelajaran untuk sprint minggu depan.'),
          ),
          const ListTile(
            leading: Icon(Icons.flag_rounded, color: Color(0xFFF97316)),
            title: Text('Cek Keselarasan Goal / OKR'),
            subtitle: Text('Pastikan 3 MIT minggu depan menopang Quarterly Goal.'),
          ),
        ],
      ),
    );
  }

  Widget _buildBlueprints(DateTime startDate) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: PlannerBlueprint.builtIns.map((bp) {
        final color = PlannerTheme.parseHex(bp.colorHex);
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withValues(alpha: 0.25)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.auto_stories_rounded, color: color),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      bp.title,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                    ),
                  ),
                  Text(
                    '${bp.tasks.length} tasks',
                    style: const TextStyle(fontSize: 11, color: PlannerTheme.textMuted),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                bp.description,
                style: const TextStyle(fontSize: 12, color: PlannerTheme.textMuted),
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: color,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: const Icon(Icons.copy_all_rounded, size: 16),
                  label: const Text('Clone ke Jadwal'),
                  onPressed: () async {
                    final count = await ref
                        .read(plannerRepositoryProvider)
                        .cloneBlueprint(bp, startDate);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Blueprint "${bp.title}" dibuat ($count tasks).')),
                      );
                    }
                  },
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _miniStat(String label, String value, Color color) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 11, color: PlannerTheme.textMuted)),
            const SizedBox(height: 2),
            Text(
              value,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: color),
            ),
          ],
        ),
      );
}
