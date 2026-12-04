import 'package:flutter/foundation.dart';

import 'platform_native.dart' if (dart.library.html) 'platform_web.dart' as _impl;

/// Web 安全的平台信息收口。
///
/// 背景：Flutter Web 的 dart:io 桩在访问 `Platform.operatingSystem` /
/// `Platform.isIOS` 等成员时直接抛 `UnsupportedError`，会在 `runApp` 之前把
/// Bootstrap 干掉（首帧停在 HTML 占位页）。这里按编译目标分流：原生编译转发
/// dart:io，Web 编译返回固定的安全常量。上层代码只认 [Plat]，不直接碰 dart:io。
abstract final class Plat {
  /// 是否跑在网页版。
  static bool get isWeb => kIsWeb;

  /// 操作系统名。Web 固定返回 `'web'`；原生转发 `Platform.operatingSystem`。
  static String get operatingSystem => _impl.osName;

  /// 同 [operatingSystem]，语义别名。
  static String get osName => _impl.osName;

  static bool get isOhos => _impl.isOhos;
  static bool get isIOS => _impl.isIOS;
  static bool get isAndroid => _impl.isAndroid;
  static bool get isWindows => _impl.isWindows;
  static bool get isMacOS => _impl.isMacOS;
  static bool get isLinux => _impl.isLinux;
  static bool get isFuchsia => _impl.isFuchsia;

  /// 环境变量。Web 为空 map；原生转发。
  static Map<String, String> get environment => _impl.environment;

  static String get pathSeparator => _impl.pathSeparator;

  static String get localeName => _impl.localeName;

  static int get numberOfProcessors => _impl.numberOfProcessors;
}
