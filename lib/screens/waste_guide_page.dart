import 'package:flutter/material.dart';

import '../data/app_data.dart';
import '../models/waste.dart';
import '../services/cache_service.dart';
import '../theme.dart';
import '../widgets/waste_guide_card.dart';

class WasteGuidePage extends StatefulWidget {
  const WasteGuidePage({super.key});
  @override State<WasteGuidePage> createState() => _WasteGuidePageState();
}

class _WasteGuidePageState extends State<WasteGuidePage> {
  final _cache = CacheService();
  final _searchController = TextEditingController();
  final _pageController = PageController(viewportFraction: .88);
  final Set<String> _savedIds = {};
  String _query = '';
  String _category = 'All';
  int _page = 0;

  @override void initState() { super.initState(); _loadSaved(); }
  @override void dispose() { _searchController.dispose(); _pageController.dispose(); super.dispose(); }
  Future<void> _loadSaved() async { final items = await _cache.savedItems('waste'); if (mounted) setState(() => _savedIds.addAll(items.map((item) => item.id))); }

  @override
  Widget build(BuildContext context) {
    final categories = ['All', ...wasteItems.map((item) => item.category.split(' ').first).toSet()];
    final filtered = wasteItems.where((item) => (_category == 'All' || item.category.startsWith(_category)) && item.name.toLowerCase().contains(_query.toLowerCase())).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Waste Guide')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          const Text('Popular Waste Guides', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: ink)),
          const SizedBox(height: 5),
          const Text('Swipe to explore commonly searched items.', style: TextStyle(color: muted)),
          const SizedBox(height: 16),
          SizedBox(
            height: 260,
            child: PageView.builder(
              controller: _pageController,
              itemCount: wasteItems.length,
              onPageChanged: (value) => setState(() => _page = value),
              itemBuilder: (context, index) => Padding(padding: const EdgeInsets.only(right: 12), child: _guideCard(wasteItems[index], popular: true)),
            ),
          ),
          const SizedBox(height: 10),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(wasteItems.length, (index) => AnimatedContainer(duration: const Duration(milliseconds: 200), width: _page == index ? 20 : 7, height: 7, margin: const EdgeInsets.symmetric(horizontal: 3), decoration: BoxDecoration(color: _page == index ? green : sage, borderRadius: BorderRadius.circular(6))))),
          const SizedBox(height: 30),
          const Text('All Waste Guides', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: ink)),
          const SizedBox(height: 12),
          TextField(controller: _searchController, onChanged: (value) => setState(() => _query = value), decoration: InputDecoration(hintText: 'Search for an item...', prefixIcon: const Icon(Icons.search), filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none))),
          const SizedBox(height: 12),
          SizedBox(height: 38, child: ListView.separated(scrollDirection: Axis.horizontal, itemCount: categories.length, separatorBuilder: (_, _) => const SizedBox(width: 8), itemBuilder: (context, index) { final category = categories[index]; return ChoiceChip(label: Text(category), selected: _category == category, onSelected: (_) => setState(() => _category = category)); })),
          const SizedBox(height: 14),
          if (filtered.isEmpty) const Padding(padding: EdgeInsets.all(28), child: Column(children: [Icon(Icons.search_off, size: 46, color: muted), SizedBox(height: 10), Text('No items found', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)), Text('Try a different name or category.', textAlign: TextAlign.center, style: TextStyle(color: muted))])) else ...filtered.map(_guideCard),
          const SizedBox(height: 12),
          Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: const Color(0xFFE6F4EA), borderRadius: BorderRadius.circular(16)), child: const Row(children: [Icon(Icons.wifi_off, color: green), SizedBox(width: 10), Expanded(child: Text('Saved guides remain available without an internet connection.', style: TextStyle(fontWeight: FontWeight.w600)))])),
        ],
      ),
    );
  }

  Widget _guideCard(Waste item, {bool popular = false}) => WasteGuideCard(
    item: item,
    saved: _savedIds.contains('waste-${item.name}'),
    onSave: () => _save(item),
    popular: popular,
    showTip: true,
  );

  Future<void> _save(Waste item) async { await _cache.saveWaste(item); if (!mounted) return; setState(() => _savedIds.add('waste-${item.name}')); ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${item.name} saved for offline.'))); }
}
