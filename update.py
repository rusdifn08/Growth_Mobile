import os
import re

files_to_update = [
    r"lib\features\todo\presentation\pages\todo_page.dart",
    r"lib\features\habit\presentation\pages\habit_page.dart",
    r"lib\features\money\presentation\pages\money_page.dart",
    r"lib\features\notes\presentation\pages\notes_page.dart"
]

for file_path in files_to_update:
    if not os.path.exists(file_path):
        continue
        
    with open(file_path, "r", encoding="utf-8") as f:
        content = f.read()
        
    # Replace import
    content = content.replace("import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';", "import '../../../../core/utils/icon_mapper.dart';\nimport '../../../../core/widgets/icon_picker_dialog.dart';")
    
    # Replace default emojis
    content = re.sub(r"String selectedIcon = '.*?';", "String selectedIcon = 'star';", content)
    content = re.sub(r"String emoji = '.*?';", "String emoji = 'star';", content)
    content = re.sub(r"String customEmoji = '.*?';", "String customEmoji = 'star';", content)
    
    # Replace EmojiPicker modal
    old_picker = """return Container(
                              height: 300,
                              decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
                              child: EmojiPicker(
                                onEmojiSelected: (category, em) {
                                  setCatState(() => emoji = em.emoji);
                                  Navigator.pop(ctxEmoji);
                                },
                              ),
                            );"""
    new_picker = """return IconPickerDialog(
                              onIconSelected: (iconName) {
                                setCatState(() => emoji = iconName);
                              }
                            );"""
    content = content.replace(old_picker, new_picker)

    # Note: habit_page uses `customEmoji` instead of `emoji` in some places. Let's do a generic replace for EmojiPicker
    content = re.sub(
        r"return Container\(\s*height: 300,\s*decoration: const BoxDecoration\(.*?\),\s*child: EmojiPicker\(\s*onEmojiSelected: \(category, em\) \{\s*setCatState\(\(\) => (.*?) = em\.emoji\);\s*Navigator\.pop\(ctxEmoji\);\s*\},\s*\),\s*\);",
        r"return IconPickerDialog(onIconSelected: (iconName) { setCatState(() => \1 = iconName); });",
        content, flags=re.DOTALL
    )
    content = re.sub(
        r"return Container\(\s*height: 300,\s*decoration: const BoxDecoration\(.*?\),\s*child: EmojiPicker\(\s*onEmojiSelected: \(category, em\) \{\s*setModalState\(\(\) => (.*?) = em\.emoji\);\s*Navigator\.pop\(ctxEmoji\);\s*\},\s*\),\s*\);",
        r"return IconPickerDialog(onIconSelected: (iconName) { setModalState(() => \1 = iconName); });",
        content, flags=re.DOTALL
    )

    # Replace Text(emoji, ...) with Icon(IconMapper.getIcon(emoji), ...)
    content = re.sub(
        r"Text\((emoji|customEmoji),\s*style:\s*const\s*TextStyle\(fontSize:\s*(\d+)\)\)",
        r"Icon(IconMapper.getIcon(\1), size: \2)",
        content
    )
    content = re.sub(
        r"Text\((emoji|customEmoji),\s*style:\s*TextStyle\(fontSize:\s*(\d+)\)\)",
        r"Icon(IconMapper.getIcon(\1), size: \2)",
        content
    )

    # Replace Text(filter.icon, ...) with Icon(IconMapper.getIcon(filter.icon), ...)
    content = re.sub(
        r"Text\((.*?\.icon),\s*style:\s*TextStyle\(fontSize:\s*(\d+),\s*color:\s*(.*?)\)\)",
        r"Icon(IconMapper.getIcon(\1), size: \2, color: \3)",
        content
    )
    
    # Replace Text(categoryData.icon, ...)
    content = re.sub(
        r"Text\((categoryData\.icon|cat\.icon),\s*style:\s*const\s*TextStyle\(fontSize:\s*(\d+)\)\)",
        r"Icon(IconMapper.getIcon(\1), size: \2)",
        content
    )

    # Check for hardcoded fallback icons in categories
    content = re.sub(r"icon: '[\s\S]{1,5}?', color: const Color", "icon: 'star', color: const Color", content)
    
    with open(file_path, "w", encoding="utf-8") as f:
        f.write(content)
