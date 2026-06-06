import 'package:flutter/material.dart';

enum TransactionType { income, expense }

enum TransactionCategory {
  salary, freelance, investment, food, transport,
  housing, health, education, entertainment, shopping, other,
}

extension TransactionCategoryX on TransactionCategory {
  String get label {
    const labels = {
      TransactionCategory.salary: 'Salário',
      TransactionCategory.freelance: 'Freelance',
      TransactionCategory.investment: 'Investimento',
      TransactionCategory.food: 'Alimentação',
      TransactionCategory.transport: 'Transporte',
      TransactionCategory.housing: 'Moradia',
      TransactionCategory.health: 'Saúde',
      TransactionCategory.education: 'Educação',
      TransactionCategory.entertainment: 'Lazer',
      TransactionCategory.shopping: 'Compras',
      TransactionCategory.other: 'Outros',
    };
    return labels[this]!;
  }

  IconData get icon {
    const icons = {
      TransactionCategory.salary: Icons.work_rounded,
      TransactionCategory.freelance: Icons.laptop_rounded,
      TransactionCategory.investment: Icons.trending_up_rounded,
      TransactionCategory.food: Icons.restaurant_rounded,
      TransactionCategory.transport: Icons.directions_car_rounded,
      TransactionCategory.housing: Icons.home_rounded,
      TransactionCategory.health: Icons.favorite_rounded,
      TransactionCategory.education: Icons.school_rounded,
      TransactionCategory.entertainment: Icons.movie_rounded,
      TransactionCategory.shopping: Icons.shopping_bag_rounded,
      TransactionCategory.other: Icons.category_rounded,
    };
    return icons[this]!;
  }

  Color get color {
    const colors = {
      TransactionCategory.salary: Color(0xFF4CAF50),
      TransactionCategory.freelance: Color(0xFF2196F3),
      TransactionCategory.investment: Color(0xFF9C27B0),
      TransactionCategory.food: Color(0xFFFF9800),
      TransactionCategory.transport: Color(0xFF00BCD4),
      TransactionCategory.housing: Color(0xFF795548),
      TransactionCategory.health: Color(0xFFF44336),
      TransactionCategory.education: Color(0xFF3F51B5),
      TransactionCategory.entertainment: Color(0xFFE91E63),
      TransactionCategory.shopping: Color(0xFFFF5722),
      TransactionCategory.other: Color(0xFF607D8B),
    };
    return colors[this]!;
  }
}

class TransactionModel {
  final String id;
  final String userId;
  final String title;
  final double amount;
  final DateTime date;
  final TransactionType type;
  final TransactionCategory category;
  final String? note;
  final bool isSynced;

  const TransactionModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.amount,
    required this.date,
    required this.type,
    required this.category,
    this.note,
    this.isSynced = false,
  });

  bool get isIncome => type == TransactionType.income;
  bool get isExpense => type == TransactionType.expense;

  TransactionModel copyWith({
    String? id, String? userId, String? title, double? amount,
    DateTime? date, TransactionType? type, TransactionCategory? category,
    String? note, bool? isSynced,
  }) {
    return TransactionModel(
      id: id ?? this.id, userId: userId ?? this.userId,
      title: title ?? this.title, amount: amount ?? this.amount,
      date: date ?? this.date, type: type ?? this.type,
      category: category ?? this.category, note: note ?? this.note,
      isSynced: isSynced ?? this.isSynced,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id, 'userId': userId, 'title': title, 'amount': amount,
    'date': date.toIso8601String(), 'type': type.name,
    'category': category.name, 'note': note, 'isSynced': isSynced ? 1 : 0,
  };

  factory TransactionModel.fromMap(Map<String, dynamic> map) => TransactionModel(
    id: map['id'], userId: map['userId'], title: map['title'],
    amount: (map['amount'] as num).toDouble(),
    date: DateTime.parse(map['date']),
    type: TransactionType.values.firstWhere((e) => e.name == map['type']),
    category: TransactionCategory.values.firstWhere((e) => e.name == map['category']),
    note: map['note'], isSynced: (map['isSynced'] as int?) == 1,
  );

  Map<String, dynamic> toFirestore() => {
    'userId': userId, 'title': title, 'amount': amount,
    'date': date.toIso8601String(), 'type': type.name,
    'category': category.name, 'note': note,
  };

  factory TransactionModel.fromFirestore(String id, Map<String, dynamic> data) =>
    TransactionModel(
      id: id, userId: data['userId'], title: data['title'],
      amount: (data['amount'] as num).toDouble(),
      date: DateTime.parse(data['date']),
      type: TransactionType.values.firstWhere((e) => e.name == data['type']),
      category: TransactionCategory.values.firstWhere((e) => e.name == data['category']),
      note: data['note'], isSynced: true,
    );
}
