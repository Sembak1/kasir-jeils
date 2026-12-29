import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/menu_item.dart';
import '../models/transaction_record.dart';

class DatabaseService {
  DatabaseService._();
  static final DatabaseService instance = DatabaseService._();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, 'kasir_jeils.db');

    return openDatabase(
      fullPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE menus (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            price INTEGER NOT NULL,
            category TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE transactions (
            id TEXT PRIMARY KEY,
            tx_number TEXT NOT NULL,
            date TEXT NOT NULL,
            time TEXT NOT NULL,
            method TEXT NOT NULL,
            note TEXT NOT NULL DEFAULT '',
            total INTEGER NOT NULL,
            paid INTEGER NOT NULL,
            change_amount INTEGER NOT NULL,
            total_items INTEGER NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE transaction_items (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            transaction_id TEXT NOT NULL,
            menu_id TEXT NOT NULL,
            name TEXT NOT NULL,
            price INTEGER NOT NULL,
            qty INTEGER NOT NULL,
            FOREIGN KEY (transaction_id) REFERENCES transactions (id) ON DELETE CASCADE
          )
        ''');

        final batch = db.batch();
        for (final menu in kDefaultMenus) {
          batch.insert('menus', menu.toMap());
        }
        await batch.commit(noResult: true);
      },
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
    );
  }

  Future<List<MenuItemModel>> getMenus() async {
    final db = await database;
    final rows = await db.query('menus', orderBy: 'rowid ASC');
    return rows.map(MenuItemModel.fromMap).toList();
  }

  Future<void> upsertMenu(MenuItemModel menu) async {
    final db = await database;
    await db.insert(
      'menus',
      menu.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteMenu(String id) async {
    final db = await database;
    await db.delete('menus', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> restoreDefaultMenus() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('menus');
      for (final menu in kDefaultMenus) {
        await txn.insert('menus', menu.toMap());
      }
    });
  }

  Future<String> generateNextTxNumber(String dateString) async {
    final db = await database;
    final rows = await db.query(
      'transactions',
      columns: ['tx_number'],
      where: 'date = ?',
      whereArgs: [dateString],
    );
    var maxNum = 0;
    final regex = RegExp(r'JL-(\d+)$');
    for (final row in rows) {
      final raw = row['tx_number'] as String?;
      if (raw == null) continue;
      final match = regex.firstMatch(raw);
      if (match != null) {
        final numVal = int.tryParse(match.group(1)!) ?? 0;
        if (numVal > maxNum) maxNum = numVal;
      }
    }
    return 'JL-${(maxNum + 1).toString().padLeft(3, '0')}';
  }

  Future<void> insertTransaction(TransactionRecord record) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.insert('transactions', record.toMap());
      for (final item in record.items) {
        await txn.insert('transaction_items', item.toMap());
      }
    });
  }

  Future<List<TransactionRecord>> getTransactionsByDate(String dateString) async {
    final db = await database;
    final txRows = await db.query(
      'transactions',
      where: 'date = ?',
      whereArgs: [dateString],
      orderBy: 'tx_number DESC',
    );
    if (txRows.isEmpty) return [];

    final ids = txRows.map((r) => r['id'] as String).toList();
    final placeholders = List.filled(ids.length, '?').join(',');
    final itemRows = await db.query(
      'transaction_items',
      where: 'transaction_id IN ($placeholders)',
      whereArgs: ids,
      orderBy: 'id ASC',
    );

    final itemsByTx = <String, List<TransactionItemRecord>>{};
    for (final row in itemRows) {
      final item = TransactionItemRecord.fromMap(row);
      itemsByTx.putIfAbsent(item.transactionId, () => []).add(item);
    }

    return txRows.map((row) {
      final id = row['id'] as String;
      return TransactionRecord.fromMap(row, itemsByTx[id] ?? const []);
    }).toList();
  }

  Future<void> deleteTransaction(String id) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete(
        'transaction_items',
        where: 'transaction_id = ?',
        whereArgs: [id],
      );
      await txn.delete('transactions', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<int> deleteTransactionsByDate(String dateString) async {
    final db = await database;
    return db.transaction((txn) async {
      final rows = await txn.query(
        'transactions',
        columns: ['id'],
        where: 'date = ?',
        whereArgs: [dateString],
      );
      if (rows.isEmpty) return 0;
      final ids = rows.map((r) => r['id'] as String).toList();
      final placeholders = List.filled(ids.length, '?').join(',');
      await txn.delete(
        'transaction_items',
        where: 'transaction_id IN ($placeholders)',
        whereArgs: ids,
      );
      return txn.delete(
        'transactions',
        where: 'date = ?',
        whereArgs: [dateString],
      );
    });
  }
}
