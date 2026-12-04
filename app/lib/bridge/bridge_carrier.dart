/// Web 同源桥接 carrier（C-A 路线，Step 1 只读通路）。
///
/// 与原生 `DshHttpCarrier`（dart:io HttpClient + WebSocket）平级，实现同一个
/// `DshCarrier` 抽象，不改手机端任何一行：
/// * unary RPC：`POST /pocket/api/<endpoint>`，契约 2.1 信封
///   `{type:'client-request', rpcId, method, payload:{args}}`；成功取
///   `result.value`，`result.ok=false` 抛 `DshRemoteException`。
/// * 不直连 1747、不自管 DSH cookie、不塞自定义 Origin（浏览器同源相对路径，
///   http 包也不会附加 Origin）。
/// * mux 下行：网页版契约是轮询（Step 2 接 `session/page` 轮询）；Step 1 先用一个
///   合成 `$events/ready` 的空链路让 `DshMux` 进入 connected，事件流暂为空。
library;

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:dsh_client/dsh_client.dart';
import 'package:http/http.dart' as http;

/// 同源桥接 RPC 前缀。走反代 5883（优先），浏览器侧只认相对路径。
const String bridgeApiBasePath = '/pocket/api/';

/// Web 桥接 carrier：unary 调用走同源 HTTP，mux 链路为空桩。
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
        '${h(8)}${h(9)}-${h(10)}${h(11)}${h(12)}${h(13)}${h(14)}${h(15)}';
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

  @override
  Future<DshMuxLink> openLink(MuxOptions options) async => _BridgeLink();

  @override
  Future<void> close() async => _client.close();
}

/// 空 mux 链路：不挂 WebSocket。`$events` 流打开后回一个合成 ready 帧，
/// 让 `DshMux` 进入 connected；其余逻辑流（follow / workspaces 等）在 Step 1
/// 不投递事件，消费方按空流/失败兜底。
class _BridgeLink implements DshMuxLink {
  DshMuxFrameHandler? _onFrame;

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
    }
  }

  @override
  void sendItem(String streamId, Object? value) {}

  @override
  void endUplink(String streamId) {}

  @override
  void cancel(String streamId) {}

  @override
  Future<void> close(int code, String reason) async {}
}
