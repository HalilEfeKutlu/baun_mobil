import 'package:cloud_firestore/cloud_firestore.dart';

class RingSchedule {
  const RingSchedule({
    required this.id,
    required this.name,
    required this.origin,
    required this.destination,
    required this.times,
    required this.weekdays,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String origin;
  final String destination;
  final List<String> times;
  final List<int> weekdays;
  final DateTime? updatedAt;

  factory RingSchedule.fromDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    final timestamp = data['updatedAt'];
    return RingSchedule(
      id: doc.id,
      name: data['name'] as String? ?? 'Kampüs içi ring',
      origin: data['origin'] as String? ?? '',
      destination: data['destination'] as String? ?? '',
      times:
          (data['times'] as List<dynamic>? ?? const [])
              .whereType<String>()
              .toList()
            ..sort(),
      weekdays:
          (data['weekdays'] as List<dynamic>? ?? const [])
              .whereType<num>()
              .map((day) => day.toInt())
              .where((day) => day >= 1 && day <= 7)
              .toSet()
              .toList()
            ..sort(),
      updatedAt: timestamp is Timestamp ? timestamp.toDate() : null,
    );
  }

  DateTime? nextDeparture(DateTime now) {
    for (var offset = 0; offset < 8; offset++) {
      final date = DateTime(now.year, now.month, now.day + offset);
      if (!weekdays.contains(date.weekday)) continue;
      for (final time in times) {
        final parts = time.split(':');
        if (parts.length != 2) continue;
        final hour = int.tryParse(parts[0]);
        final minute = int.tryParse(parts[1]);
        if (hour == null || minute == null || hour > 23 || minute > 59) {
          continue;
        }
        final departure = DateTime(
          date.year,
          date.month,
          date.day,
          hour,
          minute,
        );
        if (departure.isAfter(now)) return departure;
      }
    }
    return null;
  }
}

class NextRingDeparture {
  const NextRingDeparture({required this.schedule, required this.dateTime});
  final RingSchedule schedule;
  final DateTime dateTime;
}

NextRingDeparture? findNextRingDeparture(
  List<RingSchedule> schedules,
  DateTime now,
) {
  NextRingDeparture? next;
  for (final schedule in schedules) {
    final departure = schedule.nextDeparture(now);
    if (departure != null &&
        (next == null || departure.isBefore(next.dateTime))) {
      next = NextRingDeparture(schedule: schedule, dateTime: departure);
    }
  }
  return next;
}
