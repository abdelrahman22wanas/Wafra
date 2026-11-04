import 'package:flutter/foundation.dart';

/// One opening period within a single day.
///
/// Times are minute-of-day: [openMinutes] in `0..1439` and [closeMinutes] in
/// `0..1440` (1440 = midnight at the end of the day). When
/// [closeMinutes] `<=` [openMinutes] the period wraps past midnight (for
/// example 09:00 → 02:00).
@immutable
class TimePeriod {
  const TimePeriod({required this.openMinutes, required this.closeMinutes});

  final int openMinutes;
  final int closeMinutes;

  /// True for a period that ends on the following calendar day.
  bool get wrapsMidnight =>
      !isEmpty && closeMinutes <= openMinutes;

  /// A full 00:00 → 24:00 day.
  bool get isAllDay => openMinutes == 0 && closeMinutes == 1440;

  /// A zero-length (invalid) period, e.g. 09:00 → 09:00.
  bool get isEmpty => closeMinutes == openMinutes;

  /// Whether [minute] falls inside the same-day part of this period. The
  /// post-midnight tail of a wrapping period is checked against the previous
  /// day via [containsCarryOver].
  bool containsSameDay(int minute) {
    if (isEmpty) {
      return false;
    }
    if (isAllDay) {
      return true;
    }
    if (closeMinutes < openMinutes) {
      return minute >= openMinutes;
    }
    return minute >= openMinutes && minute < closeMinutes;
  }

  /// Whether [minute] falls in the post-midnight tail of a wrapping period that
  /// started the previous calendar day.
  bool containsCarryOver(int minute) =>
      closeMinutes < openMinutes && minute < closeMinutes;

  /// Overlapping half-open intervals within a linearised `0..2880` timeline, so
  /// a wrapping period is compared correctly against same-day periods.
  ({int start, int end}) get _linearInterval {
    if (closeMinutes < openMinutes) {
      return (start: openMinutes, end: closeMinutes + 1440);
    }
    return (start: openMinutes, end: closeMinutes);
  }

  /// Whether two periods on the same day overlap.
  bool overlaps(TimePeriod other) {
    if (isEmpty || other.isEmpty) {
      return false;
    }
    final a = _linearInterval;
    final b = other._linearInterval;
    return a.start < b.end && b.start < a.end;
  }

  Map<String, dynamic> toJson() => {
        'open': openMinutes,
        'close': closeMinutes,
      };

  static TimePeriod? fromJson(Object? json) {
    if (json is! Map) {
      return null;
    }
    final open = json['open'];
    final close = json['close'];
    if (open is! int || close is! int) {
      return null;
    }
    return TimePeriod(openMinutes: open, closeMinutes: close);
  }

  @override
  bool operator ==(Object other) =>
      other is TimePeriod &&
      other.openMinutes == openMinutes &&
      other.closeMinutes == closeMinutes;

  @override
  int get hashCode => Object.hash(openMinutes, closeMinutes);
}

/// The periods a pharmacy is open on a single weekday (at most two).
@immutable
class DayHours {
  const DayHours({this.periods = const []});

  final List<TimePeriod> periods;

  bool get isClosed => periods.isEmpty;

  Map<String, dynamic> toJson() => {
        'periods': [for (final period in periods) period.toJson()],
      };

  static DayHours fromJson(Object? json) {
    if (json is! Map) {
      return const DayHours();
    }
    final raw = json['periods'];
    if (raw is! List) {
      return const DayHours();
    }
    final periods = <TimePeriod>[];
    for (final item in raw) {
      final period = TimePeriod.fromJson(item);
      if (period != null) {
        periods.add(period);
      }
    }
    return DayHours(periods: periods);
  }

  @override
  bool operator ==(Object other) =>
      other is DayHours && listEquals(other.periods, periods);

  @override
  int get hashCode => Object.hashAll(periods);
}

/// Validation problems found in an [OpeningHours] draft.
enum HoursError {
  /// A period's close equals its open.
  equalTimes,

  /// Two periods on the same day overlap.
  overlap,

  /// Every day is closed (needs an explicit "permanently closed" confirmation).
  allClosed,
}

/// A pharmacy's weekly opening hours.
///
/// [days] always has seven entries, index 0 = Monday … 6 = Sunday, matching
/// `DateTime.weekday - 1`. Overnight periods (close `<=` open) are supported.
@immutable
class OpeningHours {
  const OpeningHours({required this.days, this.nightDuty = false});

