import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../domain/entities/planner_entities.dart';
import '../providers/planner_providers.dart';
import '../widgets/capacity_meter_bar.dart';
import '../widgets/item_detail_sheet.dart';
import '../widgets/planner_theme.dart';
import '../widgets/smart_quick_add_sheet.dart';
import '../widgets/time_block_canvas/time_block_canvas.dart';

class DailyFocusPage extends ConsumerStatefulWidget {
  const DailyFocusPage({super.key});

  @override
  ConsumerState<DailyFocusPage> createState() => _DailyFocusPageState();
}

class _DailyFocusPageState extends ConsumerState<DailyFocusPage> {
  bool _isPlanning = false;

  Future<void> _runAutoPlan() async {
    setState(() => _isPlanning = true);
    try {
      final date = ref.read(selectedPlannerDateProvider);
      final proposal = await ref.read(plannerRepositoryProvider).previewAutoPlan(date);
      if (!mounted) return;
      if (proposal.placements.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tidak ada tugas backlog yang bisa dijadwalkan.')),
        );
        return;
      }

      final apply = await showModalBottomSheet<bool>(
        context: context,
        backgroundColor: Colors.transparent,
        builder: (ctx) => Container(
          padding: const EdgeInsets.all(20),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.auto_awesome_rounded, color: PlannerTheme.accent),
                  const SizedBox(width: 8),
                  Text(
                    'Preview Auto-Plan (${proposal.fromServer ? 'Server' : 'Local Engine'})',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${proposal.placements.length} blok fokus · Kapasitas ${(proposal.capacity.utilizationRatio * 100).round()}% (${proposal.capacity.status})',
                style: const TextStyle(fontSize: 12, color: PlannerTheme.textMuted),
              ),
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 260),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: proposal.placements.length,
                  itemBuilder: (_, idx) {
                    final p = proposal.placements[idx];
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        PlannerTheme.energyIcon(p.energyLevel),
                        color: PlannerTheme.energyColor(p.energyLevel),
                        size: 18,
                      ),
                      title: Text(
                        p.chunkCount > 1
                            ? '${p.title} (${p.chunkIndex + 1}/${p.chunkCount})'
                            : p.title,
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                      subtitle: Text(
                        '${PlannerTheme.formatTime(p.scheduledStart)}–${PlannerTheme.formatTime(p.scheduledEnd)} · Skor ${p.priorityScore.toStringAsFixed(1)}',
                        style: const TextStyle(fontSize: 11),
                      ),
                      trailing: p.matchedEnergyWindow
                          ? const Icon(Icons.verified_rounded, size: 16, color: Color(0xFF10B981))
                          : null,
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: PlannerTheme.accent,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Terapkan Jadwal'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );

      if (apply == true) {
        final count = await ref.read(plannerRepositoryProvider).applyPlacements(proposal.placements);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('$count tugas berhasil dijadwalkan.')),
          );
        }
      }
    } finally {
      if (mounted) setState(() => _isPlanning = false);
    }
  }

  Future<void> _runRollover() async {
    final moved = await ref.read(plannerRepositoryProvider).smartRollover();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          moved > 0
              ? '$moved tugas overdue dijadwalkan ulang secara cerdas.'
              : 'Tidak ada tugas overdue yang perlu di-rollover.',
        ),
      ),
    );
  }

  void _showEnergyProfileDialog(EnergyProfile profile) {
    int startHour = profile.workStartMinute ~/ 60;
    int endHour = profile.workEndMinute ~/ 60;
    int buffer = profile.bufferMinutes;
    bool autoSplit = profile.allowAutoSplit;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Energy Profile & Buffers'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Mulai Kerja: ${startHour.toString().padLeft(2, '0')}:00'),
                  Slider(
                    min: 5,
                    max: 11,
                    divisions: 6,
                    value: startHour.toDouble(),
                    onChanged: (v) => setModalState(() => startHour = v.round()),
                  ),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Selesai Kerja: ${endHour.toString().padLeft(2, '0')}:00'),
                  Slider(
                    min: 15,
                    max: 22,
                    divisions: 7,
                    value: endHour.toDouble(),
                    onChanged: (v) => setModalState(() => endHour = v.round()),
                  ),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Buffer Rapat: ${buffer}m'),
                  Slider(
                    min: 0,
                    max: 30,
                    divisions: 6,
                    value: buffer.toDouble(),
                    onChanged: (v) => setModalState(() => buffer = v.round()),
                  ),
                ],
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Auto-split tugas >90m', style: TextStyle(fontSize: 13)),
                value: autoSplit,
                onChanged: (v) => setModalState(() => autoSplit = v),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
            ElevatedButton(
              onPressed: () async {
                final updated = profile.copyWith(
                  workStartMinute: startHour * 60,
                  workEndMinute: endHour * 60,
                  bufferMinutes: buffer,
                  allowAutoSplit: autoSplit,
                );
                await ref.read(plannerRepositoryProvider).saveEnergyProfile(updated);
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
  Widget build(BuildContext context) {
    final selectedDate = ref.watch(selectedPlannerDateProvider);
    final items = ref.watch(plannerItemsProvider).valueOrNull ?? const [];
    final occurrences = ref.watch(dailyOccurrencesProvider);
    final capacity = ref.watch(dailyCapacityProvider);
    final repo = ref.watch(plannerRepositoryProvider);
    final profile = ref.watch(plannerEnergyProfileProvider).valueOrNull ??
        EnergyProfile.defaultFor(repo.userId);

    final inboxItems = items
        .where((i) =>
            !i.isSubtask &&
            !i.isCompleted &&
            i.status != 'CANCELED' &&
            i.scheduledStart == null)
        .toList();

    final isWide = MediaQuery.of(context).size.width >= 760;

    final header = Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left_rounded),
                onPressed: () => ref.read(selectedPlannerDateProvider.notifier).state =
                    selectedDate.subtract(const Duration(days: 1)),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      DateFormat('EEEE, d MMM yyyy').format(selectedDate),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: PlannerTheme.textDark,
                      ),
                    ),
                    Text(
                      '${occurrences.length} time-blocks · ${inboxItems.length} backlog',
                      style: const TextStyle(fontSize: 11, color: PlannerTheme.textMuted),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.tune_rounded, size: 20),
                tooltip: 'Energy Profile',
                onPressed: () => _showEnergyProfileDialog(profile),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right_rounded),
                onPressed: () => ref.read(selectedPlannerDateProvider.notifier).state =
                    selectedDate.add(const Duration(days: 1)),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: CapacityMeterBar(
            metrics: capacity,
            isPlanning: _isPlanning,
            onAutoPlan: _runAutoPlan,
            onRollover: _runRollover,
          ),
        ),
        const SizedBox(height: 10),
      ],
    );

    final inboxPanel = _InboxBacklogPanel(
      items: inboxItems,
      isWide: isWide,
      onAddTap: () => SmartQuickAddSheet.show(context, initialDate: selectedDate),
      onItemTap: (item) => ItemDetailSheet.show(context, item),
      onToggleDone: (item) => ref.read(plannerRepositoryProvider).toggleItemDone(item),
    );

    final timeline = SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 100),
      child: TimeBlockCanvas(
        date: selectedDate,
        occurrences: occurrences,
        energyProfile: profile,
        onScheduleChanged: (item, start, end) {
          ref.read(plannerRepositoryProvider).scheduleTimeBlock(
                item,
                start: start,
                end: end,
              );
        },
        onOccurrenceTap: (occ) => ItemDetailSheet.show(
          context,
          occ.item,
          occurrenceStart: occ.start,
        ),
        onToggleDone: (item) => ref.read(plannerRepositoryProvider).toggleItemDone(item),
      ),
    );

    return Column(
      children: [
        header,
        if (isWide)
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 280, child: inboxPanel),
                const VerticalDivider(width: 1),
                Expanded(child: timeline),
              ],
            ),
          )
        else ...[
          inboxPanel,
          const SizedBox(height: 6),
          Expanded(child: timeline),
        ],
      ],
    );
  }
}

