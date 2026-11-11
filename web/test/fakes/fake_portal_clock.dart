import 'package:wafra_admin/features/auth/portal_clock.dart';

class FakePortalClock implements PortalClock {
  FakePortalClock([DateTime? start])
      : _now = start ?? DateTime.utc(2026, 1, 1, 9);

  DateTime _now;

  @override
  DateTime now() => _now;

  void advance(Duration duration) {
    _now = _now.add(duration);
  }
}
