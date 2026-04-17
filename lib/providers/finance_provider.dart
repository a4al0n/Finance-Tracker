// lib/providers/finance_provider.dart
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/models.dart';
import '../services/database_service.dart';

class FinanceProvider extends ChangeNotifier {
  List<Transaction> _transactions = [];
  List<TripGroup> _groups = [];
  List<Budget> _budgets = [];
  bool _isLoading = false;
  DateTime _selectedMonth = DateTime.now();

  static const _uuid = Uuid();

  List<Transaction> get transactions => _transactions;
  List<TripGroup> get groups => _groups;
  List<Budget> get budgets => _budgets;
  bool get isLoading => _isLoading;
  DateTime get selectedMonth => _selectedMonth;

  List<Transaction> get monthTransactions => _transactions.where((t) {
    return t.date.year == _selectedMonth.year &&
        t.date.month == _selectedMonth.month;
  }).toList();

  double get totalIncome => monthTransactions
      .where((t) => t.type == TransactionType.income)
      .fold(0, (s, t) => s + t.amount);

  double get totalExpenses => monthTransactions
      .where((t) => t.type == TransactionType.expense)
      .fold(0, (s, t) => s + t.amount);

  double get balance => totalIncome - totalExpenses;

  Map<ExpenseCategory, double> get expensesByCategory {
    final map = <ExpenseCategory, double>{};
    for (final t in monthTransactions.where((t) => t.type == TransactionType.expense)) {
      map[t.category] = (map[t.category] ?? 0) + t.amount;
    }
    return map;
  }

  List<Transaction> get recentTransactions =>
      _transactions.take(10).toList();

  Future<void> loadData() async {
    _isLoading = true;
    notifyListeners();
    try {
      _transactions = await DatabaseService.getTransactions();
      _groups = await DatabaseService.getGroups();
      _budgets = await DatabaseService.getBudgets(_selectedMonth);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setMonth(DateTime month) {
    _selectedMonth = month;
    loadData();
  }

  Future<void> addTransaction({
    required String title,
    required double amount,
    required TransactionType type,
    required ExpenseCategory category,
    required DateTime date,
    String? note,
    String? receiptImagePath,
    String? groupId,
    List<String>? receiptItems,
  }) async {
    final t = Transaction(
      id: _uuid.v4(),
      title: title,
      amount: amount,
      type: type,
      category: category,
      date: date,
      note: note,
      receiptImagePath: receiptImagePath,
      groupId: groupId,
      receiptItems: receiptItems,
    );
    await DatabaseService.insertTransaction(t);
    _transactions.insert(0, t);
    notifyListeners();
  }

  Future<void> deleteTransaction(String id) async {
    await DatabaseService.deleteTransaction(id);
    _transactions.removeWhere((t) => t.id == id);
    notifyListeners();
  }

  Future<void> updateTransaction(Transaction t) async {
    await DatabaseService.updateTransaction(t);
    final idx = _transactions.indexWhere((x) => x.id == t.id);
    if (idx != -1) _transactions[idx] = t;
    notifyListeners();
  }

  // Groups
  Future<TripGroup> createGroup({
    required String name,
    required String emoji,
    required List<String> memberNames,
  }) async {
    final group = TripGroup(
      id: _uuid.v4(),
      name: name,
      emoji: emoji,
      members: memberNames.map((n) => GroupMember(
        id: _uuid.v4(),
        name: n,
      )).toList(),
      expenses: [],
      createdAt: DateTime.now(),
    );
    await DatabaseService.saveGroup(group);
    _groups.insert(0, group);
    notifyListeners();
    return group;
  }

  Future<void> addGroupExpense({
    required TripGroup group,
    required String description,
    required double amount,
    required String paidById,
    required List<String> splitBetween,
    required ExpenseCategory category,
  }) async {
    final expense = GroupExpense(
      id: _uuid.v4(),
      groupId: group.id,
      description: description,
      totalAmount: amount,
      paidById: paidById,
      splitBetween: splitBetween,
      date: DateTime.now(),
      category: category,
    );
    group.expenses.add(expense);
    await DatabaseService.saveGroup(group);
    notifyListeners();
  }

  Future<void> deleteGroup(String id) async {
    await DatabaseService.deleteGroup(id);
    _groups.removeWhere((g) => g.id == id);
    notifyListeners();
  }

  // Budgets
  Future<void> setBudget({
    required ExpenseCategory category,
    required double limit,
  }) async {
    final existing = _budgets.where((b) => b.category == category).firstOrNull;
    if (existing != null) {
      await DatabaseService.deleteBudget(existing.id);
      _budgets.remove(existing);
    }
    final budget = Budget(
      id: _uuid.v4(),
      category: category,
      limit: limit,
      month: DateTime(_selectedMonth.year, _selectedMonth.month, 1),
    );
    await DatabaseService.saveBudget(budget);
    _budgets.add(budget);
    notifyListeners();
  }

  double getBudgetProgress(ExpenseCategory category) {
    final budget = _budgets.where((b) => b.category == category).firstOrNull;
    if (budget == null) return 0;
    final spent = expensesByCategory[category] ?? 0;
    return (spent / budget.limit).clamp(0, 1);
  }

  double? getBudgetLimit(ExpenseCategory category) {
    return _budgets.where((b) => b.category == category).firstOrNull?.limit;
  }

  // Statistics
  List<MapEntry<DateTime, double>> getDailyExpenses({int days = 30}) {
    final now = DateTime.now();
    final result = <MapEntry<DateTime, double>>[];
    for (int i = days - 1; i >= 0; i--) {
      final day = DateTime(now.year, now.month, now.day - i);
      final amount = _transactions
          .where((t) =>
      t.type == TransactionType.expense &&
          t.date.year == day.year &&
          t.date.month == day.month &&
          t.date.day == day.day)
          .fold<double>(0, (s, t) => s + t.amount);
      result.add(MapEntry(day, amount));
    }
    return result;
  }

  List<MapEntry<DateTime, double>> getMonthlyTrend({int months = 6}) {
    final now = DateTime.now();
    final result = <MapEntry<DateTime, double>>[];
    for (int i = months - 1; i >= 0; i--) {
      final month = DateTime(now.year, now.month - i, 1);
      final amount = _transactions
          .where((t) =>
      t.type == TransactionType.expense &&
          t.date.year == month.year &&
          t.date.month == month.month)
          .fold<double>(0, (s, t) => s + t.amount);
      result.add(MapEntry(month, amount));
    }
    return result;
  }
}