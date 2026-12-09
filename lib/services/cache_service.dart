import 'dart:convert';

import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../data/app_data.dart';
import '../models/saved_item.dart';
import '../models/waste.dart';

class CacheService {
  Future<Database> _database() async => openDatabase(join(await getDatabasesPath(), 'ecoshield.db'), version: 2, onCreate: (db, _) async { await db.execute('CREATE TABLE cache_entries (cache_key TEXT PRIMARY KEY, payload TEXT NOT NULL, saved_at INTEGER NOT NULL)'); await _createSavedItemsTable(db); }, onUpgrade: (db, oldVersion, _) async { if (oldVersion < 2) await _createSavedItemsTable(db); });
  Future<void> _createSavedItemsTable(DatabaseExecutor db) => db.execute('CREATE TABLE IF NOT EXISTS saved_items (id TEXT PRIMARY KEY, type TEXT NOT NULL, title TEXT NOT NULL, subtitle TEXT NOT NULL, details TEXT NOT NULL, saved_at INTEGER NOT NULL)');

  Future<void> cacheReferenceData() async {
    final db = await _database();
    final payload = jsonEncode({'waste': wasteItems.map((item) => {'name': item.name, 'category': item.category, 'tip': item.tip}).toList(), 'points': recyclingPoints.map((point) => {'name': point.name, 'address': point.address, 'latitude': point.latitude, 'longitude': point.longitude}).toList()});
    await db.insert('cache_entries', {'cache_key': 'waste_and_points', 'payload': payload, 'saved_at': DateTime.now().millisecondsSinceEpoch}, conflictAlgorithm: ConflictAlgorithm.replace);
    await db.close();
  }

  Future<void> saveWaste(Waste item) => _save(SavedItem(id: 'waste-${item.name}', type: 'waste', title: item.name, subtitle: item.category, details: item.tip, savedAt: DateTime.now()));
  Future<void> savePoint(RecyclingPoint point) => _save(SavedItem(id: 'point-${point.name}', type: 'point', title: point.name, subtitle: point.address, details: 'Accepted materials: ${point.accepts.join(', ')}', savedAt: DateTime.now()));
  Future<void> _save(SavedItem item) async { final db = await _database(); await db.insert('saved_items', {'id': item.id, 'type': item.type, 'title': item.title, 'subtitle': item.subtitle, 'details': item.details, 'saved_at': item.savedAt.millisecondsSinceEpoch}, conflictAlgorithm: ConflictAlgorithm.replace); await db.close(); }
  Future<List<SavedItem>> savedItems(String type) async { final db = await _database(); final rows = await db.query('saved_items', where: 'type = ?', whereArgs: [type], orderBy: 'saved_at DESC'); await db.close(); return rows.map(SavedItem.fromMap).toList(); }
  Future<bool> isSaved(String id) async { final db = await _database(); final rows = await db.query('saved_items', columns: ['id'], where: 'id = ?', whereArgs: [id], limit: 1); await db.close(); return rows.isNotEmpty; }
  Future<void> removeSaved(String id) async { final db = await _database(); await db.delete('saved_items', where: 'id = ?', whereArgs: [id]); await db.close(); }
}
