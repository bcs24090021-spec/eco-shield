import 'package:flutter/material.dart';
import '../theme.dart';

class OfflineDialog extends StatelessWidget {
  const OfflineDialog({super.key, required this.onViewSavedItems});
  final VoidCallback onViewSavedItems;

  @override Widget build(BuildContext context) => PopScope(
    canPop: true,
    child: AlertDialog(
      contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Image.asset('assets/images/no-wifi.png', height: 148, fit: BoxFit.contain),
        const SizedBox(height: 12),
        const Text("You're offline", style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800, color: ink)),
        const SizedBox(height: 8),
        const Text('Your saved recycling guides and centres are still available.', textAlign: TextAlign.center, style: TextStyle(color: muted, height: 1.35)),
      ]),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        FilledButton.icon(onPressed: onViewSavedItems, icon: const Icon(Icons.bookmarks_outlined), label: const Text('Offline Saved Items')),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Continue browsing')),
      ],
    ),
  );
}
