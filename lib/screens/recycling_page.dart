import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../data/app_data.dart';
import '../models/waste.dart';
import '../services/cache_service.dart';
import '../services/location_service.dart';
import '../theme.dart';

class RecyclingPage extends StatefulWidget {
  const RecyclingPage({super.key});
  @override State<RecyclingPage> createState() => _RecyclingPageState();
}

class _RecyclingPageState extends State<RecyclingPage> {
  final _cache = CacheService();
  final _locationService = LocationService();
  final Set<String> _savedIds = {};
  List<RecyclingPoint> _points = recyclingPoints.map((point) {
    return RecyclingPoint(
      point.name,
      point.address,
      'Distance unavailable',
      point.accepts,
      point.latitude,
      point.longitude,
      point.phoneNumber,
    );
  }).toList();
  bool _showMap = true;
  String? _navigatingPointName;

  @override
  void initState() {
    super.initState();
    _loadSaved();
    _calculateDistances();
  }

  Future<void> _calculateDistances() async {
    try {
      final position =
      await _locationService.currentPosition();

      final sortedPoints = [...recyclingPoints];

      double distanceTo(RecyclingPoint point) {
        return Geolocator.distanceBetween(
          position.latitude,
          position.longitude,
          point.latitude,
          point.longitude,
        );
      }

      sortedPoints.sort(
            (a, b) => distanceTo(a).compareTo(distanceTo(b)),
      );

      final updatedPoints = sortedPoints.map((point) {
        final distanceKm = distanceTo(point) / 1000;

        return RecyclingPoint(
          point.name,
          point.address,
          '${distanceKm.toStringAsFixed(1)} km',
          point.accepts,
          point.latitude,
          point.longitude,
          point.phoneNumber,
        );
      }).toList();

      if (!mounted) return;

      setState(() {
        _points = updatedPoints;
      });
    } catch (error) {
      debugPrint('Location unavailable: $error');

      if (!mounted) return;

      setState(() {
        _points = recyclingPoints.map((point) {
          return RecyclingPoint(
            point.name,
            point.address,
            'Distance unavailable',
            point.accepts,
            point.latitude,
            point.longitude,
            point.phoneNumber,
          );
        }).toList();
      });
    }
  }


  Future<void> _loadSaved() async { final items = await _cache.savedItems('point'); if (mounted) setState(() => _savedIds.addAll(items.map((item) => item.id))); }

  @override Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(20), children: [
    _header(), const SizedBox(height: 18),
    SegmentedButton<bool>(segments: const [ButtonSegment(value: true, icon: Icon(Icons.map_outlined), label: Text('Map')), ButtonSegment(value: false, icon: Icon(Icons.format_list_bulleted), label: Text('List'))], selected: {_showMap}, onSelectionChanged: (value) => setState(() => _showMap = value.first)),
    if (_showMap) ...[const SizedBox(height: 14), SizedBox(height: 250, child: ClipRRect(borderRadius: BorderRadius.circular(22), child: FlutterMap(options: const MapOptions(initialCenter: LatLng(2.3040, 111.8240), initialZoom: 12), children: [TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'com.example.ecoshield'), MarkerLayer(markers: _points.map(_namedMarker).toList())])))],
    const SizedBox(height: 18), ..._points.map(_pointCard),
  ]);

  Marker _namedMarker(RecyclingPoint point) => Marker(point: LatLng(point.latitude, point.longitude), width: 148, height: 60, alignment: Alignment.topCenter, child: Column(mainAxisSize: MainAxisSize.min, children: [Container(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 4, offset: Offset(0, 1))]), child: Text(point.name, maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, height: 1.1))), const Icon(Icons.location_pin, color: Color(0xFFE8503B), size: 30)]));
  Widget _header() => SizedBox(height: 178, child: Stack(children: [Positioned(right: -24, top: -8, child: Image.asset('assets/images/recycling-center.png', width: 255, height: 190, fit: BoxFit.contain)), const Positioned(left: 0, top: 18, right: 164, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.location_on_outlined, color: green, size: 20), SizedBox(width: 5), Text('FIND A CENTRE', style: TextStyle(color: green, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: .6))]), SizedBox(height: 9), Text('Recycling\nPoints', style: TextStyle(color: ink, fontSize: 29, fontWeight: FontWeight.w800, height: 1.0)), SizedBox(height: 8), Text('Locate, save and contact a centre near you.', style: TextStyle(color: muted, fontSize: 13, height: 1.3))])), const Positioned(left: 0, bottom: 8, child: Row(children: [Icon(Icons.map_outlined, color: green, size: 16), SizedBox(width: 5), Text('Map • List • Navigate', style: TextStyle(color: green, fontSize: 12, fontWeight: FontWeight.w700))]))]));
  Widget _pointCard(RecyclingPoint point) { final id = 'point-${point.name}'; final saved = _savedIds.contains(id); final navigating = _navigatingPointName == point.name; return Card(color: Colors.white, elevation: 0, margin: const EdgeInsets.only(bottom: 10), child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [const Icon(Icons.location_on, color: green), const SizedBox(width: 8), Expanded(child: Text(point.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))), Text(point.distance, style: const TextStyle(color: green, fontWeight: FontWeight.w800)), IconButton(icon: Icon(saved ? Icons.bookmark : Icons.bookmark_add_outlined, color: saved ? Colors.black : null), tooltip: saved ? 'Saved for offline' : 'Save for offline', onPressed: () => _savePoint(point, id))]), const SizedBox(height: 6), Text(point.address), const SizedBox(height: 10), Align(alignment: Alignment.centerRight, child: FilledButton.tonalIcon(onPressed: navigating ? null : () => _navigateTo(point), icon: navigating ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.directions), label: Text(navigating ? 'Opening maps...' : 'Navigate here'))), const SizedBox(height: 12), Wrap(spacing: 6, children: point.accepts.map((item) => Chip(label: Text(item), visualDensity: VisualDensity.compact)).toList())]))); }
  Future<void> _savePoint(RecyclingPoint point, String id) async { await _cache.savePoint(point); if (!mounted) return; setState(() => _savedIds.add(id)); ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${point.name} saved for offline.'))); }
  Future<void> _navigateTo(RecyclingPoint point) async { setState(() => _navigatingPointName = point.name); try { await _locationService.currentPosition(); final destination = '${point.name}, ${point.address}, Sarawak, Malaysia'; final googleNavigation = Uri.parse('google.navigation:q=${Uri.encodeComponent(destination)}&mode=d'); final opened = await launchUrl(googleNavigation, mode: LaunchMode.externalApplication); if (!opened) { final mapsFallback = Uri.https('www.google.com', '/maps/dir/', {'api': '1', 'destination': destination, 'travelmode': 'driving'}); if (!await launchUrl(mapsFallback, mode: LaunchMode.externalApplication) && mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Unable to open Google Maps.'))); } } catch (_) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Location permission is required to start navigation.'))); } finally { if (mounted) setState(() => _navigatingPointName = null); } }
}
