import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'dart:math';
import 'dart:ui';
import '../providers/money_provider.dart';
import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';
import '../../../../core/providers/category_provider.dart';

class MoneyPage extends ConsumerStatefulWidget {
  const MoneyPage({super.key});

  @override
  ConsumerState<MoneyPage> createState() => _MoneyPageState();
}

class _MoneyPageState extends ConsumerState<MoneyPage> {
  String _selectedCategory = 'All';

  String _formatIDR(double amount) {
    String formatted = amount.toStringAsFixed(0).replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]}.');
    return 'Rp $formatted';
  }

  void _showAddTransactionSheet() {
    final titleController = TextEditingController();
    final amountController = TextEditingController();
    String selectedCat = 'Food';
    bool isExpenseType = true;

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
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(40)),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 30, offset: const Offset(0, -10))
                  ]
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 48,
                        height: 6,
                        decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text('New Transaction', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Color(0xFF1E293B))),
                    const SizedBox(height: 24),
                    
                    // Transaction Type Toggle
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(16)),
                      child: Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () => setSheetState(() { isExpenseType = true; if(selectedCat == 'Salary') selectedCat = 'Food'; }),
                              child: AnimatedContainer(
                                duration: 200.ms,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                decoration: BoxDecoration(color: isExpenseType ? Colors.white : Colors.transparent, borderRadius: BorderRadius.circular(12), boxShadow: isExpenseType ? [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)] : []),
                                child: Center(child: Text('Expense', style: TextStyle(color: isExpenseType ? const Color(0xFFE91E63) : Colors.grey.shade600, fontWeight: FontWeight.bold))),
                              ),
                            ),
                          ),
                          Expanded(
                            child: GestureDetector(
                              onTap: () => setSheetState(() { isExpenseType = false; selectedCat = 'Salary'; }),
                              child: AnimatedContainer(
                                duration: 200.ms,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                decoration: BoxDecoration(color: !isExpenseType ? Colors.white : Colors.transparent, borderRadius: BorderRadius.circular(12), boxShadow: !isExpenseType ? [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)] : []),
                                child: Center(child: Text('Income', style: TextStyle(color: !isExpenseType ? const Color(0xFF4CAF50) : Colors.grey.shade600, fontWeight: FontWeight.bold))),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Amount Input
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                      decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(24), border: Border.all(color: Colors.grey.shade200)),
                      child: Row(
                        children: [
                          const Text('Rp', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.grey)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: amountController,
                              keyboardType: TextInputType.number,
                              style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: Color(0xFF1E293B)),
                              decoration: const InputDecoration(border: InputBorder.none, hintText: '0', hintStyle: TextStyle(color: Colors.grey)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Title Input
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                      decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.grey.shade200)),
                      child: TextField(
                        controller: titleController,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)),
                        decoration: const InputDecoration(border: InputBorder.none, hintText: 'What was this for?', hintStyle: TextStyle(color: Colors.grey, fontWeight: FontWeight.normal)),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Category Selection
                    const Text('Category', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1E293B))),
                    const SizedBox(height: 12),
                    Consumer(
                      builder: (context, ref, _) {
                        final featureStr = isExpenseType ? 'money_expense' : 'money_income';
                        final allCategories = ref.watch(categoryProvider).where((c) => c.feature == featureStr).toList();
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
                                onTap: () => _showAddCategorySheet(featureStr),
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
                    
                    // Save Button
                    SizedBox(
                      width: double.infinity,
                      height: 60,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isExpenseType ? const Color(0xFFE91E63) : const Color(0xFF4CAF50), 
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          elevation: 0,
                        ),
                        onPressed: () {
                          if (titleController.text.isNotEmpty && amountController.text.isNotEmpty) {
                            _addTx(titleController.text, amountController.text, selectedCat, isExpenseType);
                            Navigator.pop(context);
                          }
                        },
                        child: Text(isExpenseType ? 'Add Expense' : 'Add Income', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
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

  void _addTx(String title, String amount, String category, bool isExpense) {
    // For now, map custom categories to a default icon in Transaction model
    // Later this should be updated when Money feature migrates to SQLite.
    IconData icon = Icons.category_rounded;
    Color color = isExpense ? const Color(0xFFE91E63) : const Color(0xFF4CAF50);
    
    // We try to find it in providers if possible
    final allCats = ref.read(categoryProvider).where((c) => c.feature.startsWith('money')).toList();
    try {
      final cat = allCats.firstWhere((c) => c.name == category);
      color = cat.color;
    } catch (_) {}

    ref.read(moneyProvider.notifier).addTransaction(Transaction(
      id: Random().nextInt(1000).toString(),
      title: title,
      date: 'Today',
      amount: double.parse(amount),
      icon: icon,
      color: color,
      isExpense: isExpense,
      // We will need iconName later
    ));
  }

  @override
  Widget build(BuildContext context) {
    final transactions = ref.watch(moneyProvider);
    final categories = ref.watch(categoryProvider).where((c) => c.feature.startsWith('money')).toList();
    
    double totalIncome = 0;
    double totalExpense = 0;
    for (final tx in transactions) {
      if (tx.isExpense) {
        totalExpense += tx.amount;
      } else {
        totalIncome += tx.amount;
      }
    }
    final totalBalance = totalIncome - totalExpense;

    final filteredTxs = _selectedCategory == 'All' 
        ? transactions 
        : transactions; // Basic filter for now since tx doesn't store category name.

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFE3F2FD), Color(0xFFE8F5E9), Color(0xFFF3E7FC)],
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                _buildAppBar(),
                const SizedBox(height: 16),
                _buildBalanceCard(totalBalance, totalIncome, totalExpense),
                const SizedBox(height: 24),
                _buildCategories(categories, transactions),
                const SizedBox(height: 16),
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.4),
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(40)),
                      border: Border.all(color: Colors.white.withOpacity(0.5), width: 1.5),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20, offset: const Offset(0, -5))
                      ]
                    ),
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(40)),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                        child: ListView.builder(
                          padding: const EdgeInsets.all(24),
                          itemCount: filteredTxs.length,
                          itemBuilder: (context, index) {
                            return _buildTransactionTile(filteredTxs[index], index);
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 90.0),
        child: FloatingActionButton(
          onPressed: _showAddTransactionSheet,
          backgroundColor: const Color(0xFF1E3A8A),
          elevation: 8,
          shape: const CircleBorder(),
          child: const Icon(Icons.add, color: Colors.white, size: 32),
        ).animate().scale(delay: 600.ms, curve: Curves.easeOutBack),
      ),
    );
  }

  Widget _buildAppBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text('Money Wallet', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF1E293B))),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.5), 
              shape: BoxShape.circle, 
              border: Border.all(color: Colors.white),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)]
            ),
            child: const Icon(Icons.analytics_outlined, color: Color(0xFF1E293B), size: 20),
          ),
        ],
      ),
    );
  }

  Widget _buildBalanceCard(double totalBalance, double totalIncome, double totalExpense) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF1E3A8A), Color(0xFF3B82F6)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(32),
          boxShadow: [
            // Neumorphic/Clay shadow
            BoxShadow(color: const Color(0xFF1E3A8A).withOpacity(0.4), blurRadius: 20, offset: const Offset(0, 15)),
            const BoxShadow(color: Colors.white30, blurRadius: 10, offset: Offset(-5, -5)),
          ],
          border: Border.all(color: Colors.white.withOpacity(0.2), width: 1.5),
        ),
        child: Column(
          children: [
            const Text('Total Balance', style: TextStyle(fontSize: 14, color: Colors.white70, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text(_formatIDR(totalBalance), style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -1)),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white.withOpacity(0.2))),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Income', style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.arrow_upward_rounded, color: Color(0xFF4CAF50), size: 16),
                            const SizedBox(width: 4),
                            Expanded(child: Text(_formatIDR(totalIncome), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14), overflow: TextOverflow.ellipsis)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white.withOpacity(0.2))),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Expense', style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.arrow_downward_rounded, color: Color(0xFFFF5252), size: 16),
                            const SizedBox(width: 4),
                            Expanded(child: Text(_formatIDR(totalExpense), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14), overflow: TextOverflow.ellipsis)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.1, end: 0),
    );
  }

  Widget _buildCategories(List<CategoryModel> categories, List<Transaction> transactions) {
    // Top 3 most used categories
    final catCount = <String, int>{};
    for (var tx in transactions) {
      catCount[tx.title] = (catCount[tx.title] ?? 0) + 1;
    }
    
    // Fallback sort if we want to match actual categories (we map them by color/icon logic for now, but simple counting is better)
    // Wait, transactions don't store category name yet, so we have to use color or title? 
    // Since we don't have category string on tx right now, we can just take the first 3 categories for now.
    
    final sortedCats = categories.toList();
    // take top 3
    final topCats = sortedCats.take(3).toList();
    
    final allCats = [CategoryModel(id: 'all', feature: 'money', name: 'All', icon: '💰', color: const Color(0xFF1E3A8A)), ...topCats];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: SizedBox(
        height: 100, // Fixed height so it's not too big
        child: GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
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
                    Text(filter.icon, style: TextStyle(fontSize: 24, color: isSelected ? Colors.white : filter.color)),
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

  void _showAddCategorySheet(String feature) {
    final catController = TextEditingController();
    String emoji = '🌟';
    Color color = const Color(0xFFE91E63);
    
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
                            return Container(
                              height: 300,
                              decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
                              child: EmojiPicker(
                                onEmojiSelected: (category, em) {
                                  setCatState(() => emoji = em.emoji);
                                  Navigator.pop(ctxEmoji);
                                },
                              ),
                            );
                          }
                        );
                      },
                      child: Container(
                        height: 56, width: 56,
                        decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade300)),
                        child: Center(child: Text(emoji, style: const TextStyle(fontSize: 28))),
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
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E3A8A), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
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

  Widget _buildTransactionTile(Transaction tx, int index) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.7),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: tx.color.withOpacity(0.15), 
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: tx.color.withOpacity(0.3)),
              ),
              child: Icon(tx.icon, color: tx.color, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tx.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
                  const SizedBox(height: 4),
                  Text(tx.date, style: TextStyle(color: Colors.grey.shade600, fontSize: 12, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: tx.isExpense ? const Color(0xFFFF5252).withOpacity(0.1) : const Color(0xFF4CAF50).withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${tx.isExpense ? '-' : '+'}${_formatIDR(tx.amount)}',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: tx.isExpense ? const Color(0xFFE91E63) : const Color(0xFF4CAF50)),
              ),
            ),
          ],
        ),
      ).animate().fadeIn(delay: (50).ms).slideX(begin: 0.1, end: 0),
    );
  }
}
