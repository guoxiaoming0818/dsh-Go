// Conditional barrel: native ffi SQLite opener on VM, explicit unavailable
// stub on web.
export 'db_opener_native.dart' if (dart.library.js_interop) 'db_opener_stub.dart';
