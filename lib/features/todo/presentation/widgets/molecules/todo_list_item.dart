import 'package:flutter/material.dart';
import '../../../../../../design_system/atoms/glass_card.dart';
import '../atoms/todo_checkbox.dart';

class TodoListItem extends StatelessWidget {
  final String title;
  final String subtitle;
  final String? iconName;
  final bool isCompleted;
  final Color categoryColor;
  final VoidCallback onToggle;
  final VoidCallback onDelete;
  final VoidCallback onEdit;

  const TodoListItem({
    super.key,
    required this.title,
    required this.subtitle,
    this.iconName,
    required this.isCompleted,
    required this.categoryColor,
    required this.onToggle,
    required this.onDelete,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey(title),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDelete(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: Colors.red.shade400,
          borderRadius: BorderRadius.circular(24),
        ),
        child: const Icon(Icons.delete_sweep_rounded, color: Colors.white, size: 32),
      ),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 16.0),
        child: GestureDetector(
          onTap: onEdit,
          child: GlassCard(
            padding: const EdgeInsets.all(16),
            borderRadius: 24,
            child: Row(
              children: [
              Container(
                width: 4,
                height: 40,
                decoration: BoxDecoration(
                  color: categoryColor,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (iconName != null) ...[
                          if (iconName!.length <= 3 && iconName!.codeUnits.isNotEmpty)
                            Text(iconName!, style: const TextStyle(fontSize: 18))
                          else
                            Icon(_getIconData(iconName!), size: 18, color: categoryColor),
                          const SizedBox(width: 8),
                        ],
                        Expanded(
                          child: Text(
                            title,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                              decoration: isCompleted ? TextDecoration.lineThrough : null,
                              decorationColor: Colors.grey.shade500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.schedule_rounded, size: 14, color: Colors.grey.shade600),
                        const SizedBox(width: 4),
                        Text(
                          subtitle,
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              TodoCheckbox(
                  isCompleted: isCompleted,
                  onTap: onToggle,
                  activeColor: categoryColor,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  IconData _getIconData(String i) {
    switch(i) {
      case 'work': return Icons.work_rounded;
      case 'home': return Icons.home_rounded;
      case 'shop': return Icons.shopping_cart_rounded;
      case 'heart': return Icons.favorite_rounded;
      case 'star': return Icons.star_rounded;
      case 'flag': return Icons.flag_rounded;
      default: return Icons.check_circle_rounded;
    }
  }
}

