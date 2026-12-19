import 'package:flutter/material.dart';

import '../models/waste.dart';
import '../theme.dart';

extension WasteGuideImage on Waste {
  String? get poster => switch (name.trim().toLowerCase()) {
    'plastic bottle' => 'assets/images/guide-plastic-bottle.png',
    'food waste' => 'assets/images/guide-food-waste.png',
    'cardboard box' => 'assets/images/guide-cardboard-box.png',
    'aluminium can' ||
    'aluminum can' => 'assets/images/guide-aluminium-can.png',
    _ => null,
  };
}

class WasteGuideDetailPage extends StatelessWidget {
  const WasteGuideDetailPage({super.key, required this.item});

  final Waste item;

  static Future<void> open(BuildContext context, Waste item) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => WasteGuideDetailPage(item: item)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final poster = item.poster;
    return Scaffold(
      appBar: AppBar(title: Text(item.name)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: item.color.withValues(alpha: .10),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(item.icon, color: item.color),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                item.category,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: ink,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          item.tip,
                          style: const TextStyle(
                            fontSize: 17,
                            height: 1.4,
                            color: ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (poster != null) ...[
                    Semantics(
                      button: true,
                      label: 'Enlarge ${item.name} poster',
                      child: GestureDetector(
                        onTap: () => _showPoster(context, poster),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: AspectRatio(
                            aspectRatio: 3 / 4,
                            child: Image.asset(poster, fit: BoxFit.contain),
                          ),
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _showPoster(context, poster),
                      icon: const Icon(Icons.zoom_in),
                      label: const Text('Enlarge image'),
                    ),
                  ] else
                    Image.asset(
                      'assets/images/family-recycling.png',
                      height: 220,
                      fit: BoxFit.contain,
                      excludeFromSemantics: true,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showPoster(BuildContext context, String asset) {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(
          fit: StackFit.expand,
          children: [
            InteractiveViewer(
              maxScale: 5,
              child: Image.asset(
                asset,
                fit: BoxFit.contain,
                semanticLabel: '${item.name} guide',
              ),
            ),
            const Positioned(
              top: 4,
              right: 4,
              child: Material(
                color: Colors.black54,
                shape: CircleBorder(),
                child: CloseButton(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
