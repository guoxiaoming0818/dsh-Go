// Conditional barrel: native ffi SQLite opener on VM, explicit unavailable
// stub on web.
export 'tavern_db_opener_native.dart' if (dart.library.js_interop) 'tavern_db_opener_stub.dart';
