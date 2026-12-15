import 'package:flutter/material.dart';

enum TransactionType { income, expense }

class CategoryMeta {
  final String name;
  final IconData icon;
  final Color color;

  const CategoryMeta(this.name, this.icon, this.color);
}

class FinanceCategories {
  static const List<CategoryMeta> incomeCategories = [
    CategoryMeta('Stipendio', Icons.work_outline_rounded, Color(0xFF34D399)),
    CategoryMeta('Rimborso', Icons.replay_rounded, Color(0xFF64B5F6)),
    CategoryMeta('Donazione', Icons.volunteer_activism_rounded, Color(0xFFA78BFA)),
    CategoryMeta('Vendita', Icons.sell_outlined, Color(0xFF38BDF8)),
    CategoryMeta('Freelance', Icons.laptop_mac_rounded, Color(0xFF2DD4BF)),
    CategoryMeta('Regalo', Icons.card_giftcard_rounded, Color(0xFFF472B6)),
    CategoryMeta('Interessi', Icons.trending_up_rounded, Color(0xFF60A5FA)),
    CategoryMeta('Altro', Icons.add_circle_outline_rounded, Color(0xFF94A3B8)),
  ];

  static const List<CategoryMeta> expenseCategories = [
    CategoryMeta('Acquisti generici', Icons.shopping_bag_outlined, Color(0xFF64B5F6)),
    CategoryMeta('Cibo', Icons.restaurant_rounded, Color(0xFFFB923C)),
    CategoryMeta('Vestiti', Icons.checkroom_rounded, Color(0xFFF472B6)),
    CategoryMeta('Videogiochi', Icons.sports_esports_rounded, Color(0xFFA78BFA)),
    CategoryMeta('Elettronica', Icons.devices_rounded, Color(0xFF38BDF8)),
    CategoryMeta('Trasporti', Icons.directions_car_outlined, Color(0xFFFBBF24)),
    CategoryMeta('Casa & Bollette', Icons.home_outlined, Color(0xFF60A5FA)),
    CategoryMeta('Salute', Icons.medical_services_outlined, Color(0xFFF87171)),
    CategoryMeta('Svago', Icons.movie_outlined, Color(0xFFC084FC)),
    CategoryMeta('Abbonamenti', Icons.subscriptions_outlined, Color(0xFF2DD4BF)),
    CategoryMeta('Altro', Icons.more_horiz_rounded, Color(0xFF94A3B8)),
  ];

  static CategoryMeta find(String name, TransactionType type) {
    final list = type == TransactionType.income
        ? incomeCategories
        : expenseCategories;
    return list.firstWhere(
      (c) => c.name.toLowerCase() == name.toLowerCase(),
      orElse: () => CategoryMeta(
        name,
        type == TransactionType.income
            ? Icons.arrow_downward_rounded
            : Icons.arrow_upward_rounded,
        type == TransactionType.income
            ? const Color(0xFF34D399)
            : const Color(0xFFF87171),
      ),
    );
  }
}

class FinanceTransaction {
  final int? id;
  final TransactionType type;
  final double amount;
  final String category;
  final String entityName;
  final DateTime date;
  final String notes;

  const FinanceTransaction({
    this.id,
    required this.type,
    required this.amount,
    required this.category,
    required this.entityName,
    required this.date,
    this.notes = '',
  });

  bool get isIncome => type == TransactionType.income;

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'type': type == TransactionType.income ? 'income' : 'expense',
      'amount': amount,
      'category': category,
      'entity_name': entityName,
      'date': date.toIso8601String(),
      'notes': notes,
    };
  }

  factory FinanceTransaction.fromMap(Map<String, dynamic> map) {
    return FinanceTransaction(
      id: map['id'] as int?,
      type: map['type'] == 'income'
          ? TransactionType.income
          : TransactionType.expense,
      amount: (map['amount'] as num).toDouble(),
      category: (map['category'] as String?) ?? 'Altro',
      entityName: (map['entity_name'] as String?) ?? 'Sconosciuto',
      date: DateTime.parse(map['date'] as String),
      notes: (map['notes'] as String?) ?? '',
    );
  }

  FinanceTransaction copyWith({
    int? id,
    TransactionType? type,
    double? amount,
    String? category,
    String? entityName,
    DateTime? date,
    String? notes,
  }) {
    return FinanceTransaction(
      id: id ?? this.id,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      entityName: entityName ?? this.entityName,
      date: date ?? this.date,
      notes: notes ?? this.notes,
    );
  }
}

class EntitySummary {
  final String name;
  final double totalIncome;
  final double totalExpense;
  final int transactionCount;
  final DateTime lastDate;

  const EntitySummary({
    required this.name,
    required this.totalIncome,
    required this.totalExpense,
    required this.transactionCount,
    required this.lastDate,
  });

  double get net => totalIncome - totalExpense;
}
