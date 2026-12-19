import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/centre_distance.dart';
import '../models/waste.dart';
import '../services/cache_service.dart';
import '../services/location_service.dart';
import '../theme.dart';

class RecyclingPage extends StatefulWidget {
  const RecyclingPage({super.key, required this.points});

  final List<RecyclingPoint> points;

  @override
  State<RecyclingPage> createState() => _RecyclingPageState();
}

class _RecyclingPageState extends State<RecyclingPage> {
  final _cache = CacheService();
  final _locationService = LocationService();
  final _savedIds = <String>{};
  Position? _position;
  bool _showMap = true;
  bool _locating = false;
  String? _navigatingPointName;

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    final items = await _cache.savedItems('point');
    if (mounted) setState(() => _savedIds.addAll(items.map((item) => item.id)));
  }

  Future<Position?> _requestPosition() async {
    if (_locating) return null;
    setState(() {
      _locating = true;
      _position = null;
    });
    try {
      final position = await _locationService.currentPosition();
      if (!mounted) return null;
      setState(() => _position = position);
      return position;
    } on PermissionDeniedException {
      _showMessage(
        'Allow location access to find nearby centres and get directions.',
        SnackBarAction(
          label: 'App settings',
          onPressed: Geolocator.openAppSettings,
        ),
      );
    } on LocationServiceDisabledException {
      _showMessage(
        'Turn on your device’s location services and try again.',
        SnackBarAction(
          label: 'Settings',
          onPressed: Geolocator.openLocationSettings,
        ),
      );
    } catch (error) {
      debugPrint('Location unavailable: $error');
      _showMessage('Could not find your current location. Try again.');
    } finally {
      if (mounted) setState(() => _locating = false);
    }
    return null;
  }

  void _showMessage(String message, [SnackBarAction? action]) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message), action: action));
  }

  @override
  Widget build(BuildContext context) {
    final centres = CentreDistance.fromPosition(widget.points, _position);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _header(),
        const SizedBox(height: 18),
        OutlinedButton.icon(
          onPressed: _locating || _navigatingPointName != null
              ? null
              : _requestPosition,
          icon: const Icon(Icons.my_location),
          label: Text(
            _locating
                ? 'Finding your location…'
                : _position == null
                ? 'Use my location'
                : 'Refresh my location',
          ),
        ),
        const SizedBox(height: 10),
        if (centres.isEmpty)
          const Text(
            'No recycling points available.',
            style: TextStyle(color: muted),
          ),
        if (centres.firstOrNull?.isFarAway == true)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Text(
              'Your device reports a location at least 100 km from Sibu’s '
              'nearest centre. If you’re in Sibu, check your GPS or emulator '
              'location and tap Refresh my location.',
              style: TextStyle(color: Color(0xFF904600)),
            ),
          ),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(
              value: true,
              icon: Icon(Icons.map_outlined),
              label: Text('Map'),
            ),
            ButtonSegment(
              value: false,
              icon: Icon(Icons.format_list_bulleted),
              label: Text('List'),
            ),
          ],
          selected: {_showMap},
          onSelectionChanged: (value) => setState(() => _showMap = value.first),
        ),
        if (_showMap) ...[const SizedBox(height: 14), _map(widget.points)],
        const SizedBox(height: 18),
        if (_position != null && centres.isNotEmpty)
          const Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: Text(
              'Approximate straight-line distances from your location',
              style: TextStyle(color: muted, fontSize: 13),
            ),
          ),
        for (final centre in centres) _pointCard(centre),
      ],
    );
  }

  Widget _map(List<RecyclingPoint> points) {
    final position = _position;
    final pins = [
      for (final point in points) LatLng(point.latitude, point.longitude),
    ];
    return SizedBox(
      height: 250,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: FlutterMap(
          options: MapOptions(
            initialCenter: pins.firstOrNull ?? const LatLng(2.308, 111.844),
            initialZoom: 15,
            initialCameraFit: pins.length < 2
                ? null
                : CameraFit.coordinates(
                    coordinates: pins,
                    padding: const EdgeInsets.all(32),
                    maxZoom: 16,
                  ),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.ecoshield',
            ),
            MarkerLayer(
              markers: [
                ...points.map(_centreMarker),
                if (position != null)
                  Marker(
                    point: LatLng(position.latitude, position.longitude),
                    child: const Tooltip(
                      message: 'Your location',
                      child: Icon(Icons.my_location, color: Colors.blueAccent),
                    ),
                  ),
              ],
            ),
            SimpleAttributionWidget(
              source: const Text('OpenStreetMap contributors'),
              onTap: () =>
                  launchUrl(Uri.https('www.openstreetmap.org', '/copyright')),
            ),
          ],
        ),
      ),
    );
  }

  Marker _centreMarker(RecyclingPoint point) => Marker(
    point: LatLng(point.latitude, point.longitude),
    width: 40,
    height: 40,
    alignment: Alignment.topCenter,
    child: Semantics(
      label: 'Select ${point.name}',
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _selectPoint(point),
        child: const Icon(
          Icons.location_pin,
          color: Color(0xFFE8503B),
          size: 36,
        ),
      ),
    ),
  );

  Future<void> _selectPoint(RecyclingPoint point) async {
    final operatorMapUrl = point.operatorMapUrl;
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                point.name,
                style: Theme.of(sheetContext).textTheme.titleLarge,
              ),
              Text(point.address),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FilledButton.icon(
                    onPressed: () => Navigator.pop(sheetContext, 'directions'),
                    icon: const Icon(Icons.directions),
                    label: const Text('Navigate here'),
                  ),
                  if (operatorMapUrl != null)
                    TextButton.icon(
                      onPressed: () =>
                          Navigator.pop(sheetContext, 'operatorMap'),
                      icon: const Icon(Icons.open_in_new),
                      label: const Text('View on Google Maps'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted) return;
    if (action == 'directions') await _navigateTo(point);
    if (action == 'operatorMap' && operatorMapUrl != null) {
      await _openOperatorMap(operatorMapUrl);
    }
  }

  Future<void> _openOperatorMap(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null ||
        uri.scheme != 'https' ||
        !(uri.host == 'maps.app.goo.gl' ||
            (uri.host == 'www.google.com' && uri.path.startsWith('/maps/')))) {
      _showMessage('The published map link is unavailable.');
      return;
    }
    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        _showMessage('Could not open the published map pin.');
      }
    } on PlatformException {
      _showMessage('Could not open the published map pin.');
    }
  }

  Widget _header() => SizedBox(
    height: 178,
    child: Stack(
      children: [
        Positioned(
          right: -24,
          top: -8,
          child: Image.asset(
            'assets/images/recycling-center.png',
            width: 255,
            height: 190,
            fit: BoxFit.contain,
          ),
        ),
        const Positioned(
          left: 0,
          top: 18,
          right: 164,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.location_on_outlined, color: green, size: 20),
                  SizedBox(width: 5),
                  Text(
                    'FIND A CENTRE',
                    style: TextStyle(
                      color: green,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: .6,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 9),
              Text(
                'Recycling\nPoints',
                style: TextStyle(
                  color: ink,
                  fontSize: 29,
                  fontWeight: FontWeight.w800,
                  height: 1.0,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Locate, save and contact a centre near you.',
                style: TextStyle(color: muted, fontSize: 13, height: 1.3),
              ),
            ],
          ),
        ),
        const Positioned(
          left: 0,
          bottom: 8,
          child: Row(
            children: [
              Icon(Icons.map_outlined, color: green, size: 16),
              SizedBox(width: 5),
              Text(
                'Map • List • Navigate',
                style: TextStyle(
                  color: green,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _pointCard(CentreDistance centre) {
    final point = centre.point;
    final id = 'point-${point.name}';
    final operatorMapUrl = point.operatorMapUrl;
    final saved = _savedIds.contains(id);
    final navigating = _navigatingPointName == point.name;
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.location_on, color: green),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    point.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                ),
                if (centre.label case final distance?)
                  Text(
                    distance,
                    style: const TextStyle(
                      color: green,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                IconButton(
                  icon: Icon(
                    saved ? Icons.bookmark : Icons.bookmark_add_outlined,
                    color: saved ? Colors.black : null,
                  ),
                  tooltip: saved ? 'Saved for offline' : 'Save for offline',
                  onPressed: () => _savePoint(point, id),
                ),
              ],
            ),
            Text(point.address),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: Wrap(
                spacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (operatorMapUrl != null)
                    TextButton(
                      onPressed: () => _openOperatorMap(operatorMapUrl),
                      child: const Text('View on Google Maps'),
                    ),
                  FilledButton.tonalIcon(
                    onPressed: _locating || _navigatingPointName != null
                        ? null
                        : () => _navigateTo(point),
                    icon: const Icon(Icons.directions),
                    label: Text(
                      navigating ? 'Getting directions…' : 'Navigate here',
                    ),
                  ),
                ],
              ),
            ),
            if (point.accepts.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                children: point.accepts
                    .map(
                      (item) => Chip(
                        label: Text(item),
                        visualDensity: VisualDensity.compact,
                      ),
                    )
                    .toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _savePoint(RecyclingPoint point, String id) async {
    await _cache.savePoint(point);
    if (!mounted) return;
    setState(() => _savedIds.add(id));
    _showMessage('${point.name} saved for offline.');
  }

  Future<void> _navigateTo(RecyclingPoint point) async {
    if (_navigatingPointName != null || _locating) return;
    setState(() => _navigatingPointName = point.name);
    try {
      final position = await _requestPosition();
      if (!mounted || position == null) return;

      final directions = LocationService.directionsTo(point);
      if (!await launchUrl(directions, mode: LaunchMode.externalApplication)) {
        _showMessage('Could not open directions.');
      }
    } on PlatformException catch (error) {
      debugPrint('Unable to open directions: $error');
      _showMessage('Could not open directions.');
    } finally {
      if (mounted) setState(() => _navigatingPointName = null);
    }
  }
}
