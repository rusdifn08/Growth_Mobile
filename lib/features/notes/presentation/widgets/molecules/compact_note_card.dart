import 'package:flutter/material.dart';
import '../atoms/note_tag.dart';
import '../../../../../../design_system/atoms/glass_card.dart';

class CompactNoteCard extends StatelessWidget {
  final String title;
  final String content;
  final String date;
  final String tagLabel;
  final Color tagColor;
  final String? deadline;
  final VoidCallback onTap;

  const CompactNoteCard({
    super.key,
    required this.title,
    required this.content,
    required this.date,
    required this.tagLabel,
    required this.tagColor,
    this.deadline,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: GlassCard(
        padding: const EdgeInsets.all(12), // Sangat compact
        borderRadius: 16, // Radius lebih kecil
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black87),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                NoteTag(label: tagLabel, color: tagColor),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              content,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade700, height: 1.4),
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  date,
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey.shade500),
                ),
                if (deadline != null && deadline!.isNotEmpty)
                  Row(
                    children: [
                      Icon(Icons.alarm_rounded, size: 12, color: Colors.red.shade400),
                      const SizedBox(width: 4),
                      Text(deadline!, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.red.shade400)),
                    ],
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
