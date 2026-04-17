import 'package:flutter/material.dart';

enum TransactionType { income, expense }

enum ExpenseCategory {
  food,
  transport,
  shopping,
  entertainment,
  health,
  utilities,
  travel,
  other,
}

extension ExpenseCategoryExt on ExpenseCategory {
  String get label {
    switch (this) {
      case ExpenseCategory.food: return 'Еда';
      case ExpenseCategory.transport: return 'Транспорт';
      case ExpenseCategory.shopping: return 'Покупки';
      case ExpenseCategory.entertainment: return 'Развлечения';
      case ExpenseCategory.health: return 'Здоровье';
      case ExpenseCategory.utilities: return 'Коммунальные';
      case ExpenseCategory.travel: return 'Путешествия';
      case ExpenseCategory.other: return 'Другое';
    }
  }

  IconData get icon {
    switch (this) {
      case ExpenseCategory.food: return Icons.restaurant_rounded;
      case ExpenseCategory.transport: return Icons.directions_car_rounded;
      case ExpenseCategory.shopping: return Icons.shopping_bag_rounded;
      case ExpenseCategory.entertainment: return Icons.movie_rounded;
      case ExpenseCategory.health: return Icons.favorite_rounded;
      case ExpenseCategory.utilities: return Icons.home_rounded;
      case ExpenseCategory.travel: return Icons.flight_rounded;
      case ExpenseCategory.other: return Icons.more_horiz_rounded;
    }
  }

  Color get color {
    switch (this) {
      case ExpenseCategory.food: return const Color(0xFFA62D2D);
      case ExpenseCategory.transport: return const Color(0xFF4ECDC4);
      case ExpenseCategory.shopping: return const Color(0xFFFFE66D);
      case ExpenseCategory.entertainment: return const Color(0xFFA8E6CF);
      case ExpenseCategory.health: return const Color(0xFFFF8B94);
      case ExpenseCategory.utilities: return const Color(0xFF6C5CE7);
      case ExpenseCategory.travel: return const Color(0xFF00B4D8);
      case ExpenseCategory.other: return const Color(0xFF95A5A6);
    }
  }
}

class Transaction {
  final String id;
  final String title;
  final double amount;
  final TransactionType type;
  final ExpenseCategory category;
  final DateTime date;
  final String? note;
  final String? receiptImagePath;
  final String? groupId;
  final List<String>? receiptItems;

  Transaction({
    required this.id,
    required this.title,
    required this.amount,
    required this.type,
    required this.category,
    required this.date,
    this.note,
    this.receiptImagePath,
    this.groupId,
    this.receiptItems,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'amount': amount,
    'type': type.index,
    'category': category.index,
    'date': date.millisecondsSinceEpoch,
    'note': note,
    'receiptImagePath': receiptImagePath,
    'groupId': groupId,
    'receiptItems': receiptItems?.join('||'),
  };

  factory Transaction.fromMap(Map<String, dynamic> map) => Transaction(
    id: map['id'],
    title: map['title'],
    amount: map['amount'],
    type: TransactionType.values[map['type']],
    category: ExpenseCategory.values[map['category']],
    date: DateTime.fromMillisecondsSinceEpoch(map['date']),
    note: map['note'],
    receiptImagePath: map['receiptImagePath'],
    groupId: map['groupId'],
    receiptItems: map['receiptItems'] != null
        ? (map['receiptItems'] as String).split('||')
        : null,
  );

  Transaction copyWith({
    String? title,
    double? amount,
    TransactionType? type,
    ExpenseCategory? category,
    DateTime? date,
    String? note,
    String? receiptImagePath,
    String? groupId,
    List<String>? receiptItems,
  }) => Transaction(
    id: id,
    title: title ?? this.title,
    amount: amount ?? this.amount,
    type: type ?? this.type,
    category: category ?? this.category,
    date: date ?? this.date,
    note: note ?? this.note,
    receiptImagePath: receiptImagePath ?? this.receiptImagePath,
    groupId: groupId ?? this.groupId,
    receiptItems: receiptItems ?? this.receiptItems,
  );
}

class GroupMember {
  final String id;
  final String name;
  double paid;
  double owes;

  GroupMember({
    required this.id,
    required this.name,
    this.paid = 0,
    this.owes = 0,
  });

  double get balance => paid - owes;

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'paid': paid,
    'owes': owes,
  };

  factory GroupMember.fromMap(Map<String, dynamic> map) => GroupMember(
    id: map['id'],
    name: map['name'],
    paid: map['paid'],
    owes: map['owes'],
  );
}

