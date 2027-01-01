import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../providers/notes_provider.dart';

class NoteDetailPage extends ConsumerStatefulWidget {
  final Note note;
  
  const NoteDetailPage({super.key, required this.note});

  @override
  ConsumerState<NoteDetailPage> createState() => _NoteDetailPageState();
}

class _NoteDetailPageState extends ConsumerState<NoteDetailPage> {
  late TextEditingController _titleController;
  late TextEditingController _contentController;
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.note.title);
    _contentController = TextEditingController(text: widget.note.content);
  }

  void _saveNote() {
    ref.read(notesProvider.notifier).updateNote(
      widget.note.id,
      title: _titleController.text,
      content: _contentController.text,
      date: widget.note.date,
      tag: widget.note.tag,
      color: widget.note.color,
      deadline: widget.note.deadline,
    );
    setState(() {
      _isEditing = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Note updated!')));
  }

  void _deleteNote() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Note'),
        content: const Text('Are you sure you want to delete this note?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              ref.read(notesProvider.notifier).deleteNote(widget.note.id);
              Navigator.pop(ctx); // Close dialog
              Navigator.pop(context); // Go back to notes list
            }, 
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: widget.note.color,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          if (_isEditing)
            IconButton(icon: const Icon(Icons.check, color: Colors.white), onPressed: _saveNote)
          else
            IconButton(icon: const Icon(Icons.edit, color: Colors.white), onPressed: () => setState(() => _isEditing = true)),
          IconButton(icon: const Icon(Icons.delete, color: Colors.white), onPressed: _deleteNote),
        ],
      ),
      body: Stack(
        children: [
          Container(
            height: 120,
            decoration: BoxDecoration(
              color: widget.note.color,
              borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(32), bottomRight: Radius.circular(32)),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20, offset: const Offset(0, 10))],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: widget.note.color.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              widget.note.tag,
                              style: TextStyle(color: widget.note.color, fontWeight: FontWeight.bold, fontSize: 12),
                            ),
                          ),
                          Text(
                            widget.note.date,
                            style: TextStyle(color: Colors.grey.shade500, fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (_isEditing)
                        TextField(
                          controller: _titleController,
                          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black87),
                          decoration: const InputDecoration(border: InputBorder.none, hintText: 'Title'),
                        )
                      else
                        Text(
                          _titleController.text,
                          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black87),
                        ),
                      const Divider(height: 32),
                      Expanded(
                        child: _isEditing
                            ? TextField(
                                controller: _contentController,
                                maxLines: null,
                                style: const TextStyle(fontSize: 16, color: Colors.black87, height: 1.6),
                                decoration: const InputDecoration(border: InputBorder.none, hintText: 'Start typing...'),
                              )
                            : SingleChildScrollView(
                                child: Text(
                                  _contentController.text,
                                  style: const TextStyle(fontSize: 16, color: Colors.black87, height: 1.6),
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
