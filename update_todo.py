import re
path = 'lib/features/todo/presentation/widgets/molecules/todo_list_item.dart'
with open(path, 'r', encoding='utf-8') as f:
    c = f.read()

# Fix the duplicated lines
c = re.sub(r'color: Colors.grey.shade600,\s*fontSize: 12,\s*fontWeight: FontWeight.w600,\s*\),\s*\),\s*\]\,\s*\)\,\s*\]\,\s*\)\,\s*\)\,\s*TodoCheckbox\(', 'TodoCheckbox(', c, flags=re.DOTALL)
with open(path, 'w', encoding='utf-8') as f:
    f.write(c)

page_path = 'lib/features/todo/presentation/pages/todo_page.dart'
with open(page_path, 'r', encoding='utf-8') as f:
    p = f.read()

edit_sheet_func = '''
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
                      height: 56,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF4CAF50),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          elevation: 0,
                        ),
                        onPressed: () {
                          if (titleController.text.isNotEmpty) {
                            final categoryData = ref.read(categoryProvider).firstWhere((c) => c.name == selectedCat, orElse: () => CategoryModel(id: '', feature: 'todo', name: selectedCat, icon: '??', color: const Color(0xFF4CAF50)));
                            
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
'''

if '_showEditTaskSheet' not in p:
    p = p.replace('  void _showAddCategorySheet', edit_sheet_func + '\n  void _showAddCategorySheet')

p = p.replace(
    'onDelete: () => ref.read(todoProvider.notifier).deleteTodo(task.id),',
    'onDelete: () => ref.read(todoProvider.notifier).deleteTodo(task.id),\n                            onEdit: () => _showEditTaskSheet(task),'
)

with open(page_path, 'w', encoding='utf-8') as f:
    f.write(p)

print('Updated successfully')
