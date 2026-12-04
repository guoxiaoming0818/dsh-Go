// Native sherpa-onnx decoder (dart:ffi + dart:io model files). Web must never
// import this file; streaming_asr_decoder.dart swaps in the stub on js_interop.
import 'dart:io';
import 'dart:typed_data';

import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

import 'streaming_asr_model.dart';

class SherpaAsrDecoder implements StreamingAsrDecoder {
  factory SherpaAsrDecoder(StreamingAsrModel model) {
    for (final path in [model.encoder, model.decoder, model.joiner, model.tokens]) {
      final stat = File(path).statSync();
      if (stat.type != FileSystemEntityType.file || stat.size == 0) {
        throw FileSystemException('ASR model file is missing or empty', path);
      }
    }
    sherpa.initBindings();
    final recognizer = sherpa.OnlineRecognizer(
      sherpa.OnlineRecognizerConfig(
        model: sherpa.OnlineModelConfig(
          transducer: sherpa.OnlineTransducerModelConfig(
            encoder: model.encoder,
            decoder: model.decoder,
            joiner: model.joiner,
          ),
          tokens: model.tokens,
          modelType: 'zipformer',
          numThreads: 2,
          debug: false,
        ),
        rule2MinTrailingSilence: 1.0,
        rule3MinUtteranceLength: 110.0,
      ),
    );
    try {
      return SherpaAsrDecoder._(recognizer, recognizer.createStream());
    } catch (_) {
      recognizer.free();
      rethrow;
    }
  }

  SherpaAsrDecoder._(this._recognizer, this._stream);
  final sherpa.OnlineRecognizer _recognizer;
  final sherpa.OnlineStream _stream;
  var _text = '';

  @override
  void feed(Float32List samples) {
    _stream.acceptWaveform(samples: samples, sampleRate: 16000);
    _decode();
  }

  void _decode() {
    var decoded = false;
    while (_recognizer.isReady(_stream)) {
      _recognizer.decode(_stream);
      decoded = true;
    }
    if (decoded) _text = _recognizer.getResult(_stream).text.trim();
  }

  @override
  String get text => _text;
  @override
  bool get isEndpoint => _recognizer.isEndpoint(_stream);
  @override
  void reset() {
    _recognizer.reset(_stream);
    _text = '';
  }

  @override
  void finish() {
    _stream.acceptWaveform(samples: Float32List(4800), sampleRate: 16000);
    _stream.inputFinished();
    _decode();
  }

  @override
  void close() {
    try {
      _stream.free();
    } finally {
      _recognizer.free();
    }
  }
}
