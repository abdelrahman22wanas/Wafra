import 'package:flutter_test/flutter_test.dart';
import 'package:wafra/shared/models/opening_hours.dart';

/// A daily 09:00 → 21:00 schedule for the given periods per day.
OpeningHours _weekdays(List<TimePeriod> mondayToFriday) {
  const weekend = DayHours();
  return OpeningHours(
    days: [
      for (final period in mondayToFriday) DayHours(periods: [period]),
      weekend,
      weekend,
    ],
  );
}

void main() {
  group('TimePeriod', () {
    test('an all-day period is 00:00 → 24:00 and never empty', () {
      const period = TimePeriod(openMinutes: 0, closeMinutes: 1440);
      expect(period.isAllDay, isTrue);
      expect(period.isEmpty, isFalse);
      expect(period.wrapsMidnight, isFalse);
    });

    test('equal open and close is empty', () {
      const period = TimePeriod(openMinutes: 9 * 60, closeMinutes: 9 * 60);
      expect(period.isEmpty, isTrue);
    });

    test('close earlier than open wraps past midnight', () {
      const period = TimePeriod(openMinutes: 22 * 60, closeMinutes: 2 * 60);
      expect(period.wrapsMidnight, isTrue);
      expect(period.containsSameDay(23 * 60), isTrue);
      expect(period.containsSameDay(1 * 60), isFalse);
      expect(period.containsCarryOver(1 * 60), isTrue);
      expect(period.containsCarryOver(23 * 60), isFalse);
    });

    test('two same-day periods overlap only when their intervals intersect',
        () {
      const morning = TimePeriod(openMinutes: 9 * 60, closeMinutes: 12 * 60);
      const afternoon = TimePeriod(openMinutes: 13 * 60, closeMinutes: 17 * 60);
      const overlaps = TimePeriod(openMinutes: 11 * 60, closeMinutes: 14 * 60);
      expect(morning.overlaps(afternoon), isFalse);
      expect(morning.overlaps(overlaps), isTrue);
    });
  });

  group('OpeningHours.validate', () {
    test('reports equal times', () {
      final hours = _weekdays(const [
        TimePeriod(openMinutes: 9 * 60, closeMinutes: 9 * 60),
        TimePeriod(openMinutes: 9 * 60, closeMinutes: 17 * 60),
      ]);
      expect(hours.validate(), contains(HoursError.equalTimes));
    });

    test('reports overlapping periods on the same day', () {
      final hours = OpeningHours(
        days: const [
          DayHours(
            periods: [
              TimePeriod(openMinutes: 9 * 60, closeMinutes: 13 * 60),
              TimePeriod(openMinutes: 12 * 60, closeMinutes: 17 * 60),
            ],
          ),
          DayHours(),
          DayHours(),
          DayHours(),
          DayHours(),
          DayHours(),
          DayHours(),
        ],
      );
      expect(hours.validate(), contains(HoursError.overlap));
    });

    test('flags all-closed unless permanently closed is confirmed', () {
      expect(
        OpeningHours.permanentlyClosed().validate(),
        contains(HoursError.allClosed),
      );
      expect(
        OpeningHours.permanentlyClosed().validate(permanentlyClosed: true),
        isEmpty,
      );
    });

    test('a normal weekly schedule is valid', () {
      final hours = _weekdays(const [
        TimePeriod(openMinutes: 9 * 60, closeMinutes: 17 * 60),
        TimePeriod(openMinutes: 9 * 60, closeMinutes: 17 * 60),
        TimePeriod(openMinutes: 9 * 60, closeMinutes: 17 * 60),
        TimePeriod(openMinutes: 9 * 60, closeMinutes: 17 * 60),
        TimePeriod(openMinutes: 9 * 60, closeMinutes: 17 * 60),
      ]);
      expect(hours.validate(), isEmpty);
    });
  });

  group('OpeningHours.isOpenAt and currentCloseMinutesAt', () {
    test('an overnight period is open after midnight', () {
      final hours = OpeningHours(
        days: [
          for (var i = 0; i < 7; i++)
            const DayHours(
              periods: [TimePeriod(openMinutes: 22 * 60, closeMinutes: 2 * 60)],
            ),
        ],
      );
      // Wednesday 01:00 (the tail of Tuesday's period).
      final wednesdayAt1 = DateTime(2026, 10, 7, 1);
      expect(hours.isOpenAt(wednesdayAt1), isTrue);
      expect(hours.currentCloseMinutesAt(wednesdayAt1), 2 * 60);
      // Wednesday 03:00 is closed.
      expect(hours.isOpenAt(DateTime(2026, 10, 7, 3)), isFalse);
      expect(hours.currentCloseMinutesAt(DateTime(2026, 10, 7, 3)), isNull);
    });

    test('a 24-hour schedule is always open and closes at 24:00', () {
      final hours = OpeningHours.standard();
      // standard() is 08:00 → 24:00, not all-day.
      expect(hours.isOpen24h, isFalse);
      expect(hours.isOpenAt(DateTime(2026, 10, 7, 10)), isTrue);
      expect(hours.currentCloseMinutesAt(DateTime(2026, 10, 7, 10)), 24 * 60);
      expect(hours.isOpenAt(DateTime(2026, 10, 7, 5)), isFalse);
    });
  });

  group('OpeningHours.nextOpeningFrom', () {
    test('returns the next open minute later the same day', () {
      final hours = OpeningHours.standard();
      expect(hours.nextOpeningFrom(DateTime(2026, 10, 7, 5)), 8 * 60);
      expect(hours.nextOpeningFrom(DateTime(2026, 10, 7, 9)), 8 * 60);
    });
  });

  group('OpeningHours json', () {
    test('round-trips through json', () {
      final hours = _weekdays(const [
        TimePeriod(openMinutes: 9 * 60, closeMinutes: 21 * 60),
        TimePeriod(openMinutes: 9 * 60, closeMinutes: 21 * 60),
        TimePeriod(openMinutes: 9 * 60, closeMinutes: 21 * 60),
        TimePeriod(openMinutes: 9 * 60, closeMinutes: 21 * 60),
        TimePeriod(openMinutes: 9 * 60, closeMinutes: 21 * 60),
      ]);
      final decoded = OpeningHours.fromJson(hours.toJson());
      expect(decoded, hours);
    });

    test('fromJson tolerates malformed payloads', () {
      expect(OpeningHours.fromJson('nonsense'), isNull);

      final empty = OpeningHours.fromJson(const <String, Object?>{});
      expect(empty?.days.length, 7);
      expect(empty?.isAllClosed, isTrue);
    });
  });
}