class GroupExpense {
  final String id;
  final String groupId;
  final String description;
  final double totalAmount;
  final String paidById;
  final List<String> splitBetween;
  final DateTime date;
  final ExpenseCategory category;

  GroupExpense({
    required this.id,
    required this.groupId,
    required this.description,
    required this.totalAmount,
    required this.paidById,
    required this.splitBetween,
    required this.date,
    required this.category,
  });

  double get perPerson => totalAmount / splitBetween.length;

  Map<String, dynamic> toMap() => {
    'id': id,
    'groupId': groupId,
    'description': description,
    'totalAmount': totalAmount,
    'paidById': paidById,
    'splitBetween': splitBetween.join(','),
    'date': date.millisecondsSinceEpoch,
    'category': category.index,
  };

  factory GroupExpense.fromMap(Map<String, dynamic> map) => GroupExpense(
    id: map['id'],
    groupId: map['groupId'],
    description: map['description'],
    totalAmount: map['totalAmount'],
    paidById: map['paidById'],
    splitBetween: (map['splitBetween'] as String).split(','),
    date: DateTime.fromMillisecondsSinceEpoch(map['date']),
    category: ExpenseCategory.values[map['category']],
  );
}

class TripGroup {
  final String id;
  final String name;
  final String emoji;
  final List<GroupMember> members;
  final List<GroupExpense> expenses;
  final DateTime createdAt;
  bool isActive;

  TripGroup({
    required this.id,
    required this.name,
    required this.emoji,
    required this.members,
    required this.expenses,
    required this.createdAt,
    this.isActive = true,
  });

  double get totalExpenses =>
      expenses.fold(0, (sum, e) => sum + e.totalAmount);

  Map<String, String> calculateDebts() {
    final Map<String, double> balances = {};
    for (final m in members) {
      balances[m.id] = 0;
    }
    for (final exp in expenses) {
      balances[exp.paidById] = (balances[exp.paidById] ?? 0) + exp.totalAmount;
      for (final memberId in exp.splitBetween) {
        balances[memberId] = (balances[memberId] ?? 0) - exp.perPerson;
      }
    }
    return balances.map((k, v) => MapEntry(k, v.toStringAsFixed(2)));
  }

  List<DebtSummary> getDebtSummaries() {
    final balances = <String, double>{};
    for (final m in members) {
      balances[m.id] = 0;
    }
    for (final exp in expenses) {
      balances[exp.paidById] = (balances[exp.paidById] ?? 0) + exp.totalAmount;
      for (final memberId in exp.splitBetween) {
        balances[memberId] = (balances[memberId] ?? 0) - exp.perPerson;
      }
    }

    final creditors = <String, double>{};
    final debtors = <String, double>{};
    balances.forEach((id, bal) {
      if (bal > 0.01) creditors[id] = bal;
      if (bal < -0.01) debtors[id] = -bal;
    });

    final summaries = <DebtSummary>[];
    final credList = creditors.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final debtList = debtors.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    int ci = 0, di = 0;
    while (ci < credList.length && di < debtList.length) {
      final cred = credList[ci];
      final debt = debtList[di];
      final amount = cred.value < debt.value ? cred.value : debt.value;

      final fromMember = members.firstWhere((m) => m.id == debt.key);
      final toMember = members.firstWhere((m) => m.id == cred.key);
      summaries.add(DebtSummary(
        fromName: fromMember.name,
        toName: toMember.name,
        amount: double.parse(amount.toStringAsFixed(2)),
      ));

      credList[ci] = MapEntry(cred.key, cred.value - amount);
      debtList[di] = MapEntry(debt.key, debt.value - amount);
      if (credList[ci].value < 0.01) ci++;
      if (debtList[di].value < 0.01) di++;
    }
    return summaries;
  }
}

class DebtSummary {
  final String fromName;
  final String toName;
  final double amount;

  DebtSummary({
    required this.fromName,
    required this.toName,
    required this.amount,
  });
}

class Budget {
  final String id;
  final ExpenseCategory category;
  final double limit;
  final DateTime month;

  Budget({
    required this.id,
    required this.category,
    required this.limit,
    required this.month,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'category': category.index,
    'limit': limit,
    'month': month.millisecondsSinceEpoch,
  };

  factory Budget.fromMap(Map<String, dynamic> map) => Budget(
    id: map['id'],
    category: ExpenseCategory.values[map['category']],
    limit: map['limit'],
    month: DateTime.fromMillisecondsSinceEpoch(map['month']),
  );
}