/// 网页版不可用 / 未就绪能力登记表。
///
/// 两类条目共用同一张表：
/// * 启动链超时：某个阻塞首帧的 Future 8 秒未 settle，强制放行并把模块登记为
///   "未就绪"，避免弱网下整页白屏；
/// * 原生桥能力：MethodChannel / FFI / 原生插件在 Web 侧没有实现，登记为
///   "不可用"，UI 读到后显示不可用态，而不是假实现或静默崩溃。
///
/// 上层只做只读展示与降级判断，不回写原生通道。
library;

import 'package:flutter/foundation.dart';

/// 一条不可用 / 未就绪记录。
@immutable
class UnavailableCapability {
  const UnavailableCapability({
    required this.code,
    required this.title,
    required this.reason,
    this.kind = UnavailableKind.nativeBridge,
  });

  /// 稳定标识（模块名或能力名），供 UI 去重与定位。
  final String code;

  /// 中文短标题，如「本地文件系统」「引擎目录探测」。
  final String title;

  /// 中文说明，如「该功能在网页版不可用，可连接电脑上的 DSH 替代」。
  final String reason;

  /// 条目来源：启动超时还是原生桥缺失。
  final UnavailableKind kind;

  Map<String, Object?> toJson() => {
        'code': code,
        'title': title,
        'reason': reason,
        'kind': kind.name,
      };
}

enum UnavailableKind {
  /// 启动链某个阻塞模块超时未就绪。
  startupTimeout,

  /// 原生桥 / 插件能力在 Web 侧未实现。
  nativeBridge,
}

/// 进程内登记表；网页版每次冷启动重新累积。
final class UnsupportedRegistry {
  UnsupportedRegistry._();

  static final List<UnavailableCapability> _items = [];

  /// 全部登记条目（只读副本，按登记顺序）。
  static List<UnavailableCapability> get all => List.unmodifiable(_items);

  /// 是否存在任一不可用 / 未就绪条目。
  static bool get hasAny => _items.isNotEmpty;

  /// 登记一个启动超时模块。
  static void markStartupTimeout(String code, String title, String reason) {
    _add(UnavailableCapability(
      code: code,
      title: title,
      reason: reason,
      kind: UnavailableKind.startupTimeout,
    ));
  }

  /// 登记一个 Web 侧未实现的原生能力。
  static void markUnavailable(String code, String title, String reason) {
    _add(UnavailableCapability(
      code: code,
      title: title,
      reason: reason,
      kind: UnavailableKind.nativeBridge,
    ));
  }

  static void _add(UnavailableCapability item) {
    if (_items.any((e) => e.code == item.code)) return;
    _items.add(item);
  }

  /// 测试 / 重启用：清空登记表。
  @visibleForTesting
  static void reset() => _items.clear();
}
