import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../data/repositories/offline_first_planner_repository.dart';
import '../../domain/entities/planner_entities.dart';
import '../providers/planner_providers.dart';
import 'planner_theme.dart';

class ItemDetailSheet extends ConsumerStatefulWidget {
  final PlannerItem item;
  final DateTime? occurrenceStart;

  const ItemDetailSheet({
    super.key,
    required this.item,
    this.occurrenceStart,
  });

  static Future<void> show(
    BuildContext context,
    PlannerItem item, {
    DateTime? occurrenceStart,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ItemDetailSheet(
        item: item,
        occurrenceStart: occurrenceStart,
      ),
    );
  }

  @override
  ConsumerState<ItemDetailSheet> createState() => _ItemDetailSheetState();
}

class _ItemDetailSheetState extends ConsumerState<ItemDetailSheet> {
  late TextEditingController _titleCtrl;
  late TextEditingController _notesCtrl;
  final _subtaskCtrl = TextEditingController();

  late String _status;
  late String _itemType;
  late int _priority;
  late int _impactScore;
  late String _energyLevel;
  late bool _isHardBlock;
  late bool _isFloatingTime;
  late int _estimatedMinutes;
  String? _projectId;
  String? _goalId;
  String? _rrule;
  DateTime? _scheduledStart;
  DateTime? _dueAt;

  static const _rrulePresets = <String, String?>{
    'None': null,
    'Daily': 'FREQ=DAILY',
    'Weekdays': 'FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR',
    'Weekly': 'FREQ=WEEKLY',
    'Monthly': 'FREQ=MONTHLY',
    'Last Friday': 'FREQ=MONTHLY;BYDAY=-1FR',
  };

