import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../molecules/transaction_list_item.dart';

class RecentTransactions extends StatelessWidget {
  final List<Map<String, dynamic>> transactions;

  const RecentTransactions({
    super.key,
    required this.transactions,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Recent Transactions', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87)),
            TextButton(
              onPressed: () {},
              child: const Text('View All', style: TextStyle(color: Color(0xFF6B4EFF))),
            ),
          ],
        ),
        const SizedBox(height: 16),
        ...transactions.asMap().entries.map((entry) {
          final index = entry.key;
          final tx = entry.value;
          return TransactionListItem(
            title: tx['title'],
            date: tx['date'],
            amount: tx['amount'],
            icon: tx['icon'],
            iconColor: Color(tx['color']),
            isExpense: tx['isExpense'],
          ).animate().fadeIn(delay: (300 + (index * 100)).ms).slideX(begin: 0.1, end: 0);
        }),
      ],
    );
  }
}