  final List<DayHours> days;

  /// Whether the pharmacy answers the door for urgent medicine after hours.
  final bool nightDuty;

  /// A pharmacy that is closed every day.
  static OpeningHours permanentlyClosed() =>
      OpeningHours(days: List<DayHours>.filled(7, const DayHours()));

  /// The legacy default: open every day 08:00 → 24:00.
  static OpeningHours standard() => OpeningHours(
        days: List<DayHours>.generate(
          7,
          (_) => const DayHours(
            periods: [TimePeriod(openMinutes: 8 * 60, closeMinutes: 24 * 60)],
          ),
        ),
      );

  bool get isOpen24h =>
      days.every((day) => day.periods.length == 1 && day.periods.single.isAllDay);

  bool get isAllClosed => days.every((day) => day.isClosed);

  /// Whether the pharmacy is open at [time] (device local time).
  bool isOpenAt(DateTime time) {
    if (isOpen24h) {
      return true;
    }
    final minute = time.hour * 60 + time.minute;
    final today = time.weekday - 1;
    for (final period in days[today].periods) {
      if (period.containsSameDay(minute)) {
        return true;
      }
    }
    final yesterday = (today + 6) % 7;
    for (final period in days[yesterday].periods) {
      if (period.containsCarryOver(minute)) {
        return true;
      }
    }
    return false;
  }

  /// The close minute (0..1440) of the period open at [time], or null when the
  /// pharmacy is closed then.
  int? currentCloseMinutesAt(DateTime time) {
    if (isOpen24h) {
      return 24 * 60;
    }
    final minute = time.hour * 60 + time.minute;
    final today = time.weekday - 1;
    for (final period in days[today].periods) {
      if (period.containsSameDay(minute)) {
        return period.closeMinutes;
      }
    }
    final yesterday = (today + 6) % 7;
    for (final period in days[yesterday].periods) {
      if (period.containsCarryOver(minute)) {
        return period.closeMinutes;
      }
    }
    return null;
  }

  /// The next minute-of-day at which the pharmacy opens, searching forward from
  /// [time] up to seven days, or null when it never opens.
  int? nextOpeningFrom(DateTime time) {
    final nowMinute = time.hour * 60 + time.minute;
    final today = time.weekday - 1;
    for (var offset = 0; offset < 7; offset++) {
      final dayIndex = (today + offset) % 7;
      final periods = [...days[dayIndex].periods]
        ..sort((a, b) => a.openMinutes.compareTo(b.openMinutes));
      for (final period in periods) {
        if (period.isEmpty) {
          continue;
        }
        if (offset == 0 && period.openMinutes <= nowMinute) {
          continue;
        }
        return period.openMinutes;
      }
    }
    return null;
  }

  /// Problems that block saving. Pass [permanentlyClosed]: true when the user
  /// explicitly confirmed the pharmacy is closed for good.
  List<HoursError> validate({bool permanentlyClosed = false}) {
    final errors = <HoursError>[];
    for (final day in days) {
      for (final period in day.periods) {
        if (period.isEmpty) {
          errors.add(HoursError.equalTimes);
        }
      }
      for (var i = 0; i < day.periods.length; i++) {
        for (var j = i + 1; j < day.periods.length; j++) {
          if (day.periods[i].overlaps(day.periods[j])) {
            errors.add(HoursError.overlap);
          }
        }
      }
    }
    if (isAllClosed && !permanentlyClosed) {
      errors.add(HoursError.allClosed);
    }
    return errors;
  }

  Map<String, dynamic> toJson() => {
        'days': [for (final day in days) day.toJson()],
        'night_duty': nightDuty,
      };

  static OpeningHours? fromJson(Object? json) {
    if (json is! Map) {
      return null;
    }
    final rawDays = json['days'];
    final days = <DayHours>[];
    if (rawDays is List) {
      for (final item in rawDays) {
        days.add(DayHours.fromJson(item));
      }
    }
    while (days.length < 7) {
      days.add(const DayHours());
    }
    return OpeningHours(
      days: days.take(7).toList(growable: false),
      nightDuty: json['night_duty'] == true,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is OpeningHours &&
      other.nightDuty == nightDuty &&
      listEquals(other.days, days);

  @override
  int get hashCode => Object.hash(nightDuty, Object.hashAll(days));
}
