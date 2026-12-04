/// Web 同源桥接 carrier（C-A 路线，Step 1 只读通路）。
///
/// 与原生 `DshHttpCarrier`（dart:io HttpClient + WebSocket）平级，实现同一个
/// `DshCarrier` 抽象，不改手机端任何一行：
/// * unary RPC：`POST /pocket/api/<endpoint>`，契约 2.1 信封
///   `{type:'client-request',rpcId,method,payload:{args}}`；成功取
///   `result.value`，`result.ok=false` 抛 `DshRemoteException`。
/// * 不直连 1747、不自管 DSH cookie、不塞自定义 Origin（浏览器同源相对路径，
///   http 包也不会附加 Origin）。
/// * mux 下行：网页版契约是轮询。`$events` 合成一个 ready 帧让 `DshMux` 进入
///   connected；`session/follow` 流由本 carrier 内部轮询 `session/projections`
///   + `session/page`，把 records 合成首帧快照（`snapshot`），之后按 seq 投递
///   增量 `event` 帧，喂给上层 `client.watch(...)`。
library;

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:dsh_client/dsh_client.dart';
import 'package:http/http.dart' as http;

/// 同源桥接 RPC 前缀。走反代 5883（优先），浏览器侧只认相对路径。
const String bridgeApiBasePath = '/pocket/api/';

/// Web 桥接 carrier：unary 调用走同源 HTTP，mux 链路为本地轮询合成。
class BridgeCarrier extends DshCarrier {
  BridgeCarrier({http.Client? client, this.basePath = bridgeApiBasePath})
      : _client = client ?? http.Client();

  final http.Client _client;
  final String basePath;

  @override
  String get kind => 'bridge-http';

  @override
  DshTracer? get tracer => null;

  /// Step 1 只读：不上行 item / 半关闭。
  @override
  bool get supportsUplink => false;

  @override
  bool allowsEndpoint(String endpoint) => true;

  String _rpcId() {
    final r = Random.secure();
    final b = List<int>.generate(16, (_) => r.nextInt(256));
    String h(int i) => b[i].toRadixString(16).padLeft(2, '0');
    return '${h(0)}${h(1)}${h(2)}${h(3)}-${h(4)}${h(5)}-${h(6)}${h(7)}-'
        '${h(8)}${h(9)}${h(10)}${h(11)}${h(12)}${h(13)}${h(14)}${h(15)}';
  }

  @override
  Future<RpcResult> call(
    String endpoint,
    Map<String, Object?> args, {
    Duration? timeout,
  }) async {
    final rpcId = _rpcId();
    final envelope = <String, Object?>{
      'type': 'client-request',
      'rpcId': rpcId,
      'method': endpoint,
      'payload': {'args': args},
    };

    http.Response resp;
    try {
      resp = await _client
          .post(
            Uri.parse('$basePath$endpoint'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(envelope),
          )
          .timeout(timeout ?? const Duration(seconds: 30));
    } catch (error) {
      throw DshTransportException('bridge RPC $endpoint 网络失败: $error', error);
    }

    if (resp.statusCode != 200) {
      throw DshHttpException(
        resp.statusCode,
        'bridge RPC $endpoint HTTP ${resp.statusCode}',
        body: resp.body,
      );
    }

    Object? decoded;
    try {
      decoded = jsonDecode(resp.body);
    } on FormatException {
      throw DshProtocolException('$endpoint: 响应不是合法 JSON');
    }
    final decodedMap = decoded is Map ? Map<String, Object?>.from(decoded) : null;
    final result = decodedMap?['result'];
    if (result is! Map) {
      throw DshProtocolException('$endpoint: 响应缺少 result 信封');
    }
    final resultMap = Map<String, Object?>.from(result);
    if (resultMap['ok'] == true) {
      return RpcOk(resultMap['value']);
    }
    return RpcError(DshRemoteException.fromJson(resultMap['error']));
  }

  /// 解包一次 unary 调用：成功返回 `value`，失败抛 `DshRemoteException`。
  Future<Object?> rpc(String method, Map<String, Object?> args) async {
    final result = await call(method, args);
    return switch (result) {
      RpcOk(:final value) => value,
      RpcError(:final error) => throw error,
    };
  }

  @override
  Future<DshMuxLink> openLink(MuxOptions options) async => _BridgeLink(this);

  @override
  Future<void> close() async => _client.close();
}

/// 链路：`$events` 合成 ready；`session/follow` 由轮询任务合成快照与增量帧。
class _BridgeLink implements DshMuxLink {
  _BridgeLink(this._carrier);

  final BridgeCarrier _carrier;
  DshMuxFrameHandler? _onFrame;
  final Map<String, _FollowPoller> _followers = {};

  @override
  void start({
    required DshMuxFrameHandler onFrame,
    required DshMuxLossHandler onLost,
  }) {
    _onFrame = onFrame;
  }

