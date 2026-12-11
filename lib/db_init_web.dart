import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

/// Web (Chrome, Edge, ...): store data in the browser (IndexedDB).
Future<void> initDatabase() async {
  databaseFactory = databaseFactoryFfiWeb;
}