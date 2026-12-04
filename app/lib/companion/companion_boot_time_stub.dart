// Web stub for the native BOOTTIME clock. The browser has no monotonic boot
// clock; the companion clock falls back to Dart's Stopwatch instead. Calling
// open() is an explicit unavailable state, never a fabricated value.
final class CompanionBootTimeClock {
  static CompanionBootTimeClock open() =>
      throw UnsupportedError('BOOTTIME clock is not available on the web');

  int readMilliseconds() => throw UnsupportedError('BOOTTIME clock is not available on the web');
}
