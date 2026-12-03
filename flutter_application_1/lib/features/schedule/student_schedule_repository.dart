import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'student_class.dart';

abstract interface class StudentScheduleRepository {
  Future<List<StudentClass>> loadClasses();
  Future<void> saveClasses(List<StudentClass> classes);
}

class LocalStudentScheduleRepository implements StudentScheduleRepository {
  LocalStudentScheduleRepository({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  static const _storageKey = 'student_schedule_v1';
  final SharedPreferencesAsync _preferences;

  @override
  Future<List<StudentClass>> loadClasses() async {
    final encoded = await _preferences.getString(_storageKey);
    if (encoded == null || encoded.isEmpty) return const [];

    try {
      final decoded = jsonDecode(encoded);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(StudentClass.fromJson)
          .toList()
        ..sort(_compareClasses);
    } on FormatException {
      return const [];
    } on TypeError {
      return const [];
    }
  }

  @override
  Future<void> saveClasses(List<StudentClass> classes) async {
    final encoded = jsonEncode(classes.map((item) => item.toJson()).toList());
    await _preferences.setString(_storageKey, encoded);
  }
}

int compareStudentClasses(StudentClass left, StudentClass right) =>
    _compareClasses(left, right);

int _compareClasses(StudentClass left, StudentClass right) {
  final dayOrder = left.weekday.compareTo(right.weekday);
  return dayOrder == 0
      ? left.startMinute.compareTo(right.startMinute)
      : dayOrder;
}
