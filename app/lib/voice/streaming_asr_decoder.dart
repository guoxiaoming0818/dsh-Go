// Conditional barrel: native sherpa decoder on VM, explicit unavailable stub
// on web.
export 'streaming_asr_decoder_native.dart' if (dart.library.js_interop) 'streaming_asr_decoder_stub.dart';
