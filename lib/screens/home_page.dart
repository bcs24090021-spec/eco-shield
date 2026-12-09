import 'package:flutter/material.dart';
import '../data/app_data.dart';
import '../theme.dart';
import '../widgets/action_card.dart';
import '../widgets/home_waste_guide_section.dart';
import '../widgets/waste_tile.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.onGuide, required this.onFinder, required this.onCheck, required this.onSavedItems});
  final VoidCallback onGuide;
  final VoidCallback onFinder;
  final VoidCallback onCheck;
  final VoidCallback onSavedItems;
  @override State<HomePage> createState() => _HomePageState();
}
class _HomePageState extends State<HomePage> {
  String _search = '';
  @override Widget build(BuildContext context) {
    final matches = wasteItems.where((item) => item.name.toLowerCase().contains(_search.toLowerCase()));
    return ListView(padding: const EdgeInsets.fromLTRB(20, 18, 20, 28), children: [
      Row(children: [const CircleAvatar(backgroundColor: Colors.transparent, child: Padding(padding: EdgeInsets.all(2), child: Image(image: AssetImage('assets/images/ecoshield_logo.png')))), const SizedBox(width: 10), const Expanded(child: Text('EcoShield Sibu', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: ink))), IconButton(onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No new notifications.'))), tooltip: 'Notifications', icon: const Icon(Icons.notifications_none))]),
      const SizedBox(height: 26), Text("Hello! Let's recycle better.", style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800, color: ink)), const SizedBox(height: 6), const Text('Find the right way to dispose of everyday waste in Sibu.', style: TextStyle(color: muted)), const SizedBox(height: 22),
      const _RecyclingHero(), const SizedBox(height: 22),
      TextField(onChanged: (value) => setState(() => _search = value), decoration: InputDecoration(hintText: 'Search an item, e.g. plastic bottle', prefixIcon: const Icon(Icons.search), filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none))),
      if (_search.isNotEmpty) ...[const SizedBox(height: 10), if (matches.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Column(children: [Icon(Icons.search_off, size: 42, color: muted), SizedBox(height: 8), Text('No items found', style: TextStyle(fontWeight: FontWeight.w700)), Text('Try a different name or check your spelling.', textAlign: TextAlign.center)])) else ...matches.map((item) => WasteTile(item: item))],
      const SizedBox(height: 24), Row(children: [Expanded(child: ActionCard(icon: Icons.map_outlined, title: 'Find recycling\npoints', color: green, onTap: widget.onFinder)), const SizedBox(width: 12), Expanded(child: ActionCard(icon: Icons.camera_alt_outlined, title: 'Check my\nitem', color: ink, onTap: widget.onCheck))]), const SizedBox(height: 28),
      OutlinedButton.icon(onPressed: widget.onSavedItems, icon: const Icon(Icons.bookmarks_outlined), label: const Text('Offline Saved Items')), const SizedBox(height: 18),
      HomeWasteGuideSection(onViewAll: widget.onGuide), const SizedBox(height: 18),
      Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: const Color(0xFFE6F4EA), borderRadius: BorderRadius.circular(20)), child: const Row(children: [Icon(Icons.wifi_off, color: green), SizedBox(width: 12), Expanded(child: Text("You're offline? Saved guide and recycling points remain available.", style: TextStyle(color: ink, fontWeight: FontWeight.w700)))])),
    ]);
  }
}

class _RecyclingHero extends StatelessWidget {
  const _RecyclingHero();
  @override Widget build(BuildContext context) => Container(
    height: 174,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(color: green, borderRadius: BorderRadius.circular(24)),
    child: Stack(children: [
      Positioned(right: -20, bottom: -20, child: Opacity(opacity: .96, child: Image.asset('assets/images/manifying-recycling.png', height: 202, fit: BoxFit.contain))),
      const Positioned(left: 18, top: 20, right: 150, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.eco_outlined, color: lime, size: 20), SizedBox(width: 6), Text('EVERYDAY IMPACT', style: TextStyle(color: lime, fontWeight: FontWeight.w800, fontSize: 11, letterSpacing: .7))]), SizedBox(height: 10), Text('One small habit can make Sibu cleaner.', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 20, height: 1.15)), SizedBox(height: 9), Text('Start by sorting one item today.', style: TextStyle(color: Color(0xFFE2F4E8), fontSize: 13))])),
      Positioned(left: 18, bottom: 17, child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), decoration: BoxDecoration(color: Colors.white.withValues(alpha: .18), borderRadius: BorderRadius.circular(99)), child: const Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.recycling, color: Colors.white, size: 15), SizedBox(width: 5), Text('Reduce  •  Reuse  •  Recycle', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700))]))),
    ]),
  );
}
