// Conditional barrel: native dart:ffi clock on VM, explicit stub on web.
export 'companion_boot_time_native.dart' if (dart.library.js_interop) 'companion_boot_time_stub.dart';
