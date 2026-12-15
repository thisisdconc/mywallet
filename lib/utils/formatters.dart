import 'package:intl/intl.dart';

class AppFormatters {
  static final NumberFormat _currency = NumberFormat.currency(
    locale: 'it_IT',
    symbol: '€',
    decimalDigits: 2,
  );

  static String currency(double value) => _currency.format(value);

  static String signedCurrency(double value, {required bool isIncome}) {
    final prefix = isIncome ? '+' : '-';
    return '$prefix${_currency.format(value.abs())}';
  }

  static String dateShort(DateTime date) {
    return DateFormat('dd MMM yyyy', 'it_IT').format(date);
  }

  static String dateTime(DateTime date) {
    return DateFormat('dd MMM yyyy, HH:mm', 'it_IT').format(date);
  }

  static String monthYear(DateTime date) {
    final s = DateFormat('MMMM yyyy', 'it_IT').format(date);
    return s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
  }
}
