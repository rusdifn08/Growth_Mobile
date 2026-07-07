import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../widgets/organisms/notes_grid.dart';
import 'note_detail_page.dart';
import '../providers/notes_provider.dart';
import 'dart:math';
import 'package:intl/intl.dart';
import '../../../../core/utils/date_picker_util.dart';
import '../../../../core/utils/icon_mapper.dart';
import '../../../../core/widgets/icon_picker_dialog.dart';
import '../../../../core/providers/category_provider.dart';

class NotesPage extends ConsumerStatefulWidget {
  const NotesPage({super.key});

  @override
  ConsumerState<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends ConsumerState<NotesPage> {
  bool _isGrid = true;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  void _showAddNoteSheet() {
    final titleController = TextEditingController();
    final contentController = TextEditingController();
    final deadlineController = TextEditingController();
    String selectedTag = 'New';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                  boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 20, offset: Offset(0, -5))],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(child: Container(width: 40, height: 5, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(10)))),
                    const SizedBox(height: 24),
                    const Text('New Note', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
                    const SizedBox(height: 24),
                    
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade200)),
                      child: TextField(
                        controller: titleController,
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                        decoration: const InputDecoration(border: InputBorder.none, hintText: 'Title'),
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade200)),
                      child: TextField(
                        controller: contentController,
                        maxLines: 4,
                        style: const TextStyle(fontSize: 14),
                        decoration: const InputDecoration(border: InputBorder.none, hintText: 'Write something...'),
                      ),
                    ),
                    const SizedBox(height: 16),

                    Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () async {
                              final dateTime = await showCustomDateTimePicker(context);
                              if (dateTime != null) {
                                final utc = dateTime.toUtc();
                                final wib = utc.add(const Duration(hours: 7));
                                setSheetState(() {
                                  deadlineController.text = DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(wib) + ' WIB';
                                });
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                              decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade200)),
                              child: Row(
                                children: [
                                  const Icon(Icons.alarm_rounded, color: Colors.grey),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      deadlineController.text.isEmpty ? 'Deadline / Reminder (Optional)' : deadlineController.text,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600, 
                                        fontSize: 14,
                                        color: deadlineController.text.isEmpty ? Colors.grey.shade500 : Colors.black87,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        GestureDetector(
                          onTap: () {
                            final wib = DateTime.now().toUtc().add(const Duration(hours: 7));
                            setSheetState(() {
                              deadlineController.text = DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(wib) + ' WIB';
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: const Color(0xFF9C27B0).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Icon(Icons.flash_on_rounded, color: Color(0xFF9C27B0)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    const Text('Tags', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E293B), fontSize: 16)),
                    const SizedBox(height: 12),
                    Consumer(
                      builder: (context, ref, _) {
                        final allCategories = ref.watch(categoryProvider).where((c) => c.feature == 'notes').toList();
                        return GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 4,
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                            childAspectRatio: 1.0,
                          ),
                          itemCount: allCategories.length + 1,
                          itemBuilder: (context, index) {
                            if (index == allCategories.length) {
                              return GestureDetector(
                                onTap: () => _showAddCategorySheet('notes'),
                                child: Container(
                                  decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade300, style: BorderStyle.solid)),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.add, color: Colors.grey.shade600),
                                      const SizedBox(height: 4),
                                      Text('New', style: TextStyle(color: Colors.grey.shade600, fontSize: 10, fontWeight: FontWeight.bold)),
                                    ],
                                  ),
                                ),
                              );
                            }
                            final filter = allCategories[index];
                            final isSelected = selectedTag == filter.name;
                            return GestureDetector(
                              onTap: () => setSheetState(() => selectedTag = filter.name),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: isSelected ? filter.color : Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: isSelected ? filter.color : Colors.grey.shade200),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(IconMapper.getIcon(filter.icon), size: 20, color: isSelected ? Colors.white : filter.color),
                                    const SizedBox(height: 4),
                                    Text(
                                      filter.name,
                                      style: TextStyle(color: isSelected ? Colors.white : Colors.grey.shade700, fontWeight: isSelected ? FontWeight.bold : FontWeight.w500, fontSize: 10),
                                      textAlign: TextAlign.center,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        );
                      }
                    ),
                    
                    const SizedBox(height: 32),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF9C27B0),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          elevation: 0,
                        ),
                        onPressed: () {
                          if (titleController.text.isNotEmpty) {
                            final categoryData = ref.read(categoryProvider).firstWhere((c) => c.name == selectedTag, orElse: () => CategoryModel(id: '', feature: 'notes', name: selectedTag, icon: 'star', color: const Color(0xFF9C27B0)));

                            ref.read(notesProvider.notifier).addNote(Note(
                              id: Random().nextInt(1000).toString(),
                              title: titleController.text,
                              content: contentController.text,
                              date: 'Just now',
                              tag: selectedTag,
                              color: categoryData.color,
                              deadline: deadlineController.text.isEmpty ? null : deadlineController.text,
                            ));
                            Navigator.pop(context);
                          }
                        },
                        child: const Text('Save Note', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }
        );
      },
    );
  }

  void _showAddCategorySheet(String feature) {
    final catController = TextEditingController();
    String emoji = 'star';
    Color color = const Color(0xFF9C27B0);
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setCatState) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('New Category', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                Row(
                  children: [
                    GestureDetector(
                      onTap: () async {
                        showModalBottomSheet(
                          context: ctx,
                          backgroundColor: Colors.transparent,
                          builder: (BuildContext ctxEmoji) {
                            return IconPickerDialog(
                              onIconSelected: (iconName) {
                                setCatState(() => emoji = iconName);
                              }
                            );
                          }
                        );
                      },
                      child: Container(
                        height: 56, width: 56,
                        decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade300)),
                        child: Center(child: Icon(IconMapper.getIcon(emoji), size: 28)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Container(
                        height: 56,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade200)),
                        child: TextField(
                          controller: catController,
                          decoration: const InputDecoration(border: InputBorder.none, hintText: 'Category Name'),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity, height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF9C27B0), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    onPressed: () {
                      if (catController.text.isNotEmpty) {
                        ref.read(categoryProvider.notifier).addCategory(CategoryModel(
                          id: Random().nextInt(10000).toString(),
                          feature: feature,
                          name: catController.text,
                          icon: emoji,
                          color: color,
                        ));
                        Navigator.pop(ctx);
                      }
                    },
                    child: const Text('Save Category', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                )
              ],
            ),
          ),
        ),
      )
    );
  }

  @override
  Widget build(BuildContext context) {
    final allNotes = ref.watch(notesProvider);
    final notes = allNotes.where((note) {
      if (_searchQuery.isEmpty) return true;
      return note.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
             note.content.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFF8F9FA), Color(0xFFF3E7FC), Color(0xFFFFF0E5)],
              ),
            ),
          ),
          SafeArea(
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                _buildHeader(context),
                const SliverToBoxAdapter(child: SizedBox(height: 16)),
                SliverToBoxAdapter(
                  child: NotesGrid(
                    isGrid: _isGrid,
                    notes: notes.map((n) => {
                      'id': n.id,
                      'title': n.title,
                      'content': n.content,
                      'date': n.date,
                      'tag': n.tag,
                      'color': n.color.value,
                      'deadline': n.deadline,
                    }).toList(),
                    onNoteTap: (id) {
                      final note = notes.firstWhere((n) => n.id == id);
                      Navigator.push(context, MaterialPageRoute(builder: (_) => NoteDetailPage(note: note)));
                    },
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 120)),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 90.0),
        child: FloatingActionButton(
          onPressed: _showAddNoteSheet,
          backgroundColor: const Color(0xFF9C27B0),
          elevation: 8,
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(16))),
          child: const Icon(Icons.edit_document, color: Colors.white),
        ).animate().scale(delay: 500.ms, curve: Curves.easeOutBack),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        child: Column(
          children: [
            Row(
              children: [
                const Expanded(child: Text('Notes', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black87))),
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _isGrid = !_isGrid;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.6), borderRadius: BorderRadius.circular(12)),
                    child: Icon(_isGrid ? Icons.view_list_rounded : Icons.grid_view_rounded, color: Colors.black87, size: 20),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.8), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade200)),
              child: TextField(
                controller: _searchController,
                onChanged: (val) => setState(() => _searchQuery = val),
                decoration: const InputDecoration(border: InputBorder.none, hintText: 'Search notes...', icon: Icon(Icons.search_rounded, color: Colors.grey)),
              ),
            ),
          ],
        ).animate().fadeIn(duration: 400.ms).slideY(begin: -0.2, end: 0),
      ),
    );
  }
}

