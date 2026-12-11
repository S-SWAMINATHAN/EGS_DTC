// Picks the right database setup for the platform at compile time:
// Android / iOS use the normal sqflite plugin, the web uses sqflite_common_ffi_web.
export 'db_init_io.dart' if (dart.library.js_interop) 'db_init_web.dart';