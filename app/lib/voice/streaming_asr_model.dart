import 'dart:typed_data';

class StreamingAsrModel {
  const StreamingAsrModel({required this.encoder, required this.decoder, required this.joiner, required this.tokens})
    : isSystem = false;

  /// Explicit system backend selection, never an assertion that model files exist.
  const StreamingAsrModel.system() : encoder = '', decoder = '', joiner = '', tokens = '', isSystem = true;

  final bool isSystem;

  final String encoder;
  final String decoder;
  final String joiner;
  final String tokens;
}

/// A synchronous decoder owned exclusively by the recognition isolate.
/// Shared interface so the native sherpa decoder and the web unavailable stub
/// can be swapped behind a conditional import without a cycle.
abstract interface class StreamingAsrDecoder {
  void feed(Float32List samples);
  String get text;
  bool get isEndpoint;
  void reset();
  void finish();
  void close();
}

typedef StreamingAsrDecoderFactory = StreamingAsrDecoder Function(StreamingAsrModel model);