  @override
  void open(String streamId, String endpoint, Map<String, Object?> payload) {
    if (endpoint == r'$events') {
      // 下一微任务投递 ready，避免在 mux 尚未挂好监听器的同步阶段丢失。
      Future.microtask(() {
        _onFrame?.call(<String, Object?>{
          'type': 'item',
          'streamId': streamId,
          'value': <String, Object?>{
            'type': 'ready',
            'clientId': 'web-bridge',
            'host': <String, Object?>{'home': ''},
          },
        });
      });
      return;
    }

    if (endpoint == 'session/follow') {
      final args = _asMap(payload['args']);
      final request = _asMap(args?['request']);
      final address = _asMap(request?['address']);
      final sid = address?['sessionId']?.toString() ?? '';
      if (sid.isEmpty) return;
      final poller = _FollowPoller(_carrier, _onFrame, streamId, sid);
      _followers[streamId] = poller;
      poller.start();
    }
  }

  @override
  void sendItem(String streamId, Object? value) {}

  @override
  void endUplink(String streamId) {}

  @override
  void cancel(String streamId) {
    _followers.remove(streamId)?.dispose();
  }

  @override
  Future<void> close(int code, String reason) async {
    for (final poller in _followers.values) {
      poller.dispose();
    }
    _followers.clear();
  }
}

/// 一个 `session/follow` 流的轮询合成器：首帧投快照，之后按 seq 投增量事件。
class _FollowPoller {
  _FollowPoller(this._carrier, this._onFrame, this.streamId, this.sid);

  final BridgeCarrier _carrier;
  final DshMuxFrameHandler? _onFrame;
  final String streamId;
  final String sid;

  Timer? _timer;
  bool _disposed = false;
  int _lastCursor = -1;

  static const _pollInterval = Duration(milliseconds: 2500);

  void start() {
    unawaited(_seed());
    _timer = Timer.periodic(_pollInterval, (_) => unawaited(_poll()));
  }

  Future<void> _seed() async {
    Object? snapshotValue;
    try {
      final proj = _asMap(await _carrier.rpc(
        'session/projections',
        {'request': {'sessionId': sid}},
      ));
      final asOf = _asInt(proj?['asOfSeq']) ?? 0;
      final page = _asMap(await _carrier.rpc('session/page', _pageArgs(asOf)));
      final records = _asList(page?['records']);
      var cursor = asOf;
      if (records.isNotEmpty) {
        final lastRec = _asMap(records.last);
        final lastEvent = _asMap(lastRec?['event']);
        final lastSeq = _asInt(lastEvent?['seq']);
        if (lastSeq != null) cursor = lastSeq;
      }
      _lastCursor = cursor;
      snapshotValue = <String, Object?>{
        'type': 'snapshot',
        'header': <String, Object?>{'id': sid, 'sessionId': sid},
        'cursor': cursor,
        'records': records,
        'hasMore': page?['hasMore'] == true,
        'projections': <String, Object?>{
          'asOfSeq': asOf,
          'values': _asMap(proj?['values']) ?? {},
        },
      };
    } on Object {
      // 兜底空快照：绝不让某个 Future 不 settle 就把首帧挂死；下一轮再试。
      snapshotValue = <String, Object?>{
        'type': 'snapshot',
        'header': <String, Object?>{'id': sid, 'sessionId': sid},
        'cursor': -1,
        'records': const [],
        'hasMore': false,
        'projections': <String, Object?>{'asOfSeq': -1, 'values': const {}},
      };
    }
    if (!_disposed) {
      _onFrame?.call(<String, Object?>{
        'type': 'item',
        'streamId': streamId,
        'value': snapshotValue,
      });
    }
  }

  Future<void> _poll() async {
    if (_disposed) return;
    try {
      final proj = _asMap(await _carrier.rpc(
        'session/projections',
        {'request': {'sessionId': sid}},
      ));
      final asOf = _asInt(proj?['asOfSeq']) ?? _lastCursor;
      if (asOf <= _lastCursor) return;

      final page = _asMap(await _carrier.rpc('session/page', _pageArgs(asOf)));
      final records = _asList(page?['records']);
      for (final record in records) {
        final recordMap = _asMap(record);
        final event = _asMap(recordMap?['event']);
        final seq = _asInt(event?['seq']) ?? -1;
        if (seq > _lastCursor && !_disposed) {
          _onFrame?.call(<String, Object?>{
            'type': 'item',
            'streamId': streamId,
            'value': <String, Object?>{'type': 'event', 'event': event},
          });
        }
      }
      _lastCursor = asOf;
    } on Object {
      // 静默：下一轮轮询再对齐，单次失败不打断 follow。
    }
  }

  Map<String, Object?> _pageArgs(int throughSeq) => {
    'request': {
      'address': {'kind': 'session', 'sessionId': sid},
      'throughSeq': throughSeq,
      'maxMessages': 200,
      'turnWindow': {'minMessages': 40, 'minTurns': 10},
    },
  };

  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _timer = null;
  }
}

// ---------------------------------------------------------------------------
// JSON 容错取值（与 dsh_client/json.dart 同风格的本地小工具，避免跨包私有）。

Map<String, Object?>? _asMap(Object? json) =>
    json is Map ? Map<String, Object?>.from(json) : null;

List<Object?> _asList(Object? json) =>
    json is List ? List<Object?>.from(json) : const [];

int? _asInt(Object? json) => json is num ? json.toInt() : null;
