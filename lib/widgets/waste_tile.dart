import 'package:flutter/material.dart';
import '../models/waste.dart';

class WasteTile extends StatelessWidget {
  const WasteTile({super.key, required this.item});
  final Waste item;
  @override
  Widget build(BuildContext context) => Card(
    elevation: 0, color: Colors.white, margin: const EdgeInsets.only(bottom: 9),
    child: ListTile(
      leading: CircleAvatar(backgroundColor: item.color.withValues(alpha: .13), child: Icon(item.icon, color: item.color)),
      title: Text(item.name, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(item.category), trailing: const Icon(Icons.chevron_right),
    ),
  );
}