  @override
  void initState() {
    super.initState();
    final i = widget.item;
    _titleCtrl = TextEditingController(text: i.title);
    _notesCtrl = TextEditingController(text: i.notesMd ?? '');
    _status = i.status;
    _itemType = i.itemType;
    _priority = i.priority;
    _impactScore = i.impactScore;
    _energyLevel = i.energyLevel;
    _isHardBlock = i.isHardBlock;
    _isFloatingTime = i.isFloatingTime;
    _estimatedMinutes = i.estimatedMinutes;
    _projectId = i.projectId;
    _goalId = i.goalId;
    _rrule = i.rrule;
    _scheduledStart = i.scheduledStart?.toLocal();
    _dueAt = i.dueAt?.toLocal();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _notesCtrl.dispose();
    _subtaskCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    RecurrenceEditScope scope = RecurrenceEditScope.all;
    if (widget.item.isRecurring && widget.occurrenceStart != null) {
      final chosen = await showDialog<RecurrenceEditScope>(
        context: context,
        builder: (ctx) => SimpleDialog(
          title: const Text('Ubah jadwal berulang'),
          children: RecurrenceEditScope.values.map((s) {
            return SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, s),
              child: Text(s.label),
            );
          }).toList(),
        ),
      );
      if (chosen == null) return;
      scope = chosen;
    }

    final updated = widget.item.copyWith(
      title: _titleCtrl.text.trim().isEmpty ? widget.item.title : _titleCtrl.text.trim(),
      notesMd: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      clearNotesMd: _notesCtrl.text.trim().isEmpty,
      status: _status,
      itemType: _itemType,
      priority: _priority,
      impactScore: _impactScore,
      energyLevel: _energyLevel,
      isHardBlock: _isHardBlock,
      isFloatingTime: _isFloatingTime,
      estimatedMinutes: _estimatedMinutes,
      projectId: _projectId,
      clearProjectId: _projectId == null,
      goalId: _goalId,
      clearGoalId: _goalId == null,
      rrule: _rrule,
      clearRrule: _rrule == null,
      scheduledStart: _scheduledStart,
      clearScheduledStart: _scheduledStart == null,
      scheduledEnd: _scheduledStart?.add(Duration(minutes: _estimatedMinutes)),
      clearScheduledEnd: _scheduledStart == null,
      dueAt: _dueAt,
      clearDueAt: _dueAt == null,
    );

    await ref.read(plannerRepositoryProvider).updateItem(
          updated,
          changedFields: const [
            'title',
            'notes_md',
            'status',
            'item_type',
            'priority',
            'impact_score',
            'energy_level',
            'is_hard_block',
            'is_floating_time',
            'estimated_minutes',
            'project_id',
            'goal_id',
            'rrule',
            'scheduled_start',
            'scheduled_end',
            'due_at',
          ],
          recurrenceScope: scope,
          occurrenceStart: widget.occurrenceStart,
        );
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _addSubtask() async {
    final text = _subtaskCtrl.text.trim();
    if (text.isEmpty) return;
    _subtaskCtrl.clear();
    await ref.read(plannerRepositoryProvider).createItem(
          title: text,
          parentItemId: widget.item.id,
          status: 'TODO',
          estimatedMinutes: 15,
          energyLevel: _energyLevel,
        );
  }

  Future<void> _addDependency(bool isBlocker, List<PlannerItem> allItems) async {
    final candidates = allItems
        .where((i) => i.id != widget.item.id && !i.isSubtask)
        .toList();
    if (candidates.isEmpty) return;
    final picked = await showDialog<PlannerItem>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(isBlocker ? 'Blocked By (Predecessor)' : 'Blocks (Successor)'),
        children: candidates.take(20).map((c) {
          return SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, c),
            child: Text(c.title, maxLines: 1, overflow: TextOverflow.ellipsis),
          );
        }).toList(),
      ),
    );
    if (picked == null) return;
    try {
      await ref.read(plannerRepositoryProvider).addDependency(
            predecessorId: isBlocker ? picked.id : widget.item.id,
            successorId: isBlocker ? widget.item.id : picked.id,
          );
    } on CycleDependencyException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final allItems = ref.watch(plannerItemsProvider).valueOrNull ?? const [];
    final goals = ref.watch(plannerGoalsProvider).valueOrNull ?? const [];
    final projects = ref.watch(plannerProjectsProvider).valueOrNull ?? const [];
    final deps = ref.watch(plannerDependenciesProvider).valueOrNull ?? const [];

    final subtasks = allItems.where((i) => i.parentItemId == widget.item.id).toList();
    final doneSub = subtasks.where((s) => s.isCompleted).length;
    final blockedBy = deps.where((d) => d.successorId == widget.item.id).toList();
    final blocks = deps.where((d) => d.predecessorId == widget.item.id).toList();
    final itemById = {for (final i in allItems) i.id: i};

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Text(
                'Detail Planner Item',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Mulai Focus Timer',
                icon: const Icon(Icons.timer_rounded, color: Color(0xFFFF5722)),
                onPressed: () {
                  Navigator.of(context).pop();
                  context.push('/focus', extra: {
                    'plannerItemId': widget.item.id,
                    'taskName': _titleCtrl.text.trim(),
                  });
                },
              ),
              IconButton(
                tooltip: 'Hapus',
                icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
                onPressed: () async {
                  await ref.read(plannerRepositoryProvider).deleteItem(widget.item.id);
                  if (!context.mounted) return;
                  Navigator.of(context).pop();
                },
              ),
            ],
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _titleCtrl,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    decoration: InputDecoration(
                      labelText: 'Judul',
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _notesCtrl,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: 'Catatan (Markdown)',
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
                        child: DropdownButtonFormField<String>(
                          initialValue: _status,
                          decoration: _ddDeco('Status'),
                          items: const ['INBOX', 'TODO', 'IN_PROGRESS', 'DONE', 'CANCELED']
                              .map((s) => DropdownMenuItem(
                                    value: s,
                                    child: Text(PlannerTheme.statusLabel(s)),
                                  ))
                              .toList(),
                          onChanged: (v) => setState(() => _status = v ?? _status),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _itemType,
                          decoration: _ddDeco('Tipe'),
                          items: const ['TASK', 'TIME_BLOCK', 'EVENT', 'MILESTONE', 'HABIT_SLOT']
                              .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                              .toList(),
                          onChanged: (v) => setState(() => _itemType = v ?? _itemType),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          initialValue: _priority,
                          decoration: _ddDeco('Prioritas'),
                          items: const [1, 2, 3, 4]
                              .map((p) => DropdownMenuItem(value: p, child: Text('P$p')))
                              .toList(),
                          onChanged: (v) => setState(() => _priority = v ?? _priority),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _energyLevel,
                          decoration: _ddDeco('Energi'),
                          items: const ['DEEP', 'MEDIUM', 'SHALLOW', 'ADMIN']
                              .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                              .toList(),
                          onChanged: (v) => setState(() => _energyLevel = v ?? _energyLevel),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Impact Score: $_impactScore/10',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Slider(
                          min: 1,
                          max: 10,
                          divisions: 9,
                          value: _impactScore.toDouble(),
                          onChanged: (v) => setState(() => _impactScore = v.round()),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          initialValue: [15, 30, 45, 60, 90, 120, 180].contains(_estimatedMinutes)
                              ? _estimatedMinutes
                              : 30,
                          decoration: _ddDeco('Estimasi'),
                          items: const [15, 30, 45, 60, 90, 120, 180]
                              .map((m) => DropdownMenuItem(
                                    value: m,
                                    child: Text(PlannerTheme.formatMinutes(m)),
                                  ))
                              .toList(),
                          onChanged: (v) =>
                              setState(() => _estimatedMinutes = v ?? _estimatedMinutes),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String?>(
                          initialValue: _rrulePresets.containsValue(_rrule) ? _rrule : null,
                          decoration: _ddDeco('Recurrence'),
                          items: _rrulePresets.entries
                              .map((e) => DropdownMenuItem<String?>(
                                    value: e.value,
                                    child: Text(e.key),
                                  ))
                              .toList(),
                          onChanged: (v) => setState(() => _rrule = v),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton.icon(
                        icon: const Icon(Icons.schedule_rounded, size: 16),
                        label: Text(
                          _scheduledStart == null
                              ? 'Set Jadwal'
                              : '${_scheduledStart!.day}/${_scheduledStart!.month} ${PlannerTheme.formatTime(_scheduledStart!)}',
                        ),
                        onPressed: () async {
                          final base = _scheduledStart ?? DateTime.now();
                          final date = await showDatePicker(
                            context: context,
                            initialDate: base,
                            firstDate: DateTime(2024),
                            lastDate: DateTime(2032),
                          );
                          if (date == null || !context.mounted) return;
                          final time = await showTimePicker(
                            context: context,
                            initialTime: TimeOfDay.fromDateTime(base),
                          );
                          if (time == null) return;
                          setState(() {
                            _scheduledStart = DateTime(
                              date.year,
                              date.month,
                              date.day,
                              time.hour,
                              time.minute,
                            );
                          });
                        },
                      ),
                      FilterChip(
                        label: const Text('Hard Block'),
                        selected: _isHardBlock,
                        onSelected: (v) => setState(() => _isHardBlock = v),
                      ),
                      FilterChip(
                        label: const Text('Floating Time'),
                        selected: _isFloatingTime,
                        onSelected: (v) => setState(() => _isFloatingTime = v),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String?>(
                          initialValue: projects.any((p) => p.id == _projectId) ? _projectId : null,
                          decoration: _ddDeco('Project'),
                          items: [
                            const DropdownMenuItem<String?>(value: null, child: Text('None')),
                            ...projects.map((p) => DropdownMenuItem<String?>(
                                  value: p.id,
                                  child: Text(p.name, overflow: TextOverflow.ellipsis),
                                )),
                          ],
                          onChanged: (v) => setState(() => _projectId = v),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String?>(
                          initialValue: goals.any((g) => g.id == _goalId) ? _goalId : null,
                          decoration: _ddDeco('Goal'),
                          items: [
                            const DropdownMenuItem<String?>(value: null, child: Text('None')),
                            ...goals.map((g) => DropdownMenuItem<String?>(
                                  value: g.id,
                                  child: Text(g.title, overflow: TextOverflow.ellipsis),
                                )),
                          ],
                          onChanged: (v) => setState(() => _goalId = v),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  // Subtasks
                  Row(
                    children: [
                      const Text('Subtasks', style: TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(width: 8),
                      if (subtasks.isNotEmpty)
                        Text(
                          '$doneSub/${subtasks.length}',
                          style: const TextStyle(fontSize: 12, color: PlannerTheme.textMuted),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ...subtasks.map((s) => CheckboxListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        value: s.isCompleted,
                        title: Text(
                          s.title,
                          style: TextStyle(
                            fontSize: 13,
                            decoration: s.isCompleted ? TextDecoration.lineThrough : null,
                          ),
                        ),
                        onChanged: (_) => ref.read(plannerRepositoryProvider).toggleItemDone(s),
                      )),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _subtaskCtrl,
                          decoration: const InputDecoration(
                            hintText: 'Tambah subtask...',
                            isDense: true,
                          ),
                          onSubmitted: (_) => _addSubtask(),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_circle_rounded, color: PlannerTheme.accent),
                        onPressed: _addSubtask,
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  // Dependencies (DAG)
                  Row(
                    children: [
                      const Text('Dependencies (DAG)', style: TextStyle(fontWeight: FontWeight.w800)),
                      const Spacer(),
                      TextButton(
                        onPressed: () => _addDependency(true, allItems),
                        child: const Text('+ Blocked By'),
                      ),
                      TextButton(
                        onPressed: () => _addDependency(false, allItems),
                        child: const Text('+ Blocks'),
                      ),
                    ],
                  ),
                  if (blockedBy.isEmpty && blocks.isEmpty)
                    const Text(
                      'Belum ada ketergantungan antar tugas.',
                      style: TextStyle(fontSize: 12, color: PlannerTheme.textMuted),
                    ),
                  ...blockedBy.map((d) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.block_rounded, size: 16, color: Colors.orange),
                        title: Text('Blocked by: ${itemById[d.predecessorId]?.title ?? d.predecessorId}'),
                        trailing: IconButton(
                          icon: const Icon(Icons.close, size: 16),
                          onPressed: () => ref.read(plannerRepositoryProvider).removeDependency(d.id),
                        ),
                      )),
                  ...blocks.map((d) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.arrow_forward_rounded, size: 16, color: PlannerTheme.accent),
                        title: Text('Blocks: ${itemById[d.successorId]?.title ?? d.successorId}'),
                        trailing: IconButton(
                          icon: const Icon(Icons.close, size: 16),
                          onPressed: () => ref.read(plannerRepositoryProvider).removeDependency(d.id),
                        ),
                      )),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: PlannerTheme.accent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: const Text('Simpan Perubahan', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _ddDeco(String label) => InputDecoration(
        labelText: label,
        isDense: true,
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      );
}
