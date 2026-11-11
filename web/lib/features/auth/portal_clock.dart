/// Injectable clock so session timing can be tested without waiting.
abstract class PortalClock {
  DateTime now();
}

class SystemPortalClock implements PortalClock {
  const SystemPortalClock();

  @override
  DateTime now() => DateTime.now();
}
