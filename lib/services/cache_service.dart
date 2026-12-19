import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/app_data.dart';
import '../models/saved_item.dart';
import '../models/waste.dart';

class CacheService {
  static const _recyclingDirectoryVersion = 3;

  static String get activeOwnerId {
    final userId = Supabase.instance.client.auth.currentSession?.user.id;

    return userId == null ? 'guest' : 'user:$userId';
  }

  Future<Database> _database() async => openDatabase(
    join(await getDatabasesPath(), 'ecoshield.db'),
    version: 3,
    onCreate: (db, _) async {
      await db.execute(
        'CREATE TABLE cache_entries ('
        'cache_key TEXT PRIMARY KEY, '
        'payload TEXT NOT NULL, '
        'saved_at INTEGER NOT NULL)',
      );

      await _createSavedItemsTable(db);
    },
    onUpgrade: (db, oldVersion, _) async {
      if (oldVersion < 3) {
        await db.execute('DROP TABLE IF EXISTS saved_items');
        await _createSavedItemsTable(db);
      }
    },
  );

  Future<void> _createSavedItemsTable(DatabaseExecutor db) => db.execute(
    'CREATE TABLE IF NOT EXISTS saved_items ('
    'owner_id TEXT NOT NULL, '
    'id TEXT NOT NULL, '
    'type TEXT NOT NULL, '
    'title TEXT NOT NULL, '
    'subtitle TEXT NOT NULL, '
    'details TEXT NOT NULL, '
    'saved_at INTEGER NOT NULL, '
    'PRIMARY KEY (owner_id, id))',
  );

  Future<void> cacheReferenceData() async {
    final db = await _database();

    final payload = jsonEncode({
      'recycling_directory_version': _recyclingDirectoryVersion,
      'waste': wasteItems
          .map(
            (item) => {
              'name': item.name,
              'category': item.category,
              'tip': item.tip,
              'color': item.color.toARGB32(),
            },
          )
          .toList(),
      'points': recyclingPoints
          .map(
            (point) => {
              'name': point.name,
              'address': point.address,
              'latitude': point.latitude,
              'longitude': point.longitude,
              'accepts': point.accepts,
              'phoneNumber': point.phoneNumber,
              'operatorMapUrl': point.operatorMapUrl,
              'googlePlaceId': point.googlePlaceId,
            },
          )
          .toList(),
    });

    await db.insert('cache_entries', {
      'cache_key': 'waste_and_points',
      'payload': payload,
      'saved_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> saveWaste(Waste item) => _save(
    SavedItem(
      id: 'waste-${item.name}',
      type: 'waste',
      title: item.name,
      subtitle: item.category,
      details: item.tip,
      savedAt: DateTime.now(),
    ),
  );

  Future<void> savePoint(RecyclingPoint point) => _save(
    SavedItem(
      id: 'point-${point.name}',
      type: 'point',
      title: point.name,
      subtitle: point.address,
      details: 'Accepted materials: ${point.accepts.join(', ')}',
      savedAt: DateTime.now(),
    ),
  );

  Future<void> _save(SavedItem item) async {
    final owner = activeOwnerId;
    final db = await _database();

    await db.insert('saved_items', {
      'owner_id': owner,
      'id': item.id,
      'type': item.type,
      'title': item.title,
      'subtitle': item.subtitle,
      'details': item.details,
      'saved_at': item.savedAt.millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<SavedItem>> savedItems(String type) async {
    final owner = activeOwnerId;
    final db = await _database();

    final rows = await db.query(
      'saved_items',
      where: 'owner_id = ? AND type = ?',
      whereArgs: [owner, type],
      orderBy: 'saved_at DESC',
    );

    return rows.map(SavedItem.fromMap).toList();
  }

  Future<bool> isSaved(String id) async {
    final owner = activeOwnerId;
    final db = await _database();

    final rows = await db.query(
      'saved_items',
      columns: ['id'],
      where: 'owner_id = ? AND id = ?',
      whereArgs: [owner, id],
      limit: 1,
    );

    return rows.isNotEmpty;
  }

  Future<bool> loadReferenceData() async {
    final db = await _database();

    final rows = await db.query(
      'cache_entries',
      where: 'cache_key = ?',
      whereArgs: ['waste_and_points'],
      limit: 1,
    );

    if (rows.isEmpty) return false;

    final data =
        jsonDecode(rows.first['payload'] as String) as Map<String, dynamic>;

    final cachedWaste = (data['waste'] as List).map<Waste>((item) {
      final category = item['category'] as String;

      return Waste(
        item['name'] as String,
        category,
        item['tip'] as String,
        _wasteIcon(category),
        Color(item['color'] as int? ?? 0xFF2E7D32),
      );
    }).toList();

    final cachedPoints = (data['points'] as List).map<RecyclingPoint>((point) {
      return RecyclingPoint(
        point['name'] as String,
        point['address'] as String,
        List<String>.from(point['accepts'] ?? []),
        (point['latitude'] as num).toDouble(),
        (point['longitude'] as num).toDouble(),
        point['phoneNumber'] as String? ?? 'Not listed',
        operatorMapUrl: point['operatorMapUrl'] as String?,
        googlePlaceId: point['googlePlaceId'] as String?,
      );
    }).toList();

    wasteItems = cachedWaste;
    // Older builds cached a different set of centres and pin coordinates.
    if (data['recycling_directory_version'] == _recyclingDirectoryVersion) {
      recyclingPoints = cachedPoints;
    }

    return true;
  }

  IconData _wasteIcon(String category) {
    final value = category.toLowerCase();

    if (value.contains('plastic') || value.contains('metal')) {
      return Icons.local_drink_outlined;
    }

    if (value.contains('paper')) {
      return Icons.inventory_2_outlined;
    }

    if (value.contains('compost') || value.contains('food')) {
      return Icons.restaurant_outlined;
    }

    return Icons.recycling;
  }

  Future<void> removeSaved(String id) async {
    final owner = activeOwnerId;
    final db = await _database();

    await db.delete(
      'saved_items',
      where: 'owner_id = ? AND id = ?',
      whereArgs: [owner, id],
    );
  }
}
