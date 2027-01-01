import 'dart:io';
import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'models/workout_session.dart';
import 'models/workout_day.dart';

class ProgressPhoto {
  final int? id;
  final String path;
  final DateTime date;

  const ProgressPhoto({this.id, required this.path, required this.date});

  Map<String, Object?> toMap() => {
    'path': path,
    'created_at': date.toIso8601String(),
  };

  factory ProgressPhoto.fromMap(Map<String, Object?> map) {
    return ProgressPhoto(
      id: map['id'] as int?,
      path: map['path'] as String,
      date: DateTime.parse(map['created_at'] as String),
    );
  }

  String get dateLabel => date.toString().substring(0, 16);
}

class PersistedCoachMessage {
  final int id;
  final String sender;
  final String text;

  const PersistedCoachMessage({
    required this.id,
    required this.sender,
    required this.text,
  });

  factory PersistedCoachMessage.fromMap(Map<String, Object?> map) {
    return PersistedCoachMessage(
      id: map['id'] as int,
      sender: map['sender'] as String,
      text: map['text'] as String,
    );
  }
}

class PhotoDb {
  static Database? _db;

  static Future<Database> get database async {
    return _db ??= await openDatabase(
      p.join(await getDatabasesPath(), 'liftiq.db'),
      version: 4,
      onCreate: (db, version) async {
        await db.execute(
          'CREATE TABLE progress_photos('
          'id INTEGER PRIMARY KEY AUTOINCREMENT, '
          'path TEXT NOT NULL, '
          'created_at TEXT NOT NULL)',
        );
        await _createCoachChatTable(db);
        await _createWorkoutHistoryTable(db);
        await _createWorkoutPlansTable(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createCoachChatTable(db);
        }
        if (oldVersion < 3) {
          await _createWorkoutHistoryTable(db);
        }
        if (oldVersion < 4) {
          await _createWorkoutPlansTable(db);
        }
      },
      onOpen: (db) async {
        await db.execute(
          'CREATE TABLE IF NOT EXISTS progress_photos('
          'id INTEGER PRIMARY KEY AUTOINCREMENT, '
          'path TEXT NOT NULL, '
          'created_at TEXT NOT NULL)',
        );
        await _createCoachChatTable(db);
        await _createWorkoutHistoryTable(db);
        await _createWorkoutPlansTable(db);
      },
    );
  }

  static Future<void> _createWorkoutPlansTable(Database db) async {
    await db.execute(
      'CREATE TABLE IF NOT EXISTS workout_plans('
      'id INTEGER PRIMARY KEY CHECK(id = 1), '
      'plans_json TEXT NOT NULL)',
    );
  }

