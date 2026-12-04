// Web 平台语义实现：不导入 dart:io，避免访问 dart:io Platform 桩成员时抛
// UnsupportedError。网页版没有操作系统 guest、没有环境变量、没有本地进程。
// 所有 OS 判定一律返回 false，osName 固定为 'web'，让上层的 ohos/ios/android
// 分支自然落到 Web 降级路径，而不是假装有对应平台。

String get osName => 'web';

bool get isOhos => false;
bool get isIOS => false;
bool get isAndroid => false;
bool get isWindows => false;
bool get isMacOS => false;
bool get isLinux => false;
bool get isFuchsia => false;

const Map<String, String> environment = <String, String>{};

String get pathSeparator => '/';

String get localeName => 'web';

int get numberOfProcessors => 1;
