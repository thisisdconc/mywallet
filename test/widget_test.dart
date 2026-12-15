import 'package:flutter_test/flutter_test.dart';
import 'package:mywallet/models/finance_models.dart';

void main() {
  test('FinanceTransaction serialization roundtrip', () {
    final now = DateTime(2026, 12, 15, 10, 30);
    final tx = FinanceTransaction(
      type: TransactionType.income,
      amount: 1500.50,
      category: 'Stipendio',
      entityName: 'Azienda SRL',
      date: now,
      notes: 'Dicembre',
    );
    final map = tx.toMap();
    final restored = FinanceTransaction.fromMap(map);
    expect(restored.isIncome, true);
    expect(restored.amount, 1500.50);
    expect(restored.category, 'Stipendio');
    expect(restored.entityName, 'Azienda SRL');
    expect(restored.notes, 'Dicembre');
  });
}
