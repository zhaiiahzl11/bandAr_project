import 'package:cloud_firestore/cloud_firestore.dart';

abstract final class FirestoreParsers {
  static DateTime? readTimestamp(Object? value) {
    if (value is Timestamp) return value.toDate().toUtc();
    if (value is DateTime) return value.toUtc();
    return null;
  }

  static double readDouble(Object? value, [double fallback = 0]) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? fallback;
    return fallback;
  }

  static int readInt(Object? value, [int fallback = 0]) {
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? fallback;
    return fallback;
  }

  static List<String> readStringList(Object? value) {
    if (value is! List) return <String>[];
    return value.map((e) => e.toString()).toList();
  }
}
