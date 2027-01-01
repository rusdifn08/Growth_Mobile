import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../molecules/compact_note_card.dart';

class NotesGrid extends StatelessWidget {
  final List<Map<String, dynamic>> notes;
  final bool isGrid;
  final Function(String)? onNoteTap;

  const NotesGrid({super.key, required this.notes, this.isGrid = true, this.onNoteTap});

  @override
  Widget build(BuildContext context) {
    if (!isGrid) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: notes.asMap().entries.map((entry) {
            final index = entry.key;
            final note = entry.value;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: CompactNoteCard(
                title: note['title'],
                content: note['content'],
                date: note['date'],
                tagLabel: note['tag'],
                tagColor: Color(note['color']),
                deadline: note['deadline'],
                onTap: () { if (onNoteTap != null) onNoteTap!(note['id']); },
              ).animate().fadeIn(delay: (200 + (index * 50)).ms).slideX(begin: 0.1, end: 0),
            );
          }).toList(),
        ),
      );
    }

    // Membagi list menjadi dua kolom untuk membuat Masonry effect
    final leftColumn = <Map<String, dynamic>>[];
    final rightColumn = <Map<String, dynamic>>[];

    for (int i = 0; i < notes.length; i++) {
      if (i % 2 == 0) {
        leftColumn.add(notes[i]);
      } else {
        rightColumn.add(notes[i]);
      }
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              children: leftColumn.asMap().entries.map((entry) {
                final index = entry.key;
                final note = entry.value;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: CompactNoteCard(
                    title: note['title'],
                    content: note['content'],
                    date: note['date'],
                    tagLabel: note['tag'],
                    tagColor: Color(note['color']),
                    deadline: note['deadline'],
                    onTap: () { if (onNoteTap != null) onNoteTap!(note['id']); },
                  ).animate().fadeIn(delay: (200 + (index * 100)).ms).slideY(begin: 0.1, end: 0),
                );
              }).toList(),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              children: rightColumn.asMap().entries.map((entry) {
                final index = entry.key;
                final note = entry.value;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: CompactNoteCard(
                    title: note['title'],
                    content: note['content'],
                    date: note['date'],
                    tagLabel: note['tag'],
                    tagColor: Color(note['color']),
                    deadline: note['deadline'],
                    onTap: () { if (onNoteTap != null) onNoteTap!(note['id']); },
                  ).animate().fadeIn(delay: (300 + (index * 100)).ms).slideY(begin: 0.1, end: 0),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}
