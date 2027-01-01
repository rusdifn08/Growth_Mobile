import re

path = 'lib/features/habit/presentation/providers/habit_provider.dart'
with open(path, 'r', encoding='utf-8') as f:
    c = f.read()

if "import '../../../../core/network/api_client.dart';" not in c:
    c = c.replace("import 'package:sqflite/sqflite.dart';", "import 'package:sqflite/sqflite.dart';\nimport '../../../../core/network/api_client.dart';")

# Add sync to addHabit
add_sync = '''
    // Sync with backend
    try {
      await ApiClient.dio.post('/habits', data: {
        'user_id': userId,
        'title': habitWithUser.title,
        'subtitle': habitWithUser.description ?? '',
        'category': habitWithUser.category,
        'target_days': habitWithUser.frequencyTarget ?? 7,
        'color': '#\',
        'icon': habitWithUser.iconName,
      });
    } catch (e) {
      print('Backend sync failed: \');
    }
  }
'''
c = c.replace('state = [...state, habitWithUser];\n  }', 'state = [...state, habitWithUser];' + add_sync)

# Add sync to toggleHabit
toggle_sync = '''    _loadFromDB();
    
    // Sync with backend
    try {
      await ApiClient.dio.patch('/habits/\');
    } catch (e) {
      print('Backend sync failed: \');
    }
  }
'''
c = c.replace('    _loadFromDB();\n  }', toggle_sync)

# Add updateHabit and deleteHabit
extra_funcs = '''
  Future<void> updateHabit(String id, {required String title, required String description, required String category, required Color color, required String iconName}) async {
    final db = await DatabaseHelper.instance.database;
    final habit = state.firstWhere((h) => h.id == id);
    
    await db.update('habits', {
      'title': title,
      'description': description,
      'category': category,
      'color': '#\',
      'iconName': iconName,
    }, where: 'id = ?', whereArgs: [id]);
    
    _loadFromDB();
    
    // Sync with backend
    try {
      await ApiClient.dio.put('/habits/\', data: {
        'title': title,
        'subtitle': description,
        'category': category,
        'target_days': habit.frequencyTarget ?? 7,
        'color': '#\',
        'icon': iconName,
      });
    } catch (e) {
      print('Backend sync failed: \');
    }
  }

  Future<void> deleteHabit(String id) async {
    final db = await DatabaseHelper.instance.database;
    await db.delete('habits', where: 'id = ?', whereArgs: [id]);
    await db.delete('habit_logs', where: 'habit_id = ?', whereArgs: [id]);
    _loadFromDB();
    
    // Sync with backend
    try {
      await ApiClient.dio.delete('/habits/\');
    } catch (e) {
      print('Backend sync failed: \');
    }
  }
'''
if 'Future<void> updateHabit' not in c:
    c = c.replace('Future<Map<String, double>> getWeeklyCompletionRate', extra_funcs + '\n  Future<Map<String, double>> getWeeklyCompletionRate')

with open(path, 'w', encoding='utf-8') as f:
    f.write(c)

print('Updated habit_provider.dart')
