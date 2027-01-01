import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import '../../../../design_system/atoms/glass_card.dart';
import '../providers/habit_provider.dart';
import '../../../../core/providers/category_provider.dart';
import 'dart:math';
import 'package:intl/intl.dart';
import '../../../../core/utils/icon_mapper.dart';
import '../../../../core/widgets/icon_picker_dialog.dart';

class HabitPage extends ConsumerStatefulWidget {
  const HabitPage({super.key});

  @override
  ConsumerState<HabitPage> createState() => _HabitPageState();
}

class _HabitPageState extends ConsumerState<HabitPage> {
  int _selectedDayIndex = DateTime.now().weekday % 7;
  String _selectedFilter = 'All';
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
    // Start of week (Sunday)
    final startOfWeek = now.subtract(Duration(days: now.weekday % 7));
    _weekDates = List.generate(7, (index) => startOfWeek.add(Duration(days: index)));
    _fetchRates(startOfWeek);
  }

  Future<void> _fetchRates(DateTime startOfWeek) async {
    final rates = await ref.read(habitProvider.notifier).getWeeklyCompletionRate(startOfWeek, startOfWeek.add(const Duration(days: 6)));
    if (mounted) {
      setState(() {
        _completionRates = rates;
      });
    }
  }


  void _showEditHabitSheet(Habit habit) {
    String selectedPreset = 'Custom';
    String freq = habit.frequencyType ?? 'daily';
    int freqTarget = habit.frequencyTarget ?? 1;
    String cat = habit.category;
    final customController = TextEditingController(text: habit.title);
    final descController = TextEditingController(text: habit.description ?? '');
    String customEmoji = habit.iconName;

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
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                decoration: BoxDecoration(color: Colors.white, borderRadius: const BorderRadius.vertical(top: Radius.circular(40)), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 30, offset: const Offset(0, -10))]),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(child: Container(width: 48, height: 6, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(10)))),
                    const SizedBox(height: 24),
                    const Text('Edit Habit', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Color(0xFF1E293B))),
                    const SizedBox(height: 24),
                    
                    Row(
                      children: [
                        GestureDetector(
                          onTap: () {
                            showModalBottomSheet(
                              context: context,
                              backgroundColor: Colors.transparent,
                              builder: (BuildContext ctx) {
                                return IconPickerDialog(
                                  onIconSelected: (iconName) {
                                    setSheetState(() {
                                      customEmoji = iconName;
                                    });
                                  }
                                );
                              }
                            );
                          },
                          child: Container(
                            height: 56,
                            width: 56,
                            decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade300)),
                            child: Center(child: Icon(IconMapper.getIcon(customEmoji), size: 28)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Container(
                            height: 56,
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade200)),
                            child: Center(
                              child: TextField(controller: customController, style: const TextStyle(fontWeight: FontWeight.bold), decoration: const InputDecoration(border: InputBorder.none, hintText: 'Habit Name')),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                      decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.grey.shade200)),
                      child: TextField(controller: descController, decoration: const InputDecoration(border: InputBorder.none, hintText: 'Description or notes (optional)')),
                    ),

                    const SizedBox(height: 20),
                    const Text('Frequency:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1E293B))),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setSheetState(() { freq = 'daily'; freqTarget = 1; }),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(color: freq == 'daily' ? const Color(0xFF1E3A8A) : Colors.transparent, borderRadius: BorderRadius.circular(16), border: Border.all(color: freq == 'daily' ? const Color(0xFF1E3A8A) : Colors.grey.shade300)),
                              child: Center(child: Text('Daily', style: TextStyle(color: freq == 'daily' ? Colors.white : Colors.grey.shade700, fontWeight: FontWeight.bold))),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setSheetState(() { freq = 'weekly'; freqTarget = 3; }),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(color: freq == 'weekly' ? const Color(0xFF1E3A8A) : Colors.transparent, borderRadius: BorderRadius.circular(16), border: Border.all(color: freq == 'weekly' ? const Color(0xFF1E3A8A) : Colors.grey.shade300)),
                              child: Center(child: Text('Weekly', style: TextStyle(color: freq == 'weekly' ? Colors.white : Colors.grey.shade700, fontWeight: FontWeight.bold))),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setSheetState(() { freq = 'interval'; freqTarget = 2; }),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(color: freq == 'interval' ? const Color(0xFF1E3A8A) : Colors.transparent, borderRadius: BorderRadius.circular(16), border: Border.all(color: freq == 'interval' ? const Color(0xFF1E3A8A) : Colors.grey.shade300)),
                              child: Center(child: Text('Interval', style: TextStyle(color: freq == 'interval' ? Colors.white : Colors.grey.shade700, fontWeight: FontWeight.bold))),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (freq != 'daily') ...[
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(freq == 'weekly' ? 'Times per week: ' : 'Every \ days', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.grey.shade700)),
                          Row(
                            children: [
                              IconButton(onPressed: () { if(freqTarget > 1) setSheetState(() => freqTarget--); }, icon: const Icon(Icons.remove_circle_outline)),
                              Text('', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                              IconButton(onPressed: () { if(freqTarget < 7) setSheetState(() => freqTarget++); }, icon: const Icon(Icons.add_circle_outline)),
                            ],
                          )
                        ],
                      )
                    ],

                    const SizedBox(height: 20),
                    const Text('Category:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1E293B))),
                    const SizedBox(height: 12),
                    Consumer(
                      builder: (context, ref, _) {
                        final allCategories = ref.watch(categoryProvider).where((c) => c.feature == 'habit').toList();
                        return GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 4,
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                            childAspectRatio: 1.0,
                          ),
                          itemCount: allCategories.length,
                          itemBuilder: (context, index) {
                            final filter = allCategories[index];
                            final isSelected = cat == filter.name;
                            return GestureDetector(
                              onTap: () => setSheetState(() => cat = filter.name),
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
                      height: 60,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E3A8A), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)), elevation: 0),
                        onPressed: () {
                          if (customController.text.isEmpty) return;
                          final categoryData = ref.read(categoryProvider).firstWhere((c) => c.name == cat, orElse: () => CategoryModel(id: '', feature: 'habit', name: cat, icon: 'star', color: const Color(0xFFFF5722)));
                          
                          ref.read(habitProvider.notifier).updateHabit(
                            habit.id,
                            title: customController.text,
                            description: descController.text,
                            category: cat,
                            color: categoryData.color,
                            iconName: customEmoji,
                          );
                          Navigator.pop(context);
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

  void _showAddHabitSheet() {
    String selectedPreset = 'Drink Water';
    String freq = 'daily';
    int freqTarget = 1;
    String cat = 'Morning';
    final customController = TextEditingController();
    final descController = TextEditingController();
    String customEmoji = 'star';

    final presets = [
      {'title': 'Drink Water', 'icon': 'water', 'iconData': Icons.water_drop_rounded, 'color': const Color(0xFF2196F3)},
      {'title': 'Poop / BAB', 'icon': 'poop', 'iconData': Icons.spa_rounded, 'color': const Color(0xFF795548)},
      {'title': 'Exercise', 'icon': 'exercise', 'iconData': Icons.directions_run_rounded, 'color': const Color(0xFF4CAF50)},
      {'title': 'Read', 'icon': 'read', 'iconData': Icons.menu_book_rounded, 'color': const Color(0xFF9C27B0)},
      {'title': 'Custom', 'icon': 'star', 'iconData': Icons.add_circle_outline_rounded, 'color': const Color(0xFFFF5722)},
    ];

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
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                decoration: BoxDecoration(color: Colors.white, borderRadius: const BorderRadius.vertical(top: Radius.circular(40)), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 30, offset: const Offset(0, -10))]),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(child: Container(width: 48, height: 6, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(10)))),
                    const SizedBox(height: 24),
                    const Text('New Habit', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Color(0xFF1E293B))),
                    const SizedBox(height: 24),
                    
                    const Text('Select a template:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1E293B))),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: presets.map((preset) {
                        final isSelected = selectedPreset == preset['title'];
                        return GestureDetector(
                          onTap: () => setSheetState(() => selectedPreset = preset['title'] as String),
                          child: AnimatedContainer(
                            duration: 300.ms,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            decoration: BoxDecoration(
                              color: isSelected ? (preset['color'] as Color) : Colors.transparent,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: isSelected ? (preset['color'] as Color) : Colors.grey.shade300, width: 2),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(preset['iconData'] as IconData, color: isSelected ? Colors.white : Colors.grey.shade600, size: 20),
                                const SizedBox(width: 8),
                                Text(preset['title'] as String, style: TextStyle(color: isSelected ? Colors.white : Colors.grey.shade700, fontWeight: isSelected ? FontWeight.bold : FontWeight.w500)),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    
                    if (selectedPreset == 'Custom') ...[
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          GestureDetector(
                            onTap: () {
                              showModalBottomSheet(
                                context: context,
                                backgroundColor: Colors.transparent,
                                builder: (BuildContext ctx) {
                                  return IconPickerDialog(
                                    onIconSelected: (iconName) {
                                      setSheetState(() {
                                        customEmoji = iconName;
                                      });
                                    }
                                  );
                                }
                              );
                            },
                            child: Container(
                              height: 56,
                              width: 56,
                              decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade300)),
                              child: Center(child: Icon(IconMapper.getIcon(customEmoji), size: 28)),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Container(
                              height: 56,
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                              decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade200)),
                              child: Center(
                                child: TextField(controller: customController, style: const TextStyle(fontWeight: FontWeight.bold), decoration: const InputDecoration(border: InputBorder.none, hintText: 'My Custom Habit...')),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],

                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                      decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.grey.shade200)),
                      child: TextField(controller: descController, decoration: const InputDecoration(border: InputBorder.none, hintText: 'Description or notes (optional)')),
                    ),

                    const SizedBox(height: 20),
                    const Text('Frequency:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1E293B))),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setSheetState(() { freq = 'daily'; freqTarget = 1; }),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(color: freq == 'daily' ? const Color(0xFF1E3A8A) : Colors.transparent, borderRadius: BorderRadius.circular(16), border: Border.all(color: freq == 'daily' ? const Color(0xFF1E3A8A) : Colors.grey.shade300)),
                              child: Center(child: Text('Daily', style: TextStyle(color: freq == 'daily' ? Colors.white : Colors.grey.shade700, fontWeight: FontWeight.bold))),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setSheetState(() { freq = 'weekly'; freqTarget = 3; }),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(color: freq == 'weekly' ? const Color(0xFF1E3A8A) : Colors.transparent, borderRadius: BorderRadius.circular(16), border: Border.all(color: freq == 'weekly' ? const Color(0xFF1E3A8A) : Colors.grey.shade300)),
                              child: Center(child: Text('Weekly', style: TextStyle(color: freq == 'weekly' ? Colors.white : Colors.grey.shade700, fontWeight: FontWeight.bold))),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setSheetState(() { freq = 'interval'; freqTarget = 2; }),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(color: freq == 'interval' ? const Color(0xFF1E3A8A) : Colors.transparent, borderRadius: BorderRadius.circular(16), border: Border.all(color: freq == 'interval' ? const Color(0xFF1E3A8A) : Colors.grey.shade300)),
                              child: Center(child: Text('Interval', style: TextStyle(color: freq == 'interval' ? Colors.white : Colors.grey.shade700, fontWeight: FontWeight.bold))),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (freq != 'daily') ...[
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(freq == 'weekly' ? 'Times per week: $freqTarget' : 'Every $freqTarget days', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.grey.shade700)),
                          Row(
                            children: [
                              IconButton(onPressed: () { if(freqTarget > 1) setSheetState(() => freqTarget--); }, icon: const Icon(Icons.remove_circle_outline)),
                              Text('$freqTarget', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                              IconButton(onPressed: () { if(freqTarget < 7) setSheetState(() => freqTarget++); }, icon: const Icon(Icons.add_circle_outline)),
                            ],
                          )
                        ],
                      )
                    ],

                    const SizedBox(height: 20),
                    const Text('Category:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1E293B))),
                    const SizedBox(height: 12),
                    Consumer(
                      builder: (context, ref, _) {
                        final allCategories = ref.watch(categoryProvider).where((c) => c.feature == 'habit').toList();
                        return GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 4,
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                            childAspectRatio: 1.0,
                          ),
                          itemCount: allCategories.length,
                          itemBuilder: (context, index) {
                            final filter = allCategories[index];
                            final isSelected = cat == filter.name;
                            return GestureDetector(
                              onTap: () => setSheetState(() => cat = filter.name),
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
                      height: 60,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E3A8A), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)), elevation: 0),
                        onPressed: () {
                          String finalTitle = selectedPreset;
                          Color finalColor = const Color(0xFFFF5722);
                          String finalIcon = 'star';

                          if (selectedPreset == 'Custom') {
                            if (customController.text.isEmpty) return;
                            finalTitle = customController.text;
                            finalIcon = customEmoji; // Custom emoji as icon string
                          } else {
                            final presetData = presets.firstWhere((p) => p['title'] == selectedPreset);
                            finalColor = presetData['color'] as Color;
                            finalIcon = presetData['icon'] as String;
                          }

                          ref.read(habitProvider.notifier).addHabit(Habit(
                            id: Random().nextInt(1000).toString(),
                            title: finalTitle,
                            icon: Icons.star_rounded, // fallback
                            iconName: finalIcon,
                            color: finalColor,
                            streak: 0,
                            category: cat,
                            description: descController.text.isEmpty ? null : descController.text,
                            frequencyType: freq,
                            frequencyTarget: freqTarget,
                          ));
                          Navigator.pop(context);
                        },
                        child: const Text('Create Habit', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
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

  @override
  Widget build(BuildContext context) {
    final habits = ref.watch(habitProvider);
    final categories = ref.watch(categoryProvider).where((c) => c.feature == 'habit').toList();
    
    final filteredHabits = _selectedFilter == 'All' 
        ? habits 
        : habits.where((h) => h.category == _selectedFilter).toList();

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFFFF0E5), Color(0xFFFFDFD6), Color(0xFFF0F4F8)],
              ),
            ),
          ),
          SafeArea(
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                _buildHeader(),
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
                SliverToBoxAdapter(child: _buildWeeklyCalendar()),
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
                SliverToBoxAdapter(child: _buildDailySummaryCard(habits)),
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
                SliverToBoxAdapter(child: _buildTimeFilters(categories)),
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final habit = filteredHabits[index];
                        return _buildHabitTile(habit, index);
                      },
                      childCount: filteredHabits.length,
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
          onPressed: _showAddHabitSheet,
          backgroundColor: const Color(0xFFFF5722),
          elevation: 8,
          shape: const CircleBorder(),
          child: const Icon(Icons.add, color: Colors.white, size: 32),
        ).animate().scale(delay: 600.ms, curve: Curves.easeOutBack),
      ),
    );
  }

  Widget _buildHeader() {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Hello, Rusdi', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.black87)),
                    Text(DateFormat('EEEE, MMM d').format(DateTime.now()), style: TextStyle(fontSize: 14, color: Colors.grey.shade700, fontWeight: FontWeight.w500)),
                  ],
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.6), shape: BoxShape.circle),
              child: GestureDetector(
                onTap: () {
                  // TODO: Implement actual search functionality
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Search feature coming soon!')));
                },
                child: const Icon(Icons.search_rounded, color: Colors.black87),
              ),
            ),
          ],
        ).animate().fadeIn(duration: 400.ms).slideY(begin: -0.2, end: 0),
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
          if (rate == 1.0) {
            ringColor = Colors.green; // 100% Sempurna
          } else if (rate >= 0.8) {
            ringColor = Colors.lightGreen; // 80 - 99%
          } else if (rate >= 0.6) {
            ringColor = Colors.yellow; // 60 - 79%
          } else if (rate >= 0.4) {
            ringColor = Colors.orange; // 40 - 59%
          } else if (rate > 0) {
            ringColor = Colors.red; // < 40% but has data
          }

          return GestureDetector(
            onTap: () => setState(() => _selectedDayIndex = index),
            child: Container(
              width: 60,
              margin: const EdgeInsets.only(right: 12),
              decoration: BoxDecoration(
                gradient: isSelected 
                    ? const LinearGradient(colors: [Color(0xFFFF8E53), Color(0xFFFF5722)], begin: Alignment.topCenter, end: Alignment.bottomCenter)
                    : null,
                color: isSelected ? null : Colors.white.withOpacity(0.5),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: ringColor != Colors.transparent && !isSelected ? ringColor : Colors.white, width: ringColor != Colors.transparent && !isSelected ? 3 : 2),
                boxShadow: isSelected ? [BoxShadow(color: const Color(0xFFFF5722).withOpacity(0.4), blurRadius: 12, offset: const Offset(0, 6))] : [],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(_days[index], style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: isSelected ? Colors.white : Colors.grey.shade600)),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(color: isSelected ? Colors.white : Colors.transparent, shape: BoxShape.circle),
                    child: Text('${date.day}', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isSelected ? const Color(0xFFFF5722) : Colors.black87)),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDailySummaryCard(List<Habit> allHabits) {
    final completed = allHabits.where((h) => h.isCompleted).length;
    final total = allHabits.length;
    final progress = total == 0 ? 0.0 : completed / total;
    
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: GlassCard(
        padding: const EdgeInsets.all(24),
        borderRadius: 32,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: const Color(0xFFFF5722).withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
                    child: const Text('Daily Challenge', style: TextStyle(color: Color(0xFFFF5722), fontWeight: FontWeight.bold, fontSize: 12)),
                  ),
                  const SizedBox(height: 12),
                  Text(total == 0 ? 'No plans\nyet today' : '$completed of $total\nhabits done', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, height: 1.2, color: Colors.black87)),
                ],
              ),
            ),
            SizedBox(
              width: 100,
              height: 100,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 90,
                    height: 90,
                    child: CircularProgressIndicator(value: progress, strokeWidth: 10, backgroundColor: Colors.white.withOpacity(0.5), color: const Color(0xFFFF5722), strokeCap: StrokeCap.round),
                  ),
                  Icon(progress == 1.0 && total > 0 ? Icons.celebration_rounded : Icons.local_fire_department_rounded, color: const Color(0xFFFF5722), size: 40)
                      .animate(onPlay: (controller) => controller.repeat(reverse: true))
                      .scale(begin: const Offset(1, 1), end: const Offset(1.1, 1.1), duration: 1.seconds),
                ],
              ),
            ),
          ],
        ),
      ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.1, end: 0),
    );
  }

  Widget _buildTimeFilters(List<CategoryModel> categories) {
    // Add "All" option manually at the start
    final allCats = [CategoryModel(id: 'all', feature: 'habit', name: 'All', icon: 'star', color: const Color(0xFFFF5722)), ...categories];
    
    // Calculate required height based on items (4 columns)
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
            final isSelected = filter.name == _selectedFilter;
            
            return GestureDetector(
              onTap: () => setState(() => _selectedFilter = filter.name),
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

  Widget _buildHabitTile(Habit habit, int index) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Dismissible(
        key: ValueKey(habit.id),
        direction: DismissDirection.endToStart,
        onDismissed: (_) {
          ref.read(habitProvider.notifier).deleteHabit(habit.id);
        },
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 24),
          decoration: BoxDecoration(
            color: Colors.red.shade400,
            borderRadius: BorderRadius.circular(24),
          ),
          child: const Icon(Icons.delete_sweep_rounded, color: Colors.white, size: 32),
        ),
        child: GestureDetector(
          onTap: () => _showEditHabitSheet(habit),
          child: GlassCard(
            padding: const EdgeInsets.all(16),

        borderRadius: 24,
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: habit.color.withOpacity(0.15), borderRadius: BorderRadius.circular(20)),
              child: _buildHabitIcon(habit),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(habit.title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87, decoration: habit.isCompleted ? TextDecoration.lineThrough : null, decorationColor: Colors.grey.shade500)),
                  if (habit.description != null && habit.description!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(habit.description!, style: TextStyle(fontSize: 12, color: Colors.grey.shade600, decoration: habit.isCompleted ? TextDecoration.lineThrough : null)),
                  ],
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(Icons.refresh_rounded, size: 14, color: Colors.grey.shade600),
                      const SizedBox(width: 4),
                      Text(habit.frequencyType == 'interval' ? 'Every ${habit.frequencyTarget} days' : (habit.frequencyType == 'weekly' ? '${habit.frequencyTarget}x a week' : 'Daily'), style: TextStyle(color: Colors.grey.shade600, fontSize: 12, fontWeight: FontWeight.w600)),
                      const SizedBox(width: 12),
                      const Icon(Icons.local_fire_department_rounded, size: 14, color: Color(0xFFFF5722)),
                      const SizedBox(width: 2),
                      Text('${habit.streak} days', style: const TextStyle(color: Color(0xFFFF5722), fontSize: 12, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ],
              ),
            ),
            GestureDetector(
              onTap: () {
                ref.read(habitProvider.notifier).toggleHabit(habit.id);
              },
              child: AnimatedContainer(
                duration: 300.ms,
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: habit.isCompleted ? const Color(0xFFFF5722) : Colors.transparent,
                  shape: BoxShape.circle,
                  border: Border.all(color: habit.isCompleted ? const Color(0xFFFF5722) : Colors.grey.shade400, width: 2),
                ),
                child: habit.isCompleted ? const Icon(Icons.check_rounded, color: Colors.white, size: 20).animate().scale(curve: Curves.elasticOut) : null,
              ),
            ),
          ],
        ),
          ),
        ),
      ).animate().fadeIn(delay: (100).ms).slideX(begin: 0.1, end: 0),
    );
  }

  Widget _buildHabitIcon(Habit habit) {
    if (habit.iconName != null && habit.iconName!.length <= 3 && habit.iconName!.codeUnits.isNotEmpty) {
      // It's likely an emoji
      return Text(habit.iconName!, style: const TextStyle(fontSize: 28));
    }
    return Icon(habit.icon, color: habit.color, size: 32);
  }

}
