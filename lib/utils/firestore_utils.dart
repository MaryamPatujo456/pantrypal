import 'package:cloud_firestore/cloud_firestore.dart';

/// Safe converters for values read from Firestore documents.
DateTime? dateFrom(dynamic value) {
  if (value == null) return null;
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  return null;
}

double doubleFrom(dynamic value, [double fallback = 0]) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? fallback;
  return fallback;
}

int intFrom(dynamic value, [int fallback = 0]) {
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

List<String> stringListFrom(dynamic value) {
  if (value is List) return value.map((e) => e.toString()).toList();
  return <String>[];
}

Timestamp? timestampOrNull(DateTime? d) => d == null ? null : Timestamp.fromDate(d);
