import 'package:flutter/material.dart';

import '../models/waste.dart';
import '../screens/waste_guide_detail_page.dart';
import '../theme.dart';

class WasteGuideCard extends StatelessWidget {
  const WasteGuideCard({
    super.key,
    required this.item,
    required this.saved,
    required this.onSave,
    this.popular = false,
    this.showTip = false,
  });

  final Waste item;
  final bool saved;
  final VoidCallback onSave;
  final bool popular;
  final bool showTip;

  @override
  Widget build(BuildContext context) {
    void open() => WasteGuideDetailPage.open(context, item);
    final bookmark = IconButton(
      onPressed: onSave,
      tooltip: saved ? 'Saved for offline' : 'Save for offline',
      icon: Icon(
        saved ? Icons.bookmark : Icons.bookmark_add_outlined,
        color: saved ? green : ink,
      ),
    );
    if (!popular) {
      return Card(
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          onTap: open,
          contentPadding: const EdgeInsets.only(left: 12, right: 6),
          horizontalTitleGap: 10,
          leading: CircleAvatar(
            backgroundColor: item.color.withValues(alpha: .12),
            child: Icon(item.icon, color: item.color),
          ),
          title: Text(
            item.name,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          subtitle: Text(
            showTip ? '${item.category}\n${item.tip}' : item.category,
            maxLines: showTip ? 2 : 1,
            overflow: TextOverflow.ellipsis,
          ),
          isThreeLine: showTip,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              bookmark,
              const Icon(Icons.chevron_right, color: muted),
            ],
          ),
        ),
      );
    }

    final poster = item.poster;
    return Material(
      color: item.color.withValues(alpha: .12),
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: open,
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Flexible(
                    flex: 2,
                    child: Center(
                      child: poster == null
                          ? Icon(item.icon, size: 54, color: item.color)
                          : ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.asset(
                                poster,
                                cacheWidth: 360,
                                fit: BoxFit.contain,
                                excludeFromSemantics: true,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 30),
                        Flexible(
                          child: Text(
                            item.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 18,
                              height: 1.15,
                              color: ink,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.category,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: ink),
                        ),
                        if (showTip) ...[
                          const SizedBox(height: 8),
                          Flexible(
                            child: Text(
                              item.tip,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        const Row(
                          children: [
                            Flexible(
                              child: Text(
                                'View guide',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: green,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            SizedBox(width: 5),
                            Icon(Icons.arrow_forward, color: green, size: 18),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Positioned(top: 0, right: 0, child: bookmark),
          ],
        ),
      ),
    );
  }
}
