import 'package:sqflite/sqflite.dart' hide Transaction;
import 'package:path/path.dart';
import '../models/transaction_model.dart';
import '../models/category_model.dart';
import '../models/account_model.dart';
import '../models/budget_model.dart';

class AppDatabase {
  static final AppDatabase _instance = AppDatabase._internal();
  factory AppDatabase() => _instance;
  AppDatabase._internal();

  static Database? _database;

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'finance_app.db');

    return openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // Bảng giao dịch
    await db.execute('''
      CREATE TABLE transactions (
        id TEXT PRIMARY KEY,
        type TEXT NOT NULL,
        amount REAL NOT NULL,
        categoryId TEXT NOT NULL,
        accountId TEXT NOT NULL,
        toAccountId TEXT,
        note TEXT,
        date TEXT NOT NULL,
        isRecurring INTEGER DEFAULT 0,
        recurringInterval TEXT,
        receiptImagePath TEXT,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL
      )
    ''');

    // Bảng danh mục
    await db.execute('''
      CREATE TABLE categories (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        icon TEXT NOT NULL,
        color INTEGER NOT NULL,
        isIncome INTEGER NOT NULL,
        isDefault INTEGER DEFAULT 0,
        createdAt TEXT NOT NULL
      )
    ''');

    // Bảng tài khoản
    await db.execute('''
      CREATE TABLE accounts (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        balance REAL NOT NULL,
        color INTEGER NOT NULL,
        icon TEXT NOT NULL,
        isDefault INTEGER DEFAULT 0,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL
      )
    ''');

    // Bảng ngân sách
    await db.execute('''
      CREATE TABLE budgets (
        id TEXT PRIMARY KEY,
        categoryId TEXT NOT NULL,
        limit REAL NOT NULL,
        spent REAL DEFAULT 0,
        period TEXT NOT NULL,
        startDate TEXT NOT NULL,
        endDate TEXT NOT NULL,
        isActive INTEGER DEFAULT 1,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL
      )
    ''');

    // Seeding dữ liệu mặc định
    await _seedDefaultData(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Xử lý nâng cấp database khi cần
  }

  Future<void> _seedDefaultData(Database db) async {
    // Tạo tài khoản mặc định
    final defaultAccount = Account(
      id: 'acc_default',
      name: 'Ví tiền mặt',
      type: AccountType.cash,
      balance: 0,
      color: 0xFF1A6B3C,
      icon: '${57490}', // wallet icon
      isDefault: true,
    );
    await db.insert('accounts', defaultAccount.toMap());

    // Tạo tài khoản ngân hàng mẫu
    final bankAccount = Account(
      id: 'acc_bank',
      name: 'Tài khoản ngân hàng',
      type: AccountType.bank,
      balance: 0,
      color: 0xFF29B6F6,
      icon: '${57481}',
      isDefault: false,
    );
    await db.insert('accounts', bankAccount.toMap());

    // Tạo danh mục mặc định
    for (final category in DefaultCategories.all) {
      await db.insert('categories', category.toMap());
    }
  }

  // ── CRUD Transactions ────────────────────────────────────────
  Future<List<Transaction>> getTransactions({
    DateTime? startDate,
    DateTime? endDate,
    String? categoryId,
    String? accountId,
    TransactionType? type,
  }) async {
    final db = await database;
    String where = '';
    List<dynamic> whereArgs = [];

    if (startDate != null) {
      where += (where.isEmpty ? '' : ' AND ') + 'date >= ?';
      whereArgs.add(startDate.toIso8601String());
    }
    if (endDate != null) {
      where += (where.isEmpty ? '' : ' AND ') + 'date <= ?';
      whereArgs.add(endDate.toIso8601String());
    }
    if (categoryId != null) {
      where += (where.isEmpty ? '' : ' AND ') + 'categoryId = ?';
      whereArgs.add(categoryId);
    }
    if (accountId != null) {
      where += (where.isEmpty ? '' : ' AND ') + 'accountId = ?';
      whereArgs.add(accountId);
    }
    if (type != null) {
      where += (where.isEmpty ? '' : ' AND ') + 'type = ?';
      whereArgs.add(type.name);
    }

    final maps = await db.query(
      'transactions',
      where: where.isEmpty ? null : where,
      whereArgs: whereArgs.isEmpty ? null : whereArgs,
      orderBy: 'date DESC',
    );
    return maps.map(Transaction.fromMap).toList();
  }

  Future<void> insertTransaction(Transaction t) async {
    final db = await database;
    await db.insert('transactions', t.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> updateTransaction(Transaction t) async {
    final db = await database;
    await db.update('transactions', t.toMap(), where: 'id = ?', whereArgs: [t.id]);
  }

  Future<void> deleteTransaction(String id) async {
    final db = await database;
    await db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  // ── CRUD Categories ──────────────────────────────────────────
  Future<List<Category>> getCategories({bool? isIncome}) async {
    final db = await database;
    final maps = await db.query(
      'categories',
      where: isIncome != null ? 'isIncome = ?' : null,
      whereArgs: isIncome != null ? [isIncome ? 1 : 0] : null,
    );
    return maps.map(Category.fromMap).toList();
  }

  Future<void> insertCategory(Category c) async {
    final db = await database;
    await db.insert('categories', c.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> updateCategory(Category c) async {
    final db = await database;
    await db.update('categories', c.toMap(), where: 'id = ?', whereArgs: [c.id]);
  }

  Future<void> deleteCategory(String id) async {
    final db = await database;
    await db.delete('categories', where: 'id = ?', whereArgs: [id]);
  }

  // ── CRUD Accounts ────────────────────────────────────────────
  Future<List<Account>> getAccounts() async {
    final db = await database;
    final maps = await db.query('accounts', orderBy: 'isDefault DESC, createdAt ASC');
    return maps.map(Account.fromMap).toList();
  }

  Future<void> insertAccount(Account a) async {
    final db = await database;
    await db.insert('accounts', a.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> updateAccount(Account a) async {
    final db = await database;
    await db.update('accounts', a.toMap(), where: 'id = ?', whereArgs: [a.id]);
  }

  Future<void> deleteAccount(String id) async {
    final db = await database;
    await db.delete('accounts', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> updateAccountBalance(String id, double newBalance) async {
    final db = await database;
    await db.update(
      'accounts',
      {'balance': newBalance, 'updatedAt': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ── CRUD Budgets ─────────────────────────────────────────────
  Future<List<Budget>> getBudgets({bool? isActive}) async {
    final db = await database;
    final maps = await db.query(
      'budgets',
      where: isActive != null ? 'isActive = ?' : null,
      whereArgs: isActive != null ? [isActive ? 1 : 0] : null,
    );
    return maps.map(Budget.fromMap).toList();
  }

  Future<void> insertBudget(Budget b) async {
    final db = await database;
    await db.insert('budgets', b.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> updateBudget(Budget b) async {
    final db = await database;
    await db.update('budgets', b.toMap(), where: 'id = ?', whereArgs: [b.id]);
  }

  Future<void> deleteBudget(String id) async {
    final db = await database;
    await db.delete('budgets', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> updateBudgetSpent(String categoryId, double spent) async {
    final db = await database;
    await db.update(
      'budgets',
      {'spent': spent, 'updatedAt': DateTime.now().toIso8601String()},
      where: 'categoryId = ? AND isActive = 1',
      whereArgs: [categoryId],
    );
  }

  // ── Aggregates ───────────────────────────────────────────────
  Future<double> getTotalByType(TransactionType type, {DateTime? startDate, DateTime? endDate}) async {
    final db = await database;
    String where = 'type = ?';
    List<dynamic> whereArgs = [type.name];

    if (startDate != null) {
      where += ' AND date >= ?';
      whereArgs.add(startDate.toIso8601String());
    }
    if (endDate != null) {
      where += ' AND date <= ?';
      whereArgs.add(endDate.toIso8601String());
    }

    final result = await db.rawQuery(
      'SELECT SUM(amount) as total FROM transactions WHERE $where',
      whereArgs,
    );
    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  Future<Map<String, double>> getExpenseByCategory({DateTime? startDate, DateTime? endDate}) async {
    final db = await database;
    String where = "type = 'expense'";
    List<dynamic> whereArgs = [];

    if (startDate != null) {
      where += ' AND date >= ?';
      whereArgs.add(startDate.toIso8601String());
    }
    if (endDate != null) {
      where += ' AND date <= ?';
      whereArgs.add(endDate.toIso8601String());
    }

    final result = await db.rawQuery(
      'SELECT categoryId, SUM(amount) as total FROM transactions WHERE $where GROUP BY categoryId',
      whereArgs,
    );

    return {for (var row in result) row['categoryId'] as String: (row['total'] as num).toDouble()};
  }
}
