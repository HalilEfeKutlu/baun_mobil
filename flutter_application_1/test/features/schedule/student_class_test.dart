import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/features/schedule/student_class.dart';
import 'package:flutter_application_1/features/schedule/student_schedule_repository.dart';

void main() {
  group('StudentClass', () {
    test('sorts by weekday and then start time', () {
      final classes = [
        _class(id: 'late', weekday: 2, start: 600, end: 650),
        _class(id: 'monday', weekday: 1, start: 700, end: 750),
        _class(id: 'early', weekday: 2, start: 540, end: 590),
      ]..sort(compareStudentClasses);

      expect(classes.map((item) => item.id), ['monday', 'early', 'late']);
    });

    test('detects overlapping classes on the same weekday only', () {
      final first = _class(id: 'first', weekday: 1, start: 540, end: 600);
      final overlap = _class(id: 'overlap', weekday: 1, start: 590, end: 650);
      final adjacent = _class(id: 'adjacent', weekday: 1, start: 600, end: 660);
      final otherDay = _class(id: 'other', weekday: 2, start: 590, end: 650);

      expect(StudentClass.overlaps(first, overlap), isTrue);
      expect(StudentClass.overlaps(first, adjacent), isFalse);
      expect(StudentClass.overlaps(first, otherDay), isFalse);
    });

    test('ignores the class being edited when checking conflicts', () {
      final session = _class(id: 'edit-me', weekday: 1, start: 540, end: 600);

      expect(
        StudentClass.overlaps(session, session, ignoreId: session.id),
        isFalse,
      );
    });
  });
}

StudentClass _class({
  required String id,
  required int weekday,
  required int start,
  required int end,
}) => StudentClass(
  id: id,
  name: 'Ders $id',
  weekday: weekday,
  startMinute: start,
  endMinute: end,
);
