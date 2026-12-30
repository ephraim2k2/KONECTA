import 'package:flutter_test/flutter_test.dart';
import 'package:konecta_app/konecta_backend.dart';

void main() {
  test('KonectaBackend.isValidEmail accepts valid addresses and rejects fake/empty ones', () {
    expect(KonectaBackend.isValidEmail('ephraim@gmail.com'), isTrue);
    expect(KonectaBackend.isValidEmail('driver.abuja+1@konecta.ng'), isTrue);
    expect(KonectaBackend.isValidEmail(''), isFalse);
    expect(KonectaBackend.isValidEmail('not-an-email'), isFalse);
    expect(KonectaBackend.isValidEmail('abc@domain'), isFalse);
    expect(KonectaBackend.isValidEmail('@gmail.com'), isFalse);
  });
}
