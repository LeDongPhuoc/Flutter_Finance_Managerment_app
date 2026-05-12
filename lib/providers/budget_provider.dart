import 'package:flutter/foundation.dart' hide Category;
import '../data/models/budget_model.dart';
import '../data/models/category_model.dart';
import '../data/models/transaction_model.dart';
import '../data/database/app_database.dart';

class BudgetProvider extends ChangeNotifier {
  final AppDatabase _db = AppDatabase();

  List<Budget> _budgets = [];
  List<Category> _categories = [];
  bool _isLoading = false;

  List<Budget> get budgets => _budgets;
  List<Category> get categories => _categories;
  bool get isLoading => _isLoading;

  List<Budget> get activeBudgets => _budgets.where((b) => b.isActive).toList();
  List<Budget> get exceededBudgets => _budgets.where((b) => b.isExceeded).toList();
  List<Budget> get warningBudgets => _budgets.where((b) => b.isWarning).toList();

  Future<void> loadBudgets() async {
    _isLoading = true;
    notifyListeners();
    try {
      _budgets = await _db.getBudgets();
      _categories = await _db.getCategories();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addBudget(Budget b) async {
    await _db.insertBudget(b);
    await loadBudgets();
  }

  Future<void> updateBudget(Budget b) async {
    await _db.updateBudget(b);
    await loadBudgets();
  }

  Future<void> deleteBudget(String id) async {
    await _db.deleteBudget(id);
    await loadBudgets();
  }

  Future<void> refreshBudgetSpending() async {
    for (final budget in _budgets.where((b) => b.isActive)) {
      final spent = await _db.getTotalByType(
        TransactionType.expense,
        startDate: budget.startDate,
        endDate: budget.endDate,
      );
      await _db.updateBudgetSpent(budget.categoryId, spent);
    }
    await loadBudgets();
  }

  Category? getCategoryById(String id) {
    try { return _categories.firstWhere((c) => c.id == id); }
    catch (_) { return null; }
  }

  double get totalBudgetLimit => _budgets.fold(0.0, (sum, b) => sum + b.limit);
  double get totalBudgetSpent => _budgets.fold(0.0, (sum, b) => sum + b.spent);
}
