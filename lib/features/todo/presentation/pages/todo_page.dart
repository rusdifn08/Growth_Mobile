import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../widgets/organisms/todo_header.dart';
import '../widgets/organisms/todo_category_list.dart';
import '../widgets/molecules/todo_list_item.dart';
import '../providers/todo_provider.dart';
import 'dart:math';
import 'package:intl/intl.dart';
import '../../../../core/utils/date_picker_util.dart';
import '../../../../core/utils/icon_mapper.dart';
import '../../../../core/widgets/icon_picker_dialog.dart';
import '../../../../core/providers/category_provider.dart';

class TodoPage extends ConsumerStatefulWidget {
  const TodoPage({super.key});

  @override
  ConsumerState<TodoPage> createState() => _TodoPageState();
}

class _TodoPageState extends ConsumerState<TodoPage> {
  String _selectedCategory = 'All';

  int _selectedDayIndex = DateTime.now().weekday % 7;
  Map<String, double> _completionRates = {};
  List<DateTime> _weekDates = [];
  final List<String> _days = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

  @override
  void initState() {
    super.initState();
    _initCalendar();
  }

  void _initCalendar() {
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday % 7));
    _weekDates = List.generate(7, (index) => startOfWeek.add(Duration(days: index)));
    _fetchRates(startOfWeek);
  }

  Future<void> _fetchRates(DateTime startOfWeek) async {
    final Map<String, double> rates = {};
    for (int i = 0; i < 7; i++) {
      final targetDate = startOfWeek.add(Duration(days: i));
      final dateStr = targetDate.toIso8601String().substring(0, 10);
      rates[dateStr] = await ref.read(todoProvider.notifier).getCompletionRateForDate(targetDate);
    }
    if (mounted) {
      setState(() {
        _completionRates = rates;
      });
    }
  }

  void _showAddTaskSheet() {
    final titleController = TextEditingController();
    final subtitleController = TextEditingController();
    String selectedCat = 'Work';
    String selectedIcon = 'star'; // Default emoji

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
                    const Text('Create New Task', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
                    const SizedBox(height: 24),
                    
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade200)),
                      child: TextField(
                        controller: titleController,
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                        decoration: const InputDecoration(border: InputBorder.none, hintText: 'What do you need to do?'),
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
                                  subtitleController.text = DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(wib) + ' WIB';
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
                                      subtitleController.text.isEmpty ? 'Time or Deadline (Optional)' : subtitleController.text,
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: subtitleController.text.isEmpty ? Colors.grey.shade500 : Colors.black87,
                                        fontWeight: subtitleController.text.isEmpty ? FontWeight.normal : FontWeight.w600,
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
                              subtitleController.text = DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(wib) + ' WIB';
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: const Color(0xFF4CAF50).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Icon(Icons.flash_on_rounded, color: Color(0xFF4CAF50)),
                          ),
                        ),
                      ],
                    ),
                    
                    const SizedBox(height: 24),
                    const Text('Category', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E293B), fontSize: 16)),
                    const SizedBox(height: 12),
                    Consumer(
                      builder: (context, ref, _) {
                        final allCategories = ref.watch(categoryProvider).where((c) => c.feature == 'todo').toList();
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
                                onTap: () => _showAddCategorySheet('todo'),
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
                            final isSelected = selectedCat == filter.name;
                            return GestureDetector(
                              onTap: () => setSheetState(() => selectedCat = filter.name),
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
                          backgroundColor: const Color(0xFF4CAF50),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          elevation: 0,
                        ),
                        onPressed: () {
                          if (titleController.text.isNotEmpty) {
                            final categoryData = ref.read(categoryProvider).firstWhere((c) => c.name == selectedCat, orElse: () => CategoryModel(id: '', feature: 'todo', name: selectedCat, icon: 'star', color: const Color(0xFF4CAF50)));
                            
                            ref.read(todoProvider.notifier).addTodo(Todo(
                              id: Random().nextInt(10000).toString(),
                              title: titleController.text,
                              subtitle: subtitleController.text.isEmpty ? 'Today' : subtitleController.text,
                              category: selectedCat,
                              icon: categoryData.icon,
                              color: categoryData.color,
                            ));
                            Navigator.pop(context);
                          }
                        },
                        child: const Text('Add Task', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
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


  void _showEditTaskSheet(Todo task) {
    final titleController = TextEditingController(text: task.title);
    final subtitleController = TextEditingController(text: task.subtitle);
    String selectedCat = task.category;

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
                    const Text('Edit Task', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
                    const SizedBox(height: 24),
                    
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade200)),
                      child: TextField(
                        controller: titleController,
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                        decoration: const InputDecoration(border: InputBorder.none, hintText: 'What do you need to do?'),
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
                                  subtitleController.text = DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(wib) + ' WIB';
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
                                      subtitleController.text.isEmpty ? 'Time or Deadline (Optional)' : subtitleController.text,
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: subtitleController.text.isEmpty ? Colors.grey.shade500 : Colors.black87,
                                        fontWeight: subtitleController.text.isEmpty ? FontWeight.normal : FontWeight.w600,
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
                              subtitleController.text = DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(wib) + ' WIB';
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: const Color(0xFF4CAF50).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Icon(Icons.flash_on_rounded, color: Color(0xFF4CAF50)),
                          ),
                        ),
                      ],
                    ),
                    
                    const SizedBox(height: 24),
                    const Text('Category', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E293B), fontSize: 16)),
                    const SizedBox(height: 12),
                    Consumer(
                      builder: (context, ref, _) {
                        final allCategories = ref.watch(categoryProvider).where((c) => c.feature == 'todo').toList();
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
                                onTap: () => _showAddCategorySheet('todo'),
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
                            final isSelected = selectedCat == filter.name;
                            return GestureDetector(
                              onTap: () => setSheetState(() => selectedCat = filter.name),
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
                          backgroundColor: const Color(0xFF4CAF50),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          elevation: 0,
                        ),
                        onPressed: () {
                          if (titleController.text.isNotEmpty) {
                            final categoryData = ref.read(categoryProvider).firstWhere((c) => c.name == selectedCat, orElse: () => CategoryModel(id: '', feature: 'todo', name: selectedCat, icon: 'star', color: const Color(0xFF4CAF50)));
                            
                            ref.read(todoProvider.notifier).updateTodo(
                              task.id,
                              title: titleController.text,
                              subtitle: subtitleController.text.isEmpty ? 'Today' : subtitleController.text,
                              category: selectedCat,
                              color: categoryData.color,
                            );
                            Navigator.pop(context);
                          }
                        },
                        child: const Text('Save Changes', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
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
    Color color = const Color(0xFF4CAF50);
    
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
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF4CAF50), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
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
    final tasks = ref.watch(todoProvider);
    final categories = ref.watch(categoryProvider).where((c) => c.feature == 'todo').toList();
    
    final filteredTasks = _selectedCategory == 'All' 
        ? tasks 
        : tasks.where((t) => t.category == _selectedCategory).toList();
        
    final completedCount = tasks.where((t) => t.isCompleted == true).length;

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFE8F5E9), 
                  Color(0xFFE3F2FD), 
                  Color(0xFFF3E7FC), 
                ],
              ),
            ),
          ),
          
          SafeArea(
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: TodoHeader(completedTasks: completedCount, totalTasks: tasks.length),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
                
                SliverToBoxAdapter(child: _buildWeeklyCalendar()),
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
                
                SliverToBoxAdapter(child: _buildCategoryGrid(categories)),
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
                
                if (filteredTasks.isEmpty)
                  SliverFillRemaining(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.check_circle_outline_rounded, size: 80, color: Colors.grey.shade400)
                              .animate().scale(curve: Curves.easeOutBack),
                          const SizedBox(height: 16),
                          Text('All done for now!', style: TextStyle(color: Colors.grey.shade500, fontSize: 18, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final task = filteredTasks[index];
                          return TodoListItem(
                            key: ValueKey(task.id),
                            title: task.title,
                            subtitle: task.subtitle,
                            iconName: task.icon,
                            isCompleted: task.isCompleted,
                            categoryColor: task.color,
                            onToggle: () => ref.read(todoProvider.notifier).toggleTodo(task.id),
                            onDelete: () => ref.read(todoProvider.notifier).deleteTodo(task.id),
                            onEdit: () => _showEditTaskSheet(task),
                          ).animate().fadeIn(delay: (100).ms).slideX(begin: 0.1, end: 0);
                        },
                        childCount: filteredTasks.length,
                      ),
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
          onPressed: _showAddTaskSheet,
          backgroundColor: const Color(0xFF4CAF50),
          elevation: 8,
          shape: const CircleBorder(),
          child: const Icon(Icons.add, color: Colors.white, size: 32),
        ).animate().scale(delay: 600.ms, curve: Curves.easeOutBack),
      ),
    );
  }
  Widget _buildWeeklyCalendar() {
    return SizedBox(
      height: 90,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        itemCount: _days.length,
        itemBuilder: (context, index) {
          final isSelected = index == _selectedDayIndex;
          final date = _weekDates[index];
          final dateStr = date.toIso8601String().substring(0, 10);
          final rate = _completionRates[dateStr] ?? 0.0;
          
          Color ringColor = Colors.transparent;
          if (rate == 1.0) ringColor = Colors.green;
          else if (rate >= 0.8) ringColor = Colors.lightGreen;
          else if (rate >= 0.6) ringColor = Colors.yellow;
          else if (rate >= 0.4) ringColor = Colors.orange;
          else if (rate > 0) ringColor = Colors.red;

          return GestureDetector(
            onTap: () => setState(() => _selectedDayIndex = index),
            child: Container(
              width: 60,
              margin: const EdgeInsets.only(right: 12),
              decoration: BoxDecoration(
                gradient: isSelected 
                    ? const LinearGradient(colors: [Color(0xFF81C784), Color(0xFF4CAF50)], begin: Alignment.topCenter, end: Alignment.bottomCenter)
                    : null,
                color: isSelected ? null : Colors.white.withOpacity(0.5),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: ringColor != Colors.transparent && !isSelected ? ringColor : Colors.white, width: ringColor != Colors.transparent && !isSelected ? 3 : 2),
                boxShadow: isSelected ? [BoxShadow(color: const Color(0xFF4CAF50).withOpacity(0.4), blurRadius: 12, offset: const Offset(0, 6))] : [],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(_days[index], style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: isSelected ? Colors.white : Colors.grey.shade600)),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(color: isSelected ? Colors.white : Colors.transparent, shape: BoxShape.circle),
                    child: Text('${date.day}', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isSelected ? const Color(0xFF4CAF50) : Colors.black87)),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCategoryGrid(List<CategoryModel> categories) {
    final allCats = [CategoryModel(id: 'all', feature: 'todo', name: 'All', icon: 'star', color: const Color(0xFF4CAF50)), ...categories];
    final rowCount = (allCats.length / 4).ceil();
    final height = (rowCount * 110.0); // Increased height to prevent clipping

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: SizedBox(
        height: height,
        child: GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          clipBehavior: Clip.none,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.9,
          ),
          itemCount: allCats.length,
          itemBuilder: (context, index) {
            final filter = allCats[index];
            final isSelected = filter.name == _selectedCategory;
            
            return GestureDetector(
              onTap: () => setState(() => _selectedCategory = filter.name),
              child: AnimatedContainer(
                duration: 300.ms,
                decoration: BoxDecoration(
                  color: isSelected ? filter.color : Colors.white.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: isSelected ? filter.color : Colors.white, width: 2),
                  boxShadow: isSelected ? [
                    BoxShadow(color: filter.color.withOpacity(0.4), blurRadius: 10, offset: const Offset(0, 4))
                  ] : [
                    BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 2))
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(IconMapper.getIcon(filter.icon), size: 24, color: isSelected ? Colors.white : filter.color),
                    const SizedBox(height: 8),
                    Text(
                      filter.name,
                      style: TextStyle(
                        color: isSelected ? Colors.white : Colors.black87,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                        fontSize: 12,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

