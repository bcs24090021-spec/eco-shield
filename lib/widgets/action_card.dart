import 'package:flutter/material.dart';

class ActionCard extends StatelessWidget {
  const ActionCard({super.key, this.icon, this.assetPath, required this.title, required this.color, required this.onTap}) : assert(icon != null || assetPath != null);
  final IconData? icon;
  final String? assetPath;
  final String title;
  final Color color;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap, borderRadius: BorderRadius.circular(20),
    child: Container(height: 156, padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(20)), child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.center, children: [SizedBox(height: 62, child: Center(child: assetPath == null ? Icon(icon, color: Colors.white, size: 32) : Image.asset(assetPath!, height: 62, fit: BoxFit.contain))), const SizedBox(height: 9), Text(title, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16))])),
  );
}
