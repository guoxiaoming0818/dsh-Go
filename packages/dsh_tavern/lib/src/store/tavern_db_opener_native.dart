// Native SQLite opener for the tavern store (dart:ffi backing). Web must never
// import this barrel's native branch; see tavern_db_opener.dart conditional.
import 'package:sqlite3/common.dart';
import 'package:sqlite3/sqlite3.dart';

CommonDatabase openTavernFile(String path) => sqlite3.open(path);

CommonDatabase openTavernMemory() => sqlite3.openInMemory();

CommonDatabase openTavernReadOnly(String path) => sqlite3.open(path, mode: OpenMode.readOnly);
