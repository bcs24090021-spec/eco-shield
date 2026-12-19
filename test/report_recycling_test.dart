import 'package:ecoshield/models/waste.dart';
import 'package:ecoshield/screens/submission_detail_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'an approved item can be reported once after choosing a material',
    (tester) async {
      final reports = <String>[];
      await tester.binding.setSurfaceSize(const Size(420, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: SubmissionDetailPage(
            submission: Submission(
              'Bottle',
              'Suitable for Recycling',
              'Rinse first',
              true,
              id: '1',
              canReportRecycling: true,
            ),
            onReportRecycled: (material) async {
              reports.add(material);
              return '2026-12-19';
            },
          ),
        ),
      );
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      await tester.tap(find.text('Material'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Plastic'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('I recycled this'));
      await tester.pumpAndSettle();
      expect(reports, ['Plastic']);
      expect(find.text('Recycling recorded'), findsOneWidget);
      expect(find.text('I recycled this'), findsNothing);
    },
  );

  for (final (status, eligible, date) in [
    ('Pending', false, null),
    ('Not Suitable for Recycling', false, null),
    ('Suitable for Recycling', true, '2026-12-19'),
  ]) {
    testWidgets('$status with recycling date $date hides the report button', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: SubmissionDetailPage(
            submission: Submission(
              'Bottle',
              status,
              'Review',
              status != 'Pending',
              id: '1',
              canReportRecycling: eligible,
              recycledOn: date,
            ),
            onReportRecycled: (_) async =>
                throw StateError('Unexpected report'),
          ),
        ),
      );
      expect(find.text('I recycled this'), findsNothing);
    });
  }
}
