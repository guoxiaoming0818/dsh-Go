// Synchronous elapsed time for the installation owner. Android's Dart
// Stopwatch uses CLOCK_MONOTONIC, which stops during deep sleep. BOOTTIME is
// the clock used by Android SystemClock.elapsedRealtime and includes sleep.
import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;

import 'companion_boot_time.dart';
import 'companion_initiative.dart';

/// Samples one wall instant between two elapsed reads. A process suspended
/// between those reads must resample rather than manufacture wall-clock drift.
/// Only sampling duration is retried; wall/elapsed deltas across observations
/// remain subject to the controller's unchanged 1000 ms jump check.
final class CompanionClockSampler {
  CompanionClockSampler({required int Function() elapsedMilliseconds, DateTime Function()? wallNow})
    : _elapsed = elapsedMilliseconds,
      _wallNow = wallNow ?? DateTime.now;
  final int Function() _elapsed;
  final DateTime Function() _wallNow;
  bool _failed = false;

  CompanionInitiativeClock read() {
    if (!_failed) {
      for (var attempt = 0; attempt < 3; attempt++) {
        try {
          final before = _elapsed();
          if (before < 0 || before > 9007199254740991) break;
          final wall = _wallNow();
          final after = _elapsed();
          if (after < before || after > 9007199254740991) break;
          if (after - before > 100) continue;
          return CompanionInitiativeClock(
            wallMs: wall.millisecondsSinceEpoch,
            monoMs: before + (after - before) ~/ 2,
            offsetMinutes: wall.timeZoneOffset.inMinutes,
          );
        } on Object {
          break;
        }
      }
      _failed = true;
    }
    return const CompanionInitiativeClock(wallMs: 0, monoMs: -1);
  }
}

/// A clock failure is sticky. -1 is an invalid controller stamp, never a
/// substitute wall-clock estimate or a fresh epoch after a failed read.
final class CompanionElapsedClock {
  CompanionElapsedClock({bool? android, int Function()? bootTimeMilliseconds, int Function()? stopwatchMilliseconds}) {
    if (android ?? defaultTargetPlatform == TargetPlatform.android) {
      try {
        _read = bootTimeMilliseconds ?? CompanionBootTimeClock.open().readMilliseconds;
      } on Object {
        _read = () => -1;
      }
    } else {
      final watch = Stopwatch()..start();
      _read = stopwatchMilliseconds ?? () => watch.elapsedMilliseconds;
    }
  }

  late final int Function() _read;
  bool _failed = false;
  int _last = 0;
  int readMilliseconds() {
    if (_failed) return -1;
    try {
      final value = _read();
      if (value >= _last && value <= 9007199254740991) return _last = value;
    } on Object {
      // An unavailable native symbol/read is a closed clock, not Stopwatch.
    }
    _failed = true;
    return -1;
  }
}
