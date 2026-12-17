import 'package:intl/intl.dart';

/// Formats a number using the Indian grouping system, e.g. 8500000 -> ₹85,00,000.
String formatINR(num? amount, {bool symbol = true}) {
  if (amount == null) return symbol ? '₹—' : '—';
  final rounded = amount.round();
  final negative = rounded < 0;
  final digits = rounded.abs().toString();
  String grouped;
  if (digits.length <= 3) {
    grouped = digits;
  } else {
    final last3 = digits.substring(digits.length - 3);
    final rest = digits.substring(0, digits.length - 3);
    final head = rest.replaceAllMapped(
      RegExp(r'\B(?=(\d{2})+(?!\d))'),
      (match) => ',',
    );
    grouped = '$head,$last3';
  }
  return '${negative ? '-' : ''}${symbol ? '₹' : ''}$grouped';
}

/// Indian-grouped number without the rupee symbol, e.g. 1250 -> 1,250.
String formatIndianNumber(num? value) => formatINR(value, symbol: false);

/// Short Indian price label for chips and sliders: ₹85 Lakh, ₹1.25 Cr.
String formatCompactINR(num? amount) {
  if (amount == null) return '₹—';
  final value = amount.abs();
  final sign = amount < 0 ? '-' : '';
  if (value >= 10000000) {
    final cr = value / 10000000;
    return '$sign₹${_trimZero(cr)} Cr';
  }
  if (value >= 100000) {
    final lakh = value / 100000;
    return '$sign₹${_trimZero(lakh)} Lakh';
  }
  if (value >= 1000) {
    final thousand = value / 1000;
    return '$sign₹${_trimZero(thousand)}K';
  }
  return '$sign₹${value.round()}';
}

String _trimZero(double value) {
  final fixed = value.toStringAsFixed(2);
  return fixed.replaceFirst(RegExp(r'\.?0+$'), '');
}

/// 8390439957 -> +91 83904 39957 (or +91 8390439957 for compact display).
String formatPhoneDisplay(String? e164) {
  if (e164 == null || e164.trim().isEmpty) return '—';
  final digits = e164.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.length == 12 && digits.startsWith('91')) {
    return '+91 ${digits.substring(2)}';
  }
  return '+$digits';
}

String formatDate(DateTime? date) {
  if (date == null) return '—';
  return DateFormat('d MMM yyyy').format(date.toLocal());
}

String formatDateTime(DateTime? date) {
  if (date == null) return '—';
  return DateFormat('d MMM yyyy, h:mm a').format(date.toLocal());
}

String timeAgo(DateTime? date) {
  if (date == null) return '';
  final diff = DateTime.now().difference(date);
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
  if (diff.inHours < 24) return '${diff.inHours} hr ago';
  if (diff.inDays < 30) return '${diff.inDays} day${diff.inDays == 1 ? '' : 's'} ago';
  return formatDate(date);
}

/// Safe formatter for optional ints from forms and Firestore.
int? parseIntOrNull(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.round();
  final cleaned = value.toString().replaceAll(RegExp(r'[^0-9]'), '');
  if (cleaned.isEmpty) return null;
  return int.tryParse(cleaned);
}

double? parseDoubleOrNull(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString().trim());
}

String initialsOf(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return 'U';
  if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
  return (parts.first.substring(0, 1) + parts.last.substring(0, 1)).toUpperCase();
}
