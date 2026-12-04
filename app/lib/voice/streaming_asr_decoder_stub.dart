// Web stub for the sherpa-onnx decoder. The browser has no native ASR runtime
// (and no dart:isolate worker pipeline reused here). Opening a recognizer is
// an explicit unavailable state, never a silent no-op.
import 'dart:typed_data';

import 'streaming_asr_model.dart';

class SherpaAsrDecoder implements StreamingAsrDecoder {
  factory SherpaAsrDecoder(StreamingAsrModel model) =>
      throw UnsupportedError('Offline/streaming ASR (sherpa-onnx) is not available on the web');

  void feed(Float32List samples) => throw UnsupportedError('ASR unavailable on the web');
  String get text => throw UnsupportedError('ASR unavailable on the web');
  bool get isEndpoint => throw UnsupportedError('ASR unavailable on the web');
  void reset() => throw UnsupportedError('ASR unavailable on the web');
  void finish() => throw UnsupportedError('ASR unavailable on the web');
  void close() {}
}
