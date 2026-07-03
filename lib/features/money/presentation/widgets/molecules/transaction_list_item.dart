import 'package:flutter/material.dart';
import '../atoms/transaction_icon.dart';
import '../../../../../../design_system/atoms/glass_card.dart';

class TransactionListItem extends StatelessWidget {
  final String title;
  final String date;
  final double amount;
  final IconData icon;
  final Color iconColor;
  final bool isExpense;

  const TransactionListItem({
    super.key,
    required this.title,
    required this.date,
    required this.amount,
    required this.icon,
    required this.iconColor,
    required this.isExpense,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: GlassCard(
        padding: const EdgeInsets.all(16),
        borderRadius: 24,
        child: Row(
          children: [
            TransactionIcon(icon: icon, color: iconColor),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87)),
                  const SizedBox(height: 4),
                  Text(date, style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                ],
              ),
            ),
            Text(
              '${isExpense ? '-' : '+'}\$${amount.toStringAsFixed(2)}',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 16,
                color: isExpense ? Colors.black87 : const Color(0xFF4CAF50),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
