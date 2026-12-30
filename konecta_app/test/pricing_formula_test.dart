import 'package:flutter_test/flutter_test.dart';
import 'package:konecta_app/konecta_backend.dart';

void main() {
  test(
      'KONECTA pricing formula B + (D*Rd) + (T*Rt) + F calculates ₦3,300 for 10 km / 20 min Economy trip',
      () {
    const cfg = AbujaPricingConfig();
    final breakdown = cfg.fareBreakdown(
      'economy',
      10.0,
      durationMinutes: 20,
    );

    expect(breakdown.baseFare, 500);
    expect(breakdown.distanceCharge, 2000); // 10 km * ₦200
    expect(breakdown.timeCharge, 600); // 20 min * ₦30
    expect(breakdown.serviceFee, 200);
    expect(breakdown.total, 3300);
    expect(cfg.calculateFare('economy', 10.0), 3300);
  });
}
