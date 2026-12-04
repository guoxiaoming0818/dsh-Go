import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'compat/unsupported_capabilities.dart';
import 'dev/frame_probe.dart';
import 'diagnostics/app_error_log.dart';
import 'feel/feel.dart';
import 'launch/launch_state.dart';
import 'links/page_links.dart' show registerPageLink, tavernPageLink;
import 'runtime/local_paths.dart';
import 'state/locale_state.dart';
import 'ui/common/third_party_licenses.dart';
import 'ui/fx/metal/metal_shader.dart';
import 'ui/fx/waves/distortion_wave.dart';
import 'ui/settings/font_licenses.dart';
import 'ui/tavern/tavern_home_page.dart';
import 'ui/theme/theme.dart';

/// 启动链超时上限：弱网 / 原生桥缺失下，某个阻塞 Future 不 settle 也不能把
/// 首帧挂成白屏。超时即放行，并把模块登记为未就绪。
const Duration _startupTimeout = Duration(seconds: 8);

Future<void> main() => runWithFrameProbe(_startApp);

/// 守卫一个 `void` 启动模块：超时登记并继续，不向上抛。
Future<void> _guardedVoid(Future<void> future, String code, String title) async {
  try {
    await future.timeout(_startupTimeout);
  } on TimeoutException {
    UnsupportedRegistry.markStartupTimeout(
      code,
      title,
      '启动超时（8 秒未就绪），已跳过；相关功能可能不可用。',
    );
  }
}

/// 守卫一个返回可空对象的启动模块：超时返回 null 并登记。
Future<T?> _guardedNullable<T>(Future<T?> future, String code, String title) async {
  try {
    return await future.timeout(_startupTimeout);
  } on TimeoutException {
    UnsupportedRegistry.markStartupTimeout(
      code,
      title,
      '启动超时（8 秒未就绪），已跳过；相关功能可能不可用。',
    );
    return null;
  }
}

Future<void> _startApp() async {
  try {
    if (!frameProbeEnabled) SteadyFrameBinding();
    WidgetsFlutterBinding.ensureInitialized();
    appErrorCapture.install();
    // The first frame is already in the chosen language (设置 → 语言), and is the launch
    // window's own picture (启动画面, lib/launch/launch_state.dart).
    await Future.wait([
      _guardedVoid(AppLanguageController.load(), 'language', '界面语言'),
      _guardedNullable(LaunchController.begin(), 'launch', '启动画面'),
      _guardedVoid(LocalPaths.load(), 'local-paths', '引擎目录'),
    ]);
  // MIT / OFL notices must ship with the APK, not just the sources.
  // 声音与触感: the stored choices and the sounds, off the first frame's path.
  unawaited(Feel.load());
  registerThirdPartyLicenses();
  registerFontLicenses();
  // dshgo://open/tavern: the page lives in ui/, which links/ does not import.
  registerPageLink(tavernPageLink, () => const TavernHomePage());
  // The effects' shaders load now, so the first wave or metal word is not a plain fallback.
  unawaited(DistortionWave.precache());
  unawaited(MetalShader.load());
  // Edge-to-edge with transparent system bars; pages refine the icon brightness
  // through AnnotatedRegion(dshSystemOverlay(...)).
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(dshSystemOverlay(PlatformDispatcher.instance.platformBrightness));
  runApp(const ProviderScope(child: DshApp()));
  } catch (e, st) {
    appErrorLog.record(AppErrorSource.flutter, e, st);
  }
}
