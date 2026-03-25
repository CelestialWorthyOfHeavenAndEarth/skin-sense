import 'package:flutter_test/flutter_test.dart';
import 'package:skin_sense/main.dart';

void main() {
  testWidgets('App launches', (WidgetTester tester) async {
    await tester.pumpWidget(const SkinSenseApp());
    expect(find.text('Medical Disclaimer'), findsOneWidget);
  });
}
