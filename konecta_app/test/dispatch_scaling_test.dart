import 'package:flutter_test/flutter_test.dart';
import 'package:konecta_app/konecta_backend.dart';

void main() {
  test(
      'KonectaDispatch filters out cross-state rides (>12 km), sorts nearest-first, and skips declined IDs',
      () {
    final rides = <RideDoc>[
      // Kaduna Barnawa (~165 km from Abuja Wuse II) — should be filtered out
      RideDoc(
        id: 'kaduna_1',
        riderId: 'r1',
        riderName: 'Amina',
        riderPhone: '+2348011111111',
        pickup: 'Barnawa, Kaduna',
        destination: 'Ungwan Rimi',
        tierId: 'economy',
        fareNgn: 2500,
        paymentMethod: 'Cash',
        status: 'requested',
        pickupLat: 10.4810,
        pickupLng: 7.4320,
        createdAt: DateTime(2026, 12, 30, 10, 5),
      ),
      // Gwarinpa, Abuja (~9.5 km from Wuse II) — within 12 km, farther than Maitama
      RideDoc(
        id: 'abuja_gwarinpa',
        riderId: 'r2',
        riderName: 'Tunde',
        riderPhone: '+2348022222222',
        pickup: 'Gwarinpa, Abuja',
        destination: 'Jabi Lake Mall',
        tierId: 'economy',
        fareNgn: 2800,
        paymentMethod: 'Card',
        status: 'requested',
        pickupLat: 9.1098,
        pickupLng: 7.4042,
        createdAt: DateTime(2026, 12, 30, 10, 6),
      ),
      // Maitama, Abuja (~1.8 km from Wuse II) — closest pickup!
      RideDoc(
        id: 'abuja_maitama',
        riderId: 'r3',
        riderName: 'Chidi',
        riderPhone: '+2348033333333',
        pickup: 'Maitama, Abuja',
        destination: 'CBD',
        tierId: 'economy',
        fareNgn: 1900,
        paymentMethod: 'Transfer',
        status: 'requested',
        pickupLat: 9.0882,
        pickupLng: 7.4934,
        createdAt: DateTime(2026, 12, 30, 10, 4),
      ),
      // Lafia, Nasarawa (~130 km from Abuja) — should be filtered out
      RideDoc(
        id: 'nasarawa_1',
        riderId: 'r4',
        riderName: 'Bala',
        riderPhone: '+2348044444444',
        pickup: 'Lafia Central, Nasarawa',
        destination: 'Keffi',
        tierId: 'economy',
        fareNgn: 3100,
        paymentMethod: 'Cash',
        status: 'requested',
        pickupLat: 8.4966,
        pickupLng: 8.5156,
        createdAt: DateTime(2026, 12, 30, 10, 7),
      ),
    ];

    // Driver parked in Wuse II, Abuja (9.0765, 7.4892)
    final ranked = KonectaDispatch.rankNearbyRequests(
      requests: rides,
      declinedIds: const <String>{},
      driverLat: 9.0765,
      driverLng: 7.4892,
      maxRadiusKm: 12.0,
    );

    expect(ranked.map((r) => r.id).toList(), [
      'abuja_maitama',
      'abuja_gwarinpa',
    ]);

    // If driver declines Maitama, Gwarinpa immediately surfaces next
    final afterDecline = KonectaDispatch.rankNearbyRequests(
      requests: rides,
      declinedIds: const <String>{'abuja_maitama'},
      driverLat: 9.0765,
      driverLng: 7.4892,
      maxRadiusKm: 12.0,
    );
    expect(afterDecline.map((r) => r.id).toList(), ['abuja_gwarinpa']);
  });
}
