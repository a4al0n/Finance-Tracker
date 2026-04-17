// lib/services/database_service.dart
import 'package:sqflite/sqflite.dart' as sqflite;
import 'package:path/path.dart';
import '../models/models.dart';

class DatabaseService {
  static sqflite.Database? _db;

  static Future<sqflite.Database> get database async {
    _db ??= await _initDb();
    return _db!;
  }

  static Future<sqflite.Database> _initDb() async {
    final path = join(await sqflite.getDatabasesPath(), 'finance_tracker.db');
    return sqflite.openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE transactions (
            id TEXT PRIMARY KEY, title TEXT, amount REAL, type INTEGER,
            category INTEGER, date INTEGER, note TEXT,
            receiptImagePath TEXT, groupId TEXT, receiptItems TEXT
          )
        ''');
        await db.execute('''
          CREATE TABLE groups (
            id TEXT PRIMARY KEY, name TEXT, emoji TEXT,
            createdAt INTEGER, isActive INTEGER
          )
        ''');
        await db.execute('''
          CREATE TABLE group_members (
            id TEXT PRIMARY KEY, groupId TEXT, name TEXT,
            paid REAL, owes REAL
          )
        ''');
        await db.execute('''
          CREATE TABLE group_expenses (
            id TEXT PRIMARY KEY, groupId TEXT, description TEXT,
            totalAmount REAL, paidById TEXT, splitBetween TEXT,
            date INTEGER, category INTEGER
          )
        ''');
        await db.execute('''
          CREATE TABLE budgets (
            id TEXT PRIMARY KEY, category INTEGER, "limit" REAL, month INTEGER
          )
        ''');
      },
    );
  }

  // Transactions
  static Future<void> insertTransaction(Transaction t) async {
    final db = await database;
    await db.insert('transactions', t.toMap(),
        conflictAlgorithm: sqflite.ConflictAlgorithm.replace);
  }

  static Future<List<Transaction>> getTransactions({
    DateTime? from,
    DateTime? to,
    TransactionType? type,
    ExpenseCategory? category,
  }) async {
    final db = await database;
    String where = '';
    List<dynamic> args = [];

    if (from != null) {
      where += (where.isEmpty ? '' : ' AND ') + 'date >= ?';
      args.add(from.millisecondsSinceEpoch);
    }
    if (to != null) {
      where += (where.isEmpty ? '' : ' AND ') + 'date <= ?';
      args.add(to.millisecondsSinceEpoch);
    }
    if (type != null) {
      where += (where.isEmpty ? '' : ' AND ') + 'type = ?';
      args.add(type.index);
    }
    if (category != null) {
      where += (where.isEmpty ? '' : ' AND ') + 'category = ?';
      args.add(category.index);
    }

    final maps = await db.query('transactions',
        where: where.isEmpty ? null : where,
        whereArgs: args.isEmpty ? null : args,
        orderBy: 'date DESC');
    return maps.map(Transaction.fromMap).toList();
  }

  static Future<void> deleteTransaction(String id) async {
    final db = await database;
    await db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  static Future<void> updateTransaction(Transaction t) async {
    final db = await database;
    await db.update('transactions', t.toMap(),
        where: 'id = ?', whereArgs: [t.id]);
  }

  // Groups
  static Future<void> saveGroup(TripGroup group) async {
    final db = await database;
    await db.insert('groups', {
      'id': group.id,
      'name': group.name,
      'emoji': group.emoji,
      'createdAt': group.createdAt.millisecondsSinceEpoch,
      'isActive': group.isActive ? 1 : 0,
    }, conflictAlgorithm: sqflite.ConflictAlgorithm.replace);

    for (final m in group.members) {
      await db.insert('group_members', {
        ...m.toMap(),
        'groupId': group.id,
      }, conflictAlgorithm: sqflite.ConflictAlgorithm.replace);
    }

    for (final e in group.expenses) {
      await db.insert('group_expenses', e.toMap(),
          conflictAlgorithm: sqflite.ConflictAlgorithm.replace);
    }
  }

  static Future<List<TripGroup>> getGroups() async {
    final db = await database;
    final groupMaps = await db.query('groups', orderBy: 'createdAt DESC');
    final groups = <TripGroup>[];

    for (final gMap in groupMaps) {
      final memberMaps = await db.query('group_members',
          where: 'groupId = ?', whereArgs: [gMap['id']]);
      final expenseMaps = await db.query('group_expenses',
          where: 'groupId = ?', whereArgs: [gMap['id']]);

      groups.add(TripGroup(
        id: gMap['id'] as String,
        name: gMap['name'] as String,
        emoji: gMap['emoji'] as String,
        createdAt:
        DateTime.fromMillisecondsSinceEpoch(gMap['createdAt'] as int),
        isActive: (gMap['isActive'] as int) == 1,
        members: memberMaps.map(GroupMember.fromMap).toList(),
        expenses: expenseMaps.map(GroupExpense.fromMap).toList(),
      ));
    }
    return groups;
  }

  static Future<void> deleteGroup(String id) async {
    final db = await database;
    await db.delete('groups', where: 'id = ?', whereArgs: [id]);
    await db.delete('group_members', where: 'groupId = ?', whereArgs: [id]);
    await db.delete('group_expenses', where: 'groupId = ?', whereArgs: [id]);
  }

  // Budgets
  static Future<void> saveBudget(Budget b) async {
    final db = await database;
    await db.insert('budgets', b.toMap(),
        conflictAlgorithm: sqflite.ConflictAlgorithm.replace);
  }

  static Future<List<Budget>> getBudgets(DateTime month) async {
    final db = await database;
    final start = DateTime(month.year, month.month, 1);
    final end = DateTime(month.year, month.month + 1, 0);
    final maps = await db.query('budgets',
        where: 'month >= ? AND month <= ?',
        whereArgs: [
          start.millisecondsSinceEpoch,
          end.millisecondsSinceEpoch,
        ]);
    return maps.map(Budget.fromMap).toList();
  }

  static Future<void> deleteBudget(String id) async {
    final db = await database;
    await db.delete('budgets', where: 'id = ?', whereArgs: [id]);
  }
}