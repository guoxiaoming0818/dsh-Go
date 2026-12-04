// Native (dart:ffi) BOOTTIME clock. Web must never import this file; the
// conditional barrel companion_boot_time.dart swaps in the stub on js_interop.
import 'dart:ffi';
import 'dart:io';

final class _Timespec64 extends Struct {
  @Int64()
  external int seconds;
  @Int64()
  external int nanoseconds;
}

/// The shipped Android arm64/x64 ABIs have a 64-bit time_t and long. The same
/// Linux ABIs allow a native smoke check on the test host; desktop owners still
/// select Stopwatch. Unsupported ABIs fail before native memory is allocated.
final class CompanionBootTimeClock {
  CompanionBootTimeClock._(DynamicLibrary libc)
    : _getTime = libc
          .lookupFunction<Int32 Function(Int32, Pointer<_Timespec64>), int Function(int, Pointer<_Timespec64>)>(
            'clock_gettime',
          ),
      _calloc = libc.lookupFunction<Pointer<Void> Function(UintPtr, UintPtr), Pointer<Void> Function(int, int)>(
        'calloc',
      ),
      _free = libc.lookupFunction<Void Function(Pointer<Void>), void Function(Pointer<Void>)>('free');

  static bool supportsAbi(Abi abi) =>
      const {Abi.androidArm64, Abi.androidX64, Abi.linuxArm64, Abi.linuxX64}.contains(abi);

  static CompanionBootTimeClock open() {
    if (!supportsAbi(Abi.current())) throw UnsupportedError('Unsupported BOOTTIME ABI');
    return CompanionBootTimeClock._(Platform.isAndroid ? DynamicLibrary.open('libc.so') : DynamicLibrary.process());
  }

  final int Function(int, Pointer<_Timespec64>) _getTime;
  final Pointer<Void> Function(int, int) _calloc;
  final void Function(Pointer<Void>) _free;

  int readMilliseconds() {
    // Core dart:ffi plus libc allocation: no undeclared transitive package.
    // Lookups are retained above; each small buffer is released even on error.
    final memory = _calloc(1, sizeOf<_Timespec64>());
    if (memory == nullptr) throw StateError('BOOTTIME allocation failed');
    try {
      final time = memory.cast<_Timespec64>();
      if (_getTime(7, time) != 0) throw StateError('BOOTTIME read failed');
      final seconds = time.ref.seconds, nanos = time.ref.nanoseconds;
      if (seconds < 0 || seconds > 9007199254740 || nanos < 0 || nanos >= 1000000000) {
        throw StateError('Invalid BOOTTIME value');
      }
      final milliseconds = seconds * 1000 + nanos ~/ 1000000;
      if (milliseconds > 9007199254740991) throw StateError('BOOTTIME value overflow');
      return milliseconds;
    } finally {
      _free(memory);
    }
  }
}
