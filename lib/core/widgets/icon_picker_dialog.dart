import 'package:flutter/material.dart';
import '../utils/icon_mapper.dart';

class IconPickerDialog extends StatelessWidget {
  final Function(String) onIconSelected;

  const IconPickerDialog({Key? key, required this.onIconSelected}) : super(key: key);

  static const List<String> availableIcons = [
    'sun', 'cloud', 'moon', 'work', 'home', 
    'fire', 'food', 'car', 'cart', 'money', 
    'gift', 'star', 'shield', 'crown', 'trophy',
    'check', 'pin', 'list', 'target'
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 400,
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(topLeft: Radius.circular(24), topRight: Radius.circular(24)),
      ),
      child: Column(
        children: [
          const Text('Select Icon', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          Expanded(
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 5,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
              ),
              itemCount: availableIcons.length,
              itemBuilder: (context, index) {
                final iconName = availableIcons[index];
                return InkWell(
                  onTap: () {
                    onIconSelected(iconName);
                    Navigator.pop(context);
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Icon(IconMapper.getIcon(iconName), color: Colors.black87, size: 28),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
