import 'dart:convert';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../models/finance_models.dart';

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
    final path = p.join(dbPath, 'mywallet.db');

    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE transactions (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            type TEXT NOT NULL,
            amount REAL NOT NULL,
            category TEXT NOT NULL,
            entity_name TEXT NOT NULL,
            date TEXT NOT NULL,
            notes TEXT NOT NULL DEFAULT ''
          )
        ''');

        await db.execute('''
          CREATE TABLE entities (
            name TEXT PRIMARY KEY COLLATE NOCASE,
            created_at TEXT NOT NULL
          )
        ''');

        await db.execute(
          'CREATE INDEX idx_transactions_date ON transactions(date)',
        );
        await db.execute(
          'CREATE INDEX idx_transactions_entity ON transactions(entity_name)',
        );
      },
    );
  }

  Future<void> _ensureEntitySaved(DatabaseExecutor db, String rawName) async {
    final name = rawName.trim();
    if (name.isEmpty) return;
    await db.insert(
      'entities',
      {
        'name': name,
        'created_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<int> insertTransaction(FinanceTransaction tx) async {
    final db = await database;
    final cleanName = tx.entityName.trim().isEmpty
        ? 'Sconosciuto'
        : tx.entityName.trim();
    final cleanTx = tx.copyWith(entityName: cleanName);
    await _ensureEntitySaved(db, cleanName);
    return db.insert('transactions', cleanTx.toMap());
  }

  Future<int> updateTransaction(FinanceTransaction tx) async {
    final db = await database;
    final cleanName = tx.entityName.trim().isEmpty
        ? 'Sconosciuto'
        : tx.entityName.trim();
    final cleanTx = tx.copyWith(entityName: cleanName);
    await _ensureEntitySaved(db, cleanName);
    return db.update(
      'transactions',
      cleanTx.toMap(),
      where: 'id = ?',
      whereArgs: [tx.id],
    );
  }

  Future<int> deleteTransaction(int id) async {
    final db = await database;
    return db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<FinanceTransaction>> getAllTransactions() async {
    final db = await database;
    final rows = await db.query('transactions', orderBy: 'date DESC, id DESC');
    return rows.map(FinanceTransaction.fromMap).toList();
  }

  Future<List<FinanceTransaction>> getTransactionsByEntity(
    String entityName,
  ) async {
    final db = await database;
    final rows = await db.query(
      'transactions',
      where: 'LOWER(entity_name) = LOWER(?)',
      whereArgs: [entityName.trim()],
      orderBy: 'date DESC, id DESC',
    );
    return rows.map(FinanceTransaction.fromMap).toList();
  }

  Future<List<String>> getSavedEntityNames() async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT DISTINCT name FROM (
        SELECT name FROM entities
        UNION
        SELECT entity_name AS name FROM transactions
      )
      ORDER BY LOWER(name) ASC
    ''');
    return rows
        .map((r) => (r['name'] as String?)?.trim() ?? '')
        .where((s) => s.isNotEmpty)
        .toList();
  }

  Future<List<EntitySummary>> getEntitySummaries() async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT
        entity_name,
        SUM(CASE WHEN type = 'income' THEN amount ELSE 0 END) AS total_income,
        SUM(CASE WHEN type = 'expense' THEN amount ELSE 0 END) AS total_expense,
        COUNT(*) AS tx_count,
        MAX(date) AS last_date
      FROM transactions
      GROUP BY LOWER(entity_name)
      ORDER BY last_date DESC
    ''');

    return rows.map((r) {
      return EntitySummary(
        name: (r['entity_name'] as String?) ?? 'Sconosciuto',
        totalIncome: ((r['total_income'] as num?) ?? 0).toDouble(),
        totalExpense: ((r['total_expense'] as num?) ?? 0).toDouble(),
        transactionCount: ((r['tx_count'] as num?) ?? 0).toInt(),
        lastDate: DateTime.parse(r['last_date'] as String),
      );
    }).toList();
  }

  Future<double> getTotalBalance() async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT
        SUM(CASE WHEN type = 'income' THEN amount ELSE -amount END) AS balance
      FROM transactions
    ''');
    if (rows.isEmpty || rows.first['balance'] == null) return 0.0;
    return (rows.first['balance'] as num).toDouble();
  }

  Future<String> exportToJson() async {
    final transactions = await getAllTransactions();
    final entities = await getSavedEntityNames();
    final payload = {
      'app': 'MyWallet',
      'version': 1,
      'exported_at': DateTime.now().toIso8601String(),
      'entities': entities,
      'transactions': transactions.map((t) {
        final map = t.toMap();
        map.remove('id');
        return map;
      }).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<int> importFromJson(
    String jsonString, {
    bool replaceExisting = false,
  }) async {
    final decoded = jsonDecode(jsonString);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Formato file di backup non valido.');
    }

    final rawTx = decoded['transactions'];
    if (rawTx is! List) {
      throw const FormatException('Nessuna transazione trovata nel backup.');
    }

    final rawEntities = decoded['entities'];
    final db = await database;
    int importedCount = 0;

    await db.transaction((txn) async {
      if (replaceExisting) {
        await txn.delete('transactions');
        await txn.delete('entities');
      }

      if (rawEntities is List) {
        for (final e in rawEntities) {
          if (e is String && e.trim().isNotEmpty) {
            await _ensureEntitySaved(txn, e);
          }
        }
      }

      for (final item in rawTx) {
        if (item is Map<String, dynamic>) {
          final tx = FinanceTransaction.fromMap(item);
          await _ensureEntitySaved(txn, tx.entityName);
          final map = tx.toMap()..remove('id');
          await txn.insert('transactions', map);
          importedCount++;
        }
      }
    });

    return importedCount;
  }
}
