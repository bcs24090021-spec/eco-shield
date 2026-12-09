import 'package:flutter_test/flutter_test.dart';
import 'package:ecoshield/app.dart';

void main() {
  testWidgets('dashboard presents EcoShield waste tools', (tester) async {
    await tester.pumpWidget(const EcoShieldApp());

    expect(find.text('EcoShield Sibu'), findsOneWidget);
    expect(find.text('Find recycling\npoints'), findsOneWidget);
    expect(find.text('Check my\nitem'), findsOneWidget);
  });
}
