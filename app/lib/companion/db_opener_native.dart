// Native SQLite opener (dart:ffi backing). Web must never import this barrel's
// native branch; see db_opener.dart conditional export.
import 'package:sqlite3/common.dart';
import 'package:sqlite3/sqlite3.dart';

CommonDatabase openCompanionFile(String path) => sqlite3.open(path);

CommonDatabase openCompanionMemory() => sqlite3.openInMemory();
