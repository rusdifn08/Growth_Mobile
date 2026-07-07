import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('productivity.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getApplicationDocumentsDirectory();
    final path = join(dbPath.path, filePath);

    return await openDatabase(
      path,
      version: 7, // Upgraded to v7 for user_id
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
    );
  }

  Future _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // For early dev: drop everything and recreate on version bump
    await db.execute('DROP TABLE IF EXISTS todos');
    await db.execute('DROP TABLE IF EXISTS habit_logs');
    await db.execute('DROP TABLE IF EXISTS habits');
    await db.execute('DROP TABLE IF EXISTS categories');
    await db.execute('DROP TABLE IF EXISTS user_stats');
    await db.execute('DROP TABLE IF EXISTS user_achievements');
    await _createDB(db, newVersion);
  }

  Future _createDB(Database db, int version) async {
    const idType = 'TEXT PRIMARY KEY';
    const textType = 'TEXT NOT NULL';
    const textNullType = 'TEXT';
    const intType = 'INTEGER NOT NULL';
    const intNullType = 'INTEGER';
    const boolType = 'INTEGER NOT NULL';

    // User Achievements Table (Gamification)
    await db.execute('''
CREATE TABLE user_achievements (
  id $idType,
  badge_id $textType,
  unlocked_at $textType
)
''');

    // User Stats Table (Gamification)
    await db.execute('''
CREATE TABLE user_stats (
  id $idType,
  exp $intType,
  coins $intType,
  tier $intType,
  last_active $textType,
  freeze_tickets $intType
)
''');

    // Categories Table (New)
    await db.execute('''
CREATE TABLE categories (
  id $idType,
  feature $textType,
  name $textType,
  icon $textType,
  color $textType,
  createdAt $textType
)
''');

    // Habits Table (Updated)
    await db.execute('''
CREATE TABLE habits (
  id $idType,
  user_id $textNullType,
  title $textType,
  iconName $textType,
  color $textType,
  streak $intType,
  category $textType,
  description $textNullType,
  frequency_type $textNullType, 
  frequency_target $intNullType,
  createdAt $textType
)
''');

    // Habit Logs Table (Updated)
    await db.execute('''
CREATE TABLE habit_logs (
  id $idType,
  user_id $textNullType,
  habit_id $textType,
  date $textType,
  time_logged $textType,
  is_completed $boolType,
  FOREIGN KEY (habit_id) REFERENCES habits (id) ON DELETE CASCADE
)
''');

    // To-Do Table
    await db.execute('''
CREATE TABLE todos (
  id $idType,
  user_id $textNullType,
  title $textType,
  subtitle $textType,
  category $textType,
  icon $textType,
  color $textType,
  is_completed $boolType,
  createdAt $textType
)
''');

    // Insert Default User Stats
    await db.insert('user_stats', {
      'id': 'default_user',
      'exp': 0,
      'coins': 0,
      'tier': 1,
      'last_active': DateTime.now().toIso8601String(),
      'freeze_tickets': 0,
    });

    // Insert Default Categories
    final defaultCategories = [
      // Habits
      {'id': 'cat_h_1', 'feature': 'habit', 'name': 'Morning', 'icon': 'sun', 'color': '#FF9800'},
      {'id': 'cat_h_2', 'feature': 'habit', 'name': 'Afternoon', 'icon': 'cloud', 'color': '#2196F3'},
      {'id': 'cat_h_3', 'feature': 'habit', 'name': 'Evening', 'icon': 'moon', 'color': '#3F51B5'},
      
      // Todos
      {'id': 'cat_t_1', 'feature': 'todo', 'name': 'Work', 'icon': 'work', 'color': '#F44336'},
      {'id': 'cat_t_2', 'feature': 'todo', 'name': 'Personal', 'icon': 'home', 'color': '#4CAF50'},
      {'id': 'cat_t_3', 'feature': 'todo', 'name': 'Urgent', 'icon': 'fire', 'color': '#E91E63'},
      
      // Money Expense
      {'id': 'cat_me_1', 'feature': 'money_expense', 'name': 'Food', 'icon': 'food', 'color': '#FFC107'},
      {'id': 'cat_me_2', 'feature': 'money_expense', 'name': 'Transport', 'icon': 'car', 'color': '#00BCD4'},
      {'id': 'cat_me_3', 'feature': 'money_expense', 'name': 'Shopping', 'icon': 'cart', 'color': '#9C27B0'},
      
      // Money Income
      {'id': 'cat_mi_1', 'feature': 'money_income', 'name': 'Salary', 'icon': 'money', 'color': '#4CAF50'},
      {'id': 'cat_mi_2', 'feature': 'money_income', 'name': 'Bonus', 'icon': 'gift', 'color': '#8BC34A'},
    ];

    for (final cat in defaultCategories) {
      await db.insert('categories', {
        ...cat,
        'createdAt': DateTime.now().toIso8601String(),
      });
    }
  }

  Future<void> close() async {
    final db = await instance.database;
    db.close();
  }
}
