import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class LocalDatabase {
  static final LocalDatabase instance = LocalDatabase._init();
  static Database? _database;

  LocalDatabase._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('chat_database.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 2, // Upgraded for is_read
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
    );
  }

  Future _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db
          .execute('ALTER TABLE messages ADD COLUMN is_read INTEGER DEFAULT 0');
    }
  }

  Future _createDB(Database db, int version) async {
    const idType = 'TEXT PRIMARY KEY';
    const textType = 'TEXT NOT NULL';
    const textNullable = 'TEXT';
    const intType = 'INTEGER DEFAULT 0';

    await db.execute('''
CREATE TABLE messages (
  id $idType,
  sender_id $textType,
  receiver_id $textType,
  content $textType,
  message_type $textType,
  created_at $textType,
  local_file_path $textNullable,
  is_read $intType
)
''');
  }

  Future<void> insertMessage(Map<String, dynamic> message) async {
    final db = await instance.database;
    await db.insert(
      'messages',
      message,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateMessageLocalPath(String id, String path) async {
    final db = await instance.database;
    await db.update(
      'messages',
      {'local_file_path': path},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> updateMessageReadStatus(String id, bool isRead) async {
    final db = await instance.database;
    await db.update(
      'messages',
      {'is_read': isRead ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<Map<String, dynamic>>> getMessages(
      String currentUserId, String friendId) async {
    final db = await instance.database;
    final result = await db.query(
      'messages',
      where:
          '(sender_id = ? AND receiver_id = ?) OR (sender_id = ? AND receiver_id = ?)',
      whereArgs: [currentUserId, friendId, friendId, currentUserId],
      orderBy: 'created_at ASC',
    );
    return result;
  }

  Future<void> deleteChatHistory(String currentUserId, String friendId) async {
    final db = await instance.database;
    await db.delete(
      'messages',
      where:
          '(sender_id = ? AND receiver_id = ?) OR (sender_id = ? AND receiver_id = ?)',
      whereArgs: [currentUserId, friendId, friendId, currentUserId],
    );
  }

  Future<Map<String, dynamic>?> getLastMessage(
      String currentUserId, String friendId) async {
    final db = await instance.database;
    final result = await db.query(
      'messages',
      where:
          '(sender_id = ? AND receiver_id = ?) OR (sender_id = ? AND receiver_id = ?)',
      whereArgs: [currentUserId, friendId, friendId, currentUserId],
      orderBy: 'created_at DESC',
      limit: 1,
    );
    if (result.isNotEmpty) {
      return result.first;
    }
    return null;
  }

  Future<void> deleteSingleMessage(String messageId) async {
    final db = await instance.database;
    await db.delete(
      'messages',
      where: 'id = ?',
      whereArgs: [messageId],
    );
  }
}
