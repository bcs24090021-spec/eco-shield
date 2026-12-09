import 'package:flutter/material.dart';
import '../data/app_data.dart';
import '../models/waste.dart';
import '../services/cache_service.dart';
import '../theme.dart';

class HomeWasteGuideSection extends StatefulWidget {
  const HomeWasteGuideSection({super.key, required this.onViewAll});
  final VoidCallback onViewAll;
  @override State<HomeWasteGuideSection> createState() => _HomeWasteGuideSectionState();
}

class _HomeWasteGuideSectionState extends State<HomeWasteGuideSection> {
  final _cache = CacheService();
  final _savedIds = <String>{};
  String _query = '';
  String _category = 'All';
  int _page = 0;

  @override void initState() { super.initState(); _loadSaved(); }
  Future<void> _loadSaved() async { final items = await _cache.savedItems('waste'); if (mounted) setState(() => _savedIds.addAll(items.map((item) => item.id))); }

  @override Widget build(BuildContext context) {
    final categories = ['All', ...wasteItems.map((item) => item.category.split(' ').first).toSet()];
    final filtered = wasteItems.where((item) => (_category == 'All' || item.category.startsWith(_category)) && item.name.toLowerCase().contains(_query.toLowerCase())).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('Popular Waste Guides', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, color: ink)), TextButton(onPressed: widget.onViewAll, child: const Text('Full guide'))]),
      const Text('Swipe to explore common items.', style: TextStyle(color: muted)),
      const SizedBox(height: 12),
      SizedBox(height: 180, child: PageView.builder(itemCount: wasteItems.length, onPageChanged: (value) => setState(() => _page = value), itemBuilder: (context, index) { final item = wasteItems[index]; final saved = _savedIds.contains('waste-' + item.name); return Padding(padding: const EdgeInsets.only(right: 10), child: Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: item.color.withValues(alpha: .13), borderRadius: BorderRadius.circular(20)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Align(alignment: Alignment.topRight, child: IconButton(onPressed: () => _save(item), icon: Icon(saved ? Icons.bookmark : Icons.bookmark_add_outlined, color: saved ? Colors.black : ink))), Icon(item.icon, color: item.color, size: 42), const Spacer(), Text(item.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)), Text(item.category, style: TextStyle(color: item.color, fontWeight: FontWeight.w700))]))); })),
      const SizedBox(height: 8),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(wasteItems.length, (index) => Container(width: _page == index ? 16 : 6, height: 6, margin: const EdgeInsets.symmetric(horizontal: 3), decoration: BoxDecoration(color: _page == index ? green : sage, borderRadius: BorderRadius.circular(4))))),
      const SizedBox(height: 24),
      const Text('All Waste Guides', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: ink)),
      const SizedBox(height: 10),
      TextField(onChanged: (value) => setState(() => _query = value), decoration: InputDecoration(hintText: 'Search for an item...', prefixIcon: const Icon(Icons.search), filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none))),
      const SizedBox(height: 10),
      SizedBox(height: 36, child: ListView.separated(scrollDirection: Axis.horizontal, itemCount: categories.length, separatorBuilder: (_, _) => const SizedBox(width: 8), itemBuilder: (context, index) => ChoiceChip(label: Text(categories[index]), selected: _category == categories[index], onSelected: (_) => setState(() => _category = categories[index])))),
      const SizedBox(height: 10),
      if (filtered.isEmpty) const Padding(padding: EdgeInsets.all(20), child: Center(child: Text('No items found. Try another search.', style: TextStyle(color: muted)))) else ...filtered.map((item) { final saved = _savedIds.contains('waste-' + item.name); return Card(child: ListTile(leading: Icon(item.icon, color: item.color), title: Text(item.name, style: const TextStyle(fontWeight: FontWeight.w800)), subtitle: Text(item.category), trailing: IconButton(onPressed: () => _save(item), icon: Icon(saved ? Icons.bookmark : Icons.bookmark_add_outlined, color: saved ? Colors.black : null)))); }),
    ]);
  }

  Future<void> _save(Waste item) async { await _cache.saveWaste(item); if (!mounted) return; setState(() => _savedIds.add('waste-' + item.name)); ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(item.name + ' saved for offline.'))); }
}
