/// Formats a minute-of-day value (0..1439) as `HH:mm`.
///
/// Out-of-range values are clamped so callers do not need to pre-validate.
String formatMinutesOfDay(int minutes) {
  final h = (minutes ~/ 60).clamp(0, 23);
  final m = (minutes % 60).clamp(0, 59);
  return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
}

/// Formats a close minute (0..1440) as `HH:mm`, showing `24:00` for the end of
/// the day.
String formatCloseTime(int minutes) {
  if (minutes >= 24 * 60) {
    return '24:00';
  }
  return formatMinutesOfDay(minutes);
}