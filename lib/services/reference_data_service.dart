
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/waste.dart';

class ReferenceDataService {
  final SupabaseClient _client = Supabase.instance.client;

  Future<List<Waste>> fetchWasteItems() async {
    final rows = await _client
        .from('waste_items')
        .select()
        .order('name')
        .timeout(const Duration(seconds: 15));

    return rows.map<Waste>((row) {
      final category = row['category'] as String;

      return Waste(
        row['name'] as String,
        category,
        row['disposal_instruction'] as String,
        _categoryIcon(category),
        _categoryColor(category),
      );
    }).toList();
  }

  Future<List<RecyclingPoint>> fetchRecyclingPoints() async {
    final rows = await _client
        .from('recycling_points')
        .select()
        .order('name')
        .timeout(const Duration(seconds: 15));

    return rows.map<RecyclingPoint>((row) {
      return RecyclingPoint(
        row['name'] as String,
        row['address'] as String,
        List<String>.from(row['accepted_materials'] ?? []),
        (row['latitude'] as num).toDouble(),
        (row['longitude'] as num).toDouble(),
        row['phone_number'] as String? ?? 'Not listed',
        operatorMapUrl: row['operator_map_url'] as String?,
        googlePlaceId: row['google_place_id'] as String?,
      );
    }).toList();
  }

  IconData _categoryIcon(String category) {
    final value = category.toLowerCase();

    if (value.contains('plastic')) {
      return Icons.local_drink_outlined;
    }
    if (value.contains('paper')) {
      return Icons.inventory_2_outlined;
    }
    if (value.contains('metal')) {
      return Icons.local_drink_outlined;
    }
    if (value.contains('compost') || value.contains('food')) {
      return Icons.restaurant_outlined;
    }

    return Icons.recycling;
  }

  Color _categoryColor(String category) {
    final value = category.toLowerCase();

    if (value.contains('plastic')) {
      return const Color(0xFF1876B8);
    }
    if (value.contains('paper')) {
      return const Color(0xFFB87832);
    }
    if (value.contains('metal')) {
      return const Color(0xFF66727A);
    }
    if (value.contains('compost') || value.contains('food')) {
      return const Color(0xFF54973D);
    }

    return const Color(0xFF2E7D32);
  }
}
