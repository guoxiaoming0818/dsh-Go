// Web stub for local SQLite storage. The browser has no dart:ffi file DB;
// companion memory / notice-rate persistence is an explicit unavailable
// state on web, never a silent in-memory fake.
import 'package:sqlite3/common.dart';

CommonDatabase openCompanionFile(String path) =>
    throw UnsupportedError('Local SQLite storage is unavailable on the web');

CommonDatabase openCompanionMemory() =>
    throw UnsupportedError('Local SQLite storage is unavailable on the web');
