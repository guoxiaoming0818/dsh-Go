// 原生（VM / Android / iOS / 桌面）平台语义实现：直接转发 dart:io Platform。
import 'dart:io' as io;

String get osName => io.Platform.operatingSystem;

bool get isOhos => io.Platform.operatingSystem == 'ohos';
bool get isIOS => io.Platform.isIOS;
bool get isAndroid => io.Platform.isAndroid;
bool get isWindows => io.Platform.isWindows;
bool get isMacOS => io.Platform.isMacOS;
bool get isLinux => io.Platform.isLinux;
bool get isFuchsia => io.Platform.isFuchsia;

Map<String, String> get environment => io.Platform.environment;

String get pathSeparator => io.Platform.pathSeparator;

String get localeName => io.Platform.localeName;

int get numberOfProcessors => io.Platform.numberOfProcessors;
