import 'package:flutter_test/flutter_test.dart';

import 'package:konecta_driver_app/main.dart';

void main() {
  testWidgets('KONECTA Driver app renders smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const KonectaDriverApp());
    expect(find.text('KONECTA DRIVER'), findsWidgets);
  });
}
