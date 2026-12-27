import 'package:flutter_test/flutter_test.dart';

import 'package:konecta_app/main.dart';

void main() {
  testWidgets('KONECTA app renders smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const KonectaApp());
    expect(find.text('KONECTA'), findsWidgets);
  });
}
