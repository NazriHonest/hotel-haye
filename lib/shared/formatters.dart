import 'package:intl/intl.dart';

String money(dynamic value) {
  final number = double.tryParse(value?.toString() ?? '') ?? 0;
  return NumberFormat.currency(symbol: r'$', decimalDigits: 2).format(number);
}

String compactNumber(dynamic value) {
  final number = double.tryParse(value?.toString() ?? '');
  if (number == null) return value?.toString() ?? '-';
  if (number == number.roundToDouble()) return number.toInt().toString();
  return NumberFormat.decimalPattern().format(number);
}

String shortDate(dynamic value) {
  if (value == null) return '-';
  final parsed = DateTime.tryParse(value.toString());
  if (parsed == null) return value.toString();
  return DateFormat('yyyy-MM-dd').format(parsed);
}

String monthName(int month) {
  if (month < 1 || month > 12) return month.toString();
  return DateFormat.MMMM().format(DateTime(2000, month));
}

String titleCase(String value) {
  return value
      .replaceAll('_', ' ')
      .split(' ')
      .where((part) => part.isNotEmpty)
      .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
      .join(' ');
}
