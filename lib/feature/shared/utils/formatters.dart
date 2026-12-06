import 'package:bayaa_delivery/core/http/endpoints.dart';

/// Parses an API date. The server sends UTC without a trailing `Z`, so it is
/// added before converting to local time. Returns null for empty/invalid input.
DateTime? parseApiDate(dynamic value) {
  if (value is! String || value.trim().isEmpty) return null;
  final s = value.trim();
  // Already carries a zone (Z or +hh:mm / -hh:mm after the time part).
  final hasZone =
      s.endsWith('Z') || RegExp(r'T.*[+-]\d{2}:?\d{2}$').hasMatch(s);
  try {
    return DateTime.parse(hasZone ? s : '${s}Z').toLocal();
  } catch (_) {
    return null;
  }
}

double? parseDouble(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString());
}

int parseInt(dynamic value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

String? parseString(dynamic value) {
  if (value == null) return null;
  final s = value.toString().trim();
  return s.isEmpty ? null : s;
}

/// `123.50 ج.م`
String formatMoney(num? amount) => '${(amount ?? 0).toStringAsFixed(2)} ج.م';

/// `2.35 كم`
String formatKm(num? km) => '${(km ?? 0).toStringAsFixed(2)} كم';

const List<String> _arMonths = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

/// `3:05 م`
String formatTime(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final m = d.minute.toString().padLeft(2, '0');
  return '$h:$m ${d.hour < 12 ? 'ص' : 'م'}';
}

/// `النهارده 3:05 م`, `امبارح 3:05 م` or `5 ديسمبر 3:05 م`.
String formatDateTime(DateTime? d) {
  if (d == null) return '-';
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  final diff = today.difference(day).inDays;
  final String datePart;
  if (diff == 0) {
    datePart = 'النهارده';
  } else if (diff == 1) {
    datePart = 'امبارح';
  } else {
    datePart =
        '${d.day} ${_arMonths[d.month - 1]}'
        '${d.year != now.year ? ' ${d.year}' : ''}';
  }
  return '$datePart ${formatTime(d)}';
}

/// Turns a relative path from the API into a full URL.
String? resolveImageUrl(String? url) {
  if (url == null || url.isEmpty) return null;
  if (url.startsWith('http')) return url;
  final path = url.startsWith('/') ? url : '/$url';
  return '${Endpoints.imageBaseUrl}$path';
}

/// Converts Arabic-Indic digits (٠١٢...) and Persian digits to Latin ones.
String normalizeDigits(String input) {
  const arabic = '٠١٢٣٤٥٦٧٨٩';
  const persian = '۰۱۲۳۴۵۶۷۸۹';
  final b = StringBuffer();
  for (final ch in input.split('')) {
    final a = arabic.indexOf(ch);
    final p = persian.indexOf(ch);
    if (a >= 0) {
      b.write(a);
    } else if (p >= 0) {
      b.write(p);
    } else {
      b.write(ch);
    }
  }
  return b.toString();
}
