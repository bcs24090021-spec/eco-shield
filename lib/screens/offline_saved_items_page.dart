import 'package:flutter/material.dart';
import '../models/saved_item.dart';
import '../models/waste.dart';
import 'waste_guide_detail_page.dart';
import '../services/cache_service.dart';
import '../theme.dart';

class OfflineSavedItemsPage extends StatefulWidget {
  const OfflineSavedItemsPage({super.key});
  @override State<OfflineSavedItemsPage> createState() => _OfflineSavedItemsPageState();
}

class _OfflineSavedItemsPageState extends State<OfflineSavedItemsPage> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);
  final _cache = CacheService();
  int _refresh = 0;
  @override void dispose() { _tabs.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Offline Saved Items'), bottom: TabBar(controller: _tabs, tabs: const [Tab(text: 'Waste Guide'), Tab(text: 'Recycling Points')])), body: Column(children: [Container(width: double.infinity, margin: const EdgeInsets.fromLTRB(16, 14, 16, 0), padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0xFFE6F4EA), borderRadius: BorderRadius.circular(12)), child: const Row(children: [Icon(Icons.wifi_off, color: green), SizedBox(width: 10), Expanded(child: Text("You're offline. Showing saved information.", style: TextStyle(fontWeight: FontWeight.w600)))])), Expanded(child: TabBarView(controller: _tabs, children: [_savedList('waste'), _savedList('point')]))]));
  Widget _savedList(String type) => FutureBuilder<List<SavedItem>>(
    key: ValueKey('$type-$_refresh'),
    future: _cache.savedItems(type),
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
      final List<SavedItem> items = snapshot.data ?? <SavedItem>[];
      if (items.isEmpty) return _emptyState();
      return RefreshIndicator(
        onRefresh: () async => setState(() => _refresh++),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: items.map<Widget>((item) => _savedCard(item)).toList(),
        ),
      );
    },
  );

  Widget _emptyState() => const Center(child: Padding(padding: EdgeInsets.all(32), child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.bookmark_border, size: 56, color: green), SizedBox(height: 12), Text('No saved items yet', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: ink)), SizedBox(height: 8), Text('Connect to the internet and save items to view them offline.', textAlign: TextAlign.center, style: TextStyle(color: muted))])));

  Widget _savedCard(SavedItem item) => Card(child: ListTile(
    onTap: item.type == 'waste'
        ? () => WasteGuideDetailPage.open(
              context,
              Waste(item.title, item.subtitle, item.details, Icons.recycling, green),
            )
        : null,
    leading: Icon(item.type == 'waste' ? Icons.recycling_outlined : Icons.location_on_outlined, color: green), title: Text(item.title, style: const TextStyle(fontWeight: FontWeight.w800)), subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(item.subtitle), const SizedBox(height: 3), Text(item.details)]), isThreeLine: true, trailing: IconButton(icon: const Icon(Icons.bookmark_remove_outlined), tooltip: 'Remove saved item', onPressed: () async { await _cache.removeSaved(item.id); if (mounted) setState(() => _refresh++); })));
}
