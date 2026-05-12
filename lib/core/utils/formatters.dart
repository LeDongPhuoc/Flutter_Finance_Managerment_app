import 'package:intl/intl.dart';

class CurrencyFormatter {
  CurrencyFormatter._();

  static final NumberFormat _vnd = NumberFormat.currency(
    locale: 'vi_VN',
    symbol: '₫',
    decimalDigits: 0,
  );

  static final NumberFormat _compact = NumberFormat.compactCurrency(
    locale: 'vi_VN',
    symbol: '₫',
    decimalDigits: 1,
  );

  static final NumberFormat _plain = NumberFormat('#,###', 'vi_VN');

  /// Format đầy đủ: 1.500.000 ₫
  static String format(double amount) => _vnd.format(amount);

  /// Format gọn: 1,5M ₫
  static String compact(double amount) => _compact.format(amount);

  /// Chỉ số: 1.500.000
  static String plainNumber(double amount) => _plain.format(amount);

  /// Parse chuỗi thành số
  static double parse(String value) {
    final cleaned = value.replaceAll('.', '').replaceAll(',', '').replaceAll('₫', '').trim();
    return double.tryParse(cleaned) ?? 0.0;
  }
}

class DateFormatter {
  DateFormatter._();

  static final DateFormat _full = DateFormat('dd/MM/yyyy', 'vi_VN');
  static final DateFormat _monthYear = DateFormat('MM/yyyy', 'vi_VN');
  static final DateFormat _dayMonth = DateFormat('dd/MM', 'vi_VN');
  static final DateFormat _time = DateFormat('HH:mm', 'vi_VN');
  static final DateFormat _full_time = DateFormat('dd/MM/yyyy HH:mm', 'vi_VN');

  static String formatDate(DateTime date) => _full.format(date);
  static String formatMonthYear(DateTime date) => _monthYear.format(date);
  static String formatDayMonth(DateTime date) => _dayMonth.format(date);
  static String formatTime(DateTime date) => _time.format(date);
  static String formatDateTime(DateTime date) => _full_time.format(date);

  static String formatRelative(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final d = DateTime(date.year, date.month, date.day);
    final diff = today.difference(d).inDays;

    if (diff == 0) return 'Hôm nay';
    if (diff == 1) return 'Hôm qua';
    if (diff < 7) return '$diff ngày trước';
    return _full.format(date);
  }

  static String monthName(int month) {
    const names = [
      'Tháng 1', 'Tháng 2', 'Tháng 3', 'Tháng 4',
      'Tháng 5', 'Tháng 6', 'Tháng 7', 'Tháng 8',
      'Tháng 9', 'Tháng 10', 'Tháng 11', 'Tháng 12',
    ];
    return names[month - 1];
  }
}
