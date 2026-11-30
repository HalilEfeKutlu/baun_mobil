import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/features/transport/ring_schedule.dart';

void main() {
  group('RingSchedule.nextDeparture', () {
    test('returns the next future departure on the current service day', () {
      final schedule = _schedule(times: ['09:00', '11:30'], weekdays: [1]);

      expect(
        schedule.nextDeparture(DateTime(2026, 11, 30, 10)),
        DateTime(2026, 11, 30, 11, 30),
      );
    });

    test('moves to the next service day after the final departure', () {
      final schedule = _schedule(times: ['09:00', '11:30'], weekdays: [1]);

      expect(
        schedule.nextDeparture(DateTime(2026, 11, 30, 12)),
        DateTime(2026, 12, 7, 9),
      );
    });

    test('ignores malformed times and chooses the earliest route', () {
      final later = _schedule(times: ['11:00'], weekdays: [1]);
      final earlier = _schedule(times: ['25:00', '10:30'], weekdays: [1]);

      final next = findNextRingDeparture([
        later,
        earlier,
      ], DateTime(2026, 11, 30, 10));

      expect(next?.dateTime, DateTime(2026, 11, 30, 10, 30));
      expect(next?.schedule.id, 'test');
    });

    test('returns null when schedule has no days or times', () {
      expect(
        _schedule(
          times: [],
          weekdays: [1],
        ).nextDeparture(DateTime(2026, 11, 30)),
        isNull,
      );
      expect(
        _schedule(
          times: ['10:00'],
          weekdays: [],
        ).nextDeparture(DateTime(2026, 11, 30)),
        isNull,
      );
    });
  });
}

RingSchedule _schedule({
  required List<String> times,
  required List<int> weekdays,
}) => RingSchedule(
  id: 'test',
  name: 'Test Ring',
  origin: 'KYK',
  destination: 'Çağış',
  times: times,
  weekdays: weekdays,
  updatedAt: null,
);
