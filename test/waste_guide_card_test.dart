import 'package:ecoshield/data/app_data.dart';
import 'package:ecoshield/models/waste.dart';
import 'package:ecoshield/screens/waste_guide_detail_page.dart';
import 'package:ecoshield/widgets/waste_guide_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const posters = {
    'Plastic bottle': 'plastic-bottle',
    'Food waste': 'food-waste',
    'Aluminium can': 'aluminium-can',
    'Cardboard box': 'cardboard-box',
  };

  for (final item in defaultWasteItems) {
    testWidgets('${item.name} opens the correct guide and zoomable poster', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WasteGuideCard(item: item, saved: false, onSave: () {}),
          ),
        ),
      );
      await tester.tap(find.text(item.name));
      await tester.pumpAndSettle();
      expect(find.text(item.category), findsOneWidget);
      expect(find.text(item.tip), findsOneWidget);
      final image = find.image(
        AssetImage('assets/images/guide-${posters[item.name]}.png'),
      );
      expect(image, findsOneWidget);
      await tester.tap(image);
      await tester.pumpAndSettle();
      expect(find.byType(InteractiveViewer), findsOneWidget);
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(WasteGuideCard), findsOneWidget);
    });
  }

  for (final full in [false, true]) {
    testWidgets('popular card opens separately from bookmark, full = $full', (
      tester,
    ) async {
      var saves = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 240,
              height: full ? 260 : 180,
              child: WasteGuideCard(
                item: defaultWasteItems[1],
                saved: false,
                onSave: () => saves++,
                popular: true,
                showTip: full,
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byTooltip('Save for offline'));
      await tester.pumpAndSettle();
      expect(saves, 1);
      expect(find.byType(WasteGuideDetailPage), findsNothing);
      await tester.tap(find.text('View guide'));
      await tester.pumpAndSettle();
      expect(find.byType(WasteGuideDetailPage), findsOneWidget);
      expect(saves, 1);
    });
  }

  testWidgets(
    'a new admin guide retains its instructions with a fallback image',
    (tester) async {
      const item = Waste(
        'Glass jar',
        'Glass',
        'Empty the jar.',
        Icons.recycling,
        Colors.green,
      );
      await tester.pumpWidget(
        const MaterialApp(home: WasteGuideDetailPage(item: item)),
      );
      expect(find.text(item.tip), findsOneWidget);
      expect(
        find.image(const AssetImage('assets/images/family-recycling.png')),
        findsOneWidget,
      );
    },
  );
}
