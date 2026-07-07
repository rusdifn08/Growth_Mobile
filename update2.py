import os
import re

# Fix chat_room_page.dart
chat_file = r"lib\features\chat\presentation\pages\chat_room_page.dart"
if os.path.exists(chat_file):
    with open(chat_file, "r", encoding="utf-8") as f:
        content = f.read()
    
    # Remove import
    content = content.replace("import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';", "")
    
    # Remove _showEmojiPicker logic
    content = re.sub(r"\s*bool _showEmojiPicker = false;", "", content)
    content = re.sub(r"setState\(\(\) => _showEmojiPicker = false\);", "", content)
    
    # Remove EmojiPicker widget block
    content = re.sub(r"if \(_showEmojiPicker\)\s*SizedBox\(\s*height: 250,\s*child: EmojiPicker\(.*?\),\s*\),", "", content, flags=re.DOTALL)
    
    # Remove Emoji Picker toggle button
    button_block = """IconButton(
                    icon: Icon(_showEmojiPicker ? Icons.keyboard : Icons.emoji_emotions_outlined, color: Colors.grey),
                    onPressed: () {
                      setState(() {
                        _showEmojiPicker = !_showEmojiPicker;
                        if (_showEmojiPicker) {
                          _focusNode.unfocus();
                        } else {
                          _focusNode.requestFocus();
                        }
                      });
                    },
                  ),"""
    content = content.replace(button_block, "")
    
    with open(chat_file, "w", encoding="utf-8") as f:
        f.write(content)

# Fix habit_page.dart
habit_file = r"lib\features\habit\presentation\pages\habit_page.dart"
if os.path.exists(habit_file):
    with open(habit_file, "r", encoding="utf-8") as f:
        content = f.read()
        
    # Find Container with EmojiPicker inside setSheetState
    content = re.sub(
        r"Container\(\s*height: 300,\s*decoration: const BoxDecoration\(\s*color: Colors\.white,\s*borderRadius: BorderRadius\.vertical\(top: Radius\.circular\(24\)\),\s*\),\s*child: EmojiPicker\(\s*onEmojiSelected: \(category, emoji\) \{\s*setSheetState\(\(\) \{\s*customEmoji = emoji\.emoji;\s*\}\);\s*Navigator\.pop\(ctx2\);\s*\},\s*\),\s*\)",
        r"IconPickerDialog(onIconSelected: (iconName) { setSheetState(() { customEmoji = iconName; }); })",
        content, flags=re.DOTALL
    )
    
    with open(habit_file, "w", encoding="utf-8") as f:
        f.write(content)
