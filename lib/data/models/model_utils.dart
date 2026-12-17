/// Defensive converters shared by Firestore models.
String asString(dynamic value, {String fallback = ''}) {
  if (value == null) return fallback;
  return value is String ? value : value.toString();
}

int asInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.round();
  if (value is String) return int.tryParse(value.replaceAll(',', '').trim()) ?? fallback;
  return fallback;
}

int? asIntOrNull(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.round();
  if (value is String) return int.tryParse(value.trim());
  return null;
}

double? asDoubleOrNull(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim());
  return null;
}

bool asBool(dynamic value, {bool fallback = false}) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) return value.toLowerCase() == 'true';
  return fallback;
}

DateTime? asDate(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  // Firestore Timestamp exposes toDate().
  try {
    final dynamic result = (value as dynamic).toDate();
    if (result is DateTime) return result;
  } catch (_) {
    // Not a Timestamp.
  }
  if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
  if (value is String) return DateTime.tryParse(value);
  return null;
}

List<String> asStringList(dynamic value) {
  if (value is Iterable) {
    return value.map((e) => asString(e)).where((e) => e.isNotEmpty).toList();
  }
  return const [];
}

Map<String, dynamic> asMap(dynamic value) {
  if (value is Map) {
    return value.map((key, val) => MapEntry(key.toString(), val));
  }
  return const {};
}