class _InboxBacklogPanel extends StatelessWidget {
  final List<PlannerItem> items;
  final bool isWide;
  final VoidCallback onAddTap;
  final void Function(PlannerItem item) onItemTap;
  final void Function(PlannerItem item) onToggleDone;

  const _InboxBacklogPanel({
    required this.items,
    required this.isWide,
    required this.onAddTap,
    required this.onItemTap,
    required this.onToggleDone,
  });

  @override
  Widget build(BuildContext context) {
    if (isWide) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text(
                  'Inbox / Backlog',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                ),
                const Spacer(),
                IconButton(icon: const Icon(Icons.add_rounded, size: 18), onPressed: onAddTap),
              ],
            ),
            const Text(
              'Tekan lama & tarik ke timeline →',
              style: TextStyle(fontSize: 11, color: PlannerTheme.textMuted),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: items.isEmpty
                  ? const Center(
                      child: Text(
                        'Inbox kosong 🎉',
                        style: TextStyle(color: PlannerTheme.textMuted, fontSize: 12),
                      ),
                    )
                  : ListView.separated(
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, idx) => _DraggableInboxCard(
                        item: items[idx],
                        onTap: () => onItemTap(items[idx]),
                        onToggleDone: () => onToggleDone(items[idx]),
                      ),
                    ),
            ),
          ],
        ),
      );
    }

    return SizedBox(
      height: items.isEmpty ? 46 : 86,
      child: items.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: InkWell(
                onTap: onAddTap,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.inbox_rounded, size: 16, color: PlannerTheme.textMuted),
                      SizedBox(width: 8),
                      Text(
                        'Backlog kosong — tap untuk Quick Add (NLP)',
                        style: TextStyle(fontSize: 12, color: PlannerTheme.textMuted),
                      ),
                    ],
                  ),
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, idx) => SizedBox(
                width: 210,
                child: _DraggableInboxCard(
                  item: items[idx],
                  onTap: () => onItemTap(items[idx]),
                  onToggleDone: () => onToggleDone(items[idx]),
                ),
              ),
            ),
    );
  }
}

class _DraggableInboxCard extends StatelessWidget {
  final PlannerItem item;
  final VoidCallback onTap;
  final VoidCallback onToggleDone;

  const _DraggableInboxCard({
    required this.item,
    required this.onTap,
    required this.onToggleDone,
  });

  @override
  Widget build(BuildContext context) {
    final eColor = PlannerTheme.energyColor(item.energyLevel);
    final card = Material(
      color: Colors.white.withValues(alpha: 0.92),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: eColor.withValues(alpha: 0.25)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: onToggleDone,
                    child: Icon(
                      item.isCompleted ? Icons.check_circle : Icons.radio_button_unchecked,
                      size: 16,
                      color: eColor,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: PlannerTheme.priorityColor(item.priority).withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      PlannerTheme.priorityLabel(item.priority),
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        color: PlannerTheme.priorityColor(item.priority),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${item.estimatedMinutes}m · ${item.energyLevel}',
                    style: const TextStyle(fontSize: 10.5, color: PlannerTheme.textMuted),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    return LongPressDraggable<PlannerItem>(
      data: item,
      feedback: Material(
        elevation: 8,
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(width: 200, child: Opacity(opacity: 0.92, child: card)),
      ),
      childWhenDragging: Opacity(opacity: 0.35, child: card),
      child: card,
    );
  }
}
