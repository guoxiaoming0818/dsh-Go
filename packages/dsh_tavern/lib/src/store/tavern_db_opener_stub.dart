// Web stub for the tavern local SQLite store. The browser has no dart:ffi
// file DB; character/tavern persistence is an explicit unavailable state on
// web, never a silent in-memory fake.
import 'package:sqlite3/common.dart';

CommonDatabase openTavernFile(String path) =>
    throw UnsupportedError('本地角色库（SQLite）在浏览器端不可用');

CommonDatabase openTavernMemory() =>
    throw UnsupportedError('本地角色库（SQLite）在浏览器端不可用');

CommonDatabase openTavernReadOnly(String path) =>
    throw UnsupportedError('本地角色库（SQLite）在浏览器端不可用');

Future<void> runTavernBackup(dynamic source, dynamic target, {int nPage = 1024}) =>
    throw UnsupportedError('本地角色库备份（SQLite backup API）在浏览器端不可用');
