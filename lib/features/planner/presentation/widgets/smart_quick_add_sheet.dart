import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/services/local_nlp_parser.dart';
import '../providers/planner_providers.dart';
import 'planner_theme.dart';

class SmartQuickAddSheet extends ConsumerStatefulWidget {
  final DateTime? initialDate;

  const SmartQuickAddSheet({super.key, this.initialDate});

  static Future<void> show(BuildContext context, {DateTime? initialDate}) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SmartQuickAddSheet(initialDate: initialDate),
    );
  }

  @override
  ConsumerState<SmartQuickAddSheet> createState() => _SmartQuickAddSheetState();
}

class _SmartQuickAddSheetState extends ConsumerState<SmartQuickAddSheet> {
  final _controller = TextEditingController();
  bool _saving = false;
  LocalParsedInput _parsed = const LocalParsedInput(rawInput: '', title: '');

  static const _quickSnippets = [
    'besok 09:00',
    '45m',
    '90m',
    '@deep',
    '@shallow',
    '!p1',
    '#growth',
    'every mon,wed',
  ];

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onChanged);
  }

  @override
  void dispose() {
    _controller.removeListener(_onChanged);
    _controller.dispose();
    super.dispose();
  }

  void _onChanged() {
    final now = widget.initialDate ?? DateTime.now();
    setState(() {
      _parsed = LocalNlpParser.parse(_controller.text, now: now);
    });
  }

  void _appendSnippet(String snippet) {
    final current = _controller.text.trim();
    _controller.text = current.isEmpty ? snippet : '$current $snippet';
    _controller.selection = TextSelection.fromPosition(
      TextPosition(offset: _controller.text.length),
    );
    HapticFeedback.selectionClick();
  }

  Future<void> _submit() async {
    final raw = _controller.text.trim();
    if (raw.isEmpty || _saving) return;
    setState(() => _saving = true);
    try {
      await ref.read(plannerRepositoryProvider).createFromNlp(
            raw,
            now: widget.initialDate,
          );
      HapticFeedback.mediumImpact();
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      padding: EdgeInsets.fromLTRB(20, 14, 20, bottomInset + 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Row(
            children: [
              Icon(Icons.flash_on_rounded, color: PlannerTheme.accent, size: 20),
              SizedBox(width: 6),
              Text(
                'Smart Quick Add (NLP)',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: PlannerTheme.textDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Ketik alami, contoh: "Finalisasi API Axum besok 09:00 90m #growth @deep !p1 every mon,wed"',
            style: TextStyle(fontSize: 11.5, color: PlannerTheme.textMuted),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            autofocus: true,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              hintText: 'Tulis tugas atau blok waktu...',
              filled: true,
              fillColor: const Color(0xFFF1F5F9),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            ),
          ),
          if (_parsed.tokens.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _parsed.tokens.map((t) {
                final color = _tokenColor(t.type);
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    t.displayLabel,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _quickSnippets.map((s) {
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ActionChip(
                    label: Text(s, style: const TextStyle(fontSize: 11.5)),
                    onPressed: () => _appendSnippet(s),
                    backgroundColor: const Color(0xFFF8FAFC),
                    side: BorderSide(color: Colors.grey.shade200),
                    visualDensity: VisualDensity.compact,
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _saving ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: PlannerTheme.accent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              icon: const Icon(Icons.add_task_rounded, size: 18),
              label: Text(
                _parsed.title.isEmpty
                    ? 'Simpan ke Inbox'
                    : 'Simpan "${_parsed.title}"',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _tokenColor(NlpTokenType type) {
    switch (type) {
      case NlpTokenType.date:
        return const Color(0xFF0EA5E9);
      case NlpTokenType.time:
        return const Color(0xFF2563EB);
      case NlpTokenType.duration:
        return const Color(0xFF14B8A6);
      case NlpTokenType.project:
        return const Color(0xFF8B5CF6);
      case NlpTokenType.energy:
        return const Color(0xFF6B4EFF);
      case NlpTokenType.priority:
        return const Color(0xFFEF4444);
      case NlpTokenType.recurrence:
        return const Color(0xFFF97316);
    }
  }
}
