import re

page_path = 'lib/features/habit/presentation/pages/habit_page.dart'
with open(page_path, 'r', encoding='utf-8') as f:
    page = f.read()

edit_sheet_func = '''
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
                                return Container(
                                  height: 300,
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                                  ),
                                  child: EmojiPicker(
                                    onEmojiSelected: (category, emoji) {
                                      setSheetState(() {
                                        customEmoji = emoji.emoji;
                                      });
                                      Navigator.pop(ctx);
                                    },
                                  ),
                                );
                              }
                            );
                          },
                          child: Container(
                            height: 56,
                            width: 56,
                            decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade300)),
                            child: Center(child: Text(customEmoji, style: const TextStyle(fontSize: 28))),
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
                          Text(freq == 'weekly' ? 'Times per week: \' : 'Every \ days', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.grey.shade700)),
                          Row(
                            children: [
                              IconButton(onPressed: () { if(freqTarget > 1) setSheetState(() => freqTarget--); }, icon: const Icon(Icons.remove_circle_outline)),
                              Text('\', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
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
                                    Text(filter.icon, style: TextStyle(fontSize: 20, color: isSelected ? Colors.white : filter.color)),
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
                          final categoryData = ref.read(categoryProvider).firstWhere((c) => c.name == cat, orElse: () => CategoryModel(id: '', feature: 'habit', name: cat, icon: '??', color: const Color(0xFFFF5722)));
                          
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
'''

if '_showEditHabitSheet' not in page:
    page = page.replace('  void _showAddHabitSheet', edit_sheet_func + '\n  void _showAddHabitSheet')

# Add Dismissible and GestureDetector
tile_code = '''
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
'''
page = page.replace('''
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: GlassCard(
        padding: const EdgeInsets.all(16),''', tile_code)

# Add extra closing parenthesis for Dismissible and GestureDetector
page = page.replace('''
      ).animate().fadeIn(delay: (100).ms).slideX(begin: 0.1, end: 0),
    );''', '''
          ),
        ),
      ).animate().fadeIn(delay: (100).ms).slideX(begin: 0.1, end: 0),
    );''')

with open(page_path, 'w', encoding='utf-8') as f:
    f.write(page)

print('Updated habit_page.dart')