  static Future<void> saveWorkoutPlans(List<WorkoutDay> plans) async {
    final db = await database;
    await db.insert('workout_plans', {
      'id': 1,
      'plans_json': jsonEncode(
        plans.map((workout) => workout.toMap()).toList(),
      ),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Future<List<WorkoutDay>?> workoutPlans() async {
    final db = await database;
    final rows = await db.query(
      'workout_plans',
      where: 'id = ?',
      whereArgs: [1],
      limit: 1,
    );
    if (rows.isEmpty) return null;

    final decoded = jsonDecode(rows.first['plans_json'] as String) as List;
    return decoded
        .map(
          (plan) => WorkoutDay.fromMap(Map<String, Object?>.from(plan as Map)),
        )
        .toList(growable: false);
  }

  static Future<void> _createWorkoutHistoryTable(Database db) async {
    await db.execute(
      'CREATE TABLE IF NOT EXISTS workout_history('
      'id INTEGER PRIMARY KEY AUTOINCREMENT, '
      'workout_name TEXT NOT NULL, '
      'completed_at TEXT NOT NULL, '
      'session_json TEXT NOT NULL)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS workout_history_completed_at '
      'ON workout_history(completed_at DESC)',
    );
  }

  static Future<void> saveWorkoutSession(WorkoutSession session) async {
    final db = await database;
    await db.insert('workout_history', {
      'workout_name': session.workoutName,
      'completed_at': session.completedAt.toIso8601String(),
      'session_json': jsonEncode(session.toMap()),
    });
  }

  static Future<List<WorkoutSession>> workoutHistory() async {
    final db = await database;
    final rows = await db.query(
      'workout_history',
      orderBy: 'completed_at DESC, id DESC',
    );
    return rows
        .map(
          (row) => WorkoutSession.fromMap(
            Map<String, Object?>.from(
              jsonDecode(row['session_json'] as String) as Map,
            ),
          ),
        )
        .toList(growable: false);
  }

  static Future<void> clearWorkoutHistoryForName(String workoutName) async {
    final db = await database;
    await db.delete(
      'workout_history',
      where: 'workout_name = ?',
      whereArgs: [workoutName],
    );
  }

  static Future<void> _createCoachChatTable(Database db) async {
    await db.execute(
      'CREATE TABLE IF NOT EXISTS coach_chat_messages('
      'id INTEGER PRIMARY KEY AUTOINCREMENT, '
      'user_id TEXT NOT NULL, '
      'sender TEXT NOT NULL CHECK(sender IN (\'user\', \'assistant\')), '
      'text TEXT NOT NULL, '
      'created_at TEXT NOT NULL)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS coach_chat_messages_user_order '
      'ON coach_chat_messages(user_id, id)',
    );
  }

  static Future<void> insert(ProgressPhoto photo) async {
    final db = await database;
    await db.insert('progress_photos', photo.toMap());
  }

  static Future<List<ProgressPhoto>> all() async {
    final db = await database;
    final rows = await db.query('progress_photos', orderBy: 'created_at DESC');
    return rows.map(ProgressPhoto.fromMap).toList();
  }

  static Future<List<PersistedCoachMessage>> coachMessagesForUser(
    String userId,
  ) async {
    if (userId.isEmpty) {
      throw ArgumentError.value(userId, 'userId', 'User ID cannot be empty');
    }

    final db = await database;
    final rows = await db.query(
      'coach_chat_messages',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'id ASC',
    );
    return rows.map(PersistedCoachMessage.fromMap).toList(growable: false);
  }

  static Future<void> saveCoachMessage({
    required String userId,
    required String sender,
    required String text,
  }) async {
    if (userId.isEmpty) {
      throw ArgumentError.value(userId, 'userId', 'User ID cannot be empty');
    }
    if (sender != 'user' && sender != 'assistant') {
      throw ArgumentError.value(
        sender,
        'sender',
        'Sender must be user or assistant',
      );
    }
    if (text.isEmpty) {
      throw ArgumentError.value(text, 'text', 'Message cannot be empty');
    }

    final db = await database;
    await db.insert('coach_chat_messages', {
      'user_id': userId,
      'sender': sender,
      'text': text,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  static Future<void> clearCoachMessagesForUser(String userId) async {
    if (userId.isEmpty) {
      throw ArgumentError.value(userId, 'userId', 'User ID cannot be empty');
    }

    final db = await database;
    await db.delete(
      'coach_chat_messages',
      where: 'user_id = ?',
      whereArgs: [userId],
    );
  }

  static Future<void> delete(ProgressPhoto photo) async {
    final id = photo.id;
    if (id == null) {
      throw ArgumentError.value(photo, 'photo', 'Photo must have an ID');
    }

    final db = await database;
    await db.delete('progress_photos', where: 'id = ?', whereArgs: [id]);

    if (!photo.path.startsWith('http')) {
      final file = File(photo.path);
      if (await file.exists()) {
        await file.delete();
      }
    }
  }
}

// Placeholder only: this currently keeps the photo on the device.
// Connect Supabase Storage or Firebase Storage here later if required.
Future<String> uploadToCloud(File file) async {
  return file.path;
}
