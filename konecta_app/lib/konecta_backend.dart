import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

class AbujaTierRate {
  const AbujaTierRate({
    required this.baseFare,
    required this.perKm,
    required this.perMin,
  });

  final int baseFare;
  final int perKm;
  final int perMin;

  factory AbujaTierRate.fromMap(Map<String, dynamic>? map, AbujaTierRate fallback) {
    if (map == null) return fallback;
    return AbujaTierRate(
      baseFare: (map['baseFare'] as num?)?.toInt() ?? fallback.baseFare,
      perKm: (map['perKm'] as num?)?.toInt() ?? fallback.perKm,
      perMin: (map['perMin'] as num?)?.toInt() ?? fallback.perMin,
    );
  }
}

/// KONECTA pricing formula:
///   Ride Price = B + (D * Rd) + (T * Rt) + F
/// Where:
///   B  = Base fare (`baseFare`)
///   D  = Distance in km
///   Rd = Price per km (`perKm`)
///   T  = Estimated travel time in minutes (~30 km/h urban speed => 2 min/km)
///   Rt = Price per minute (`perMin`)
///   F  = Booking / service fee (`serviceFee`)
class AbujaPricingConfig {
  const AbujaPricingConfig({
    this.minFare = 700,
    this.serviceFee = 200,
    this.surgeMultiplier = 1.0,
    this.tiers = const {
      'economy': AbujaTierRate(baseFare: 500, perKm: 200, perMin: 30),
      'comfort': AbujaTierRate(baseFare: 800, perKm: 280, perMin: 45),
      'suv': AbujaTierRate(baseFare: 1500, perKm: 450, perMin: 70),
      'bike': AbujaTierRate(baseFare: 300, perKm: 120, perMin: 15),
    },
  });

  final int minFare;
  final int serviceFee;
  final double surgeMultiplier;
  final Map<String, AbujaTierRate> tiers;

  /// Urban travel time estimate at ~30 km/h average city speed (10 km = 20 min).
  static int estimateTravelMinutes(double distanceKm) {
    return (distanceKm * 2.0).round().clamp(2, 720);
  }

  ({
    int baseFare,
    int distanceCharge,
    int timeCharge,
    int serviceFee,
    int minutes,
    int total,
  }) fareBreakdown(
    String tierId,
    double distanceKm, {
    int? durationMinutes,
  }) {
    const defaults = AbujaPricingConfig();
    final rate = tiers[tierId] ??
        defaults.tiers[tierId] ??
        const AbujaTierRate(baseFare: 500, perKm: 200, perMin: 30);
    final mins = durationMinutes ?? estimateTravelMinutes(distanceKm);
    final distCharge = (distanceKm * rate.perKm).round();
    final timeCharge = mins * rate.perMin;
    final tripCore =
        ((rate.baseFare + distCharge + timeCharge) * surgeMultiplier).round();
    final raw = tripCore + serviceFee;
    final rounded = ((raw / 50).round()) * 50;
    final total = rounded < minFare ? minFare : rounded;
    return (
      baseFare: rate.baseFare,
      distanceCharge: distCharge,
      timeCharge: timeCharge,
      serviceFee: serviceFee,
      minutes: mins,
      total: total,
    );
  }

  int calculateFare(
    String tierId,
    double distanceKm, {
    int? durationMinutes,
  }) {
    return fareBreakdown(
      tierId,
      distanceKm,
      durationMinutes: durationMinutes,
    ).total;
  }

  factory AbujaPricingConfig.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    const defaults = AbujaPricingConfig();
    final d = doc.data();
    if (d == null) return defaults;
    final rawTiers = d['tiers'] as Map<String, dynamic>? ?? const {};
    final parsed = <String, AbujaTierRate>{};
    for (final entry in defaults.tiers.entries) {
      parsed[entry.key] = AbujaTierRate.fromMap(
        rawTiers[entry.key] as Map<String, dynamic>?,
        entry.value,
      );
    }
    return AbujaPricingConfig(
      minFare: (d['minFare'] as num?)?.toInt() ?? defaults.minFare,
      serviceFee: (d['serviceFee'] as num?)?.toInt() ?? defaults.serviceFee,
      surgeMultiplier:
          (d['surgeMultiplier'] as num?)?.toDouble() ?? defaults.surgeMultiplier,
      tiers: parsed,
    );
  }
}

class OnlineDriverLocation {
  const OnlineDriverLocation({
    required this.uid,
    required this.name,
    required this.vehicle,
    required this.lat,
    required this.lng,
    required this.tier,
  });

  final String uid;
  final String name;
  final String vehicle;
  final double lat;
  final double lng;
  final String tier;

  factory OnlineDriverLocation.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final d = doc.data() ?? const <String, dynamic>{};
    return OnlineDriverLocation(
      uid: doc.id,
      name: d['name'] as String? ?? 'Driver',
      vehicle: d['vehicle'] as String? ?? 'Vehicle',
      lat: (d['lat'] as num?)?.toDouble() ?? 9.0765,
      lng: (d['lng'] as num?)?.toDouble() ?? 7.4892,
      tier: d['tier'] as String? ?? 'comfort',
    );
  }
}

class RideDoc {
  const RideDoc({
    required this.id,
    required this.riderId,
    required this.riderName,
    required this.riderPhone,
    required this.pickup,
    required this.destination,
    required this.tierId,
    required this.fareNgn,
    required this.paymentMethod,
    required this.status,
    this.driverId,
    this.driverName,
    this.driverPhone,
    this.driverVehicle,
    this.driverPlate,
    this.driverSelfieB64,
    this.driverVehicleB64,
    this.createdAt,
  });

  final String id;
  final String riderId;
  final String riderName;
  final String riderPhone;
  final String pickup;
  final String destination;
  final String tierId;
  final int fareNgn;
  final String paymentMethod;
  final String status;
  final String? driverId;
  final String? driverName;
  final String? driverPhone;
  final String? driverVehicle;
  final String? driverPlate;
  final String? driverSelfieB64;
  final String? driverVehicleB64;
  final DateTime? createdAt;

  factory RideDoc.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const <String, dynamic>{};
    return RideDoc(
      id: doc.id,
      riderId: d['riderId'] as String? ?? '',
      riderName: d['riderName'] as String? ?? 'Rider',
      riderPhone: d['riderPhone'] as String? ?? '',
      pickup: d['pickup'] as String? ?? '',
      destination: d['destination'] as String? ?? '',
      tierId: d['tierId'] as String? ?? 'economy',
      fareNgn: (d['fareNgn'] as num?)?.toInt() ?? 0,
      paymentMethod: d['paymentMethod'] as String? ?? 'Cash',
      status: d['status'] as String? ?? 'requested',
      driverId: d['driverId'] as String?,
      driverName: d['driverName'] as String?,
      driverPhone: d['driverPhone'] as String?,
      driverVehicle: d['driverVehicle'] as String?,
      driverPlate: d['driverPlate'] as String?,
      driverSelfieB64: d['driverSelfieB64'] as String?,
      driverVehicleB64: d['driverVehicleB64'] as String?,
      createdAt: d['createdAt'] is Timestamp
          ? (d['createdAt'] as Timestamp).toDate()
          : null,
    );
  }
}

class RideChatMessage {
  const RideChatMessage({
    required this.id,
    required this.senderId,
    required this.senderRole,
    required this.text,
    required this.createdAt,
  });

  final String id;
  final String senderId;
  final String senderRole;
  final String text;
  final DateTime createdAt;

  factory RideChatMessage.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final d = doc.data() ?? const <String, dynamic>{};
    return RideChatMessage(
      id: doc.id,
      senderId: d['senderId'] as String? ?? '',
      senderRole: d['senderRole'] as String? ?? 'rider',
      text: d['text'] as String? ?? '',
      createdAt: d['createdAt'] is Timestamp
          ? (d['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }
}

class KonectaBackend {
  KonectaBackend._();
  static final KonectaBackend instance = KonectaBackend._();

  bool _initialized = false;
  bool get isReady => _initialized;
  String? lastError;

  Future<void> init() async {
    if (_initialized) return;
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      _initialized = true;
      lastError = null;
    } catch (e) {
      _initialized = false;
      lastError = e.toString();
    }
  }

  FirebaseAuth? get _auth => _initialized ? FirebaseAuth.instance : null;
  FirebaseFirestore? get _db => _initialized ? FirebaseFirestore.instance : null;

  String? get currentUid => _auth?.currentUser?.uid;

  Future<User?> ensureSignedIn({
    required String name,
    required String phone,
    required String role,
    String accountTier = 'Personal',
  }) async {
    if (!_initialized) return null;
    final cleanName = name.trim().isEmpty ? 'KONECTA User' : name.trim();
    final cleanPhone = phone.trim().length >= 5 ? phone.trim() : '+2348000000000';
    try {
      var user = _auth!.currentUser;
      if (user == null) {
        final cred = await _auth!.signInAnonymously();
        user = cred.user;
      }
      if (user != null) {
        try {
          final userDoc = _db!.collection('users').doc(user.uid);
          final snap = await userDoc.get();
          if (!snap.exists) {
            await userDoc.set({
              'uid': user.uid,
              'name': cleanName,
              'phone': cleanPhone,
              'role': role,
              'accountTier': accountTier,
              'createdAt': FieldValue.serverTimestamp(),
              'updatedAt': FieldValue.serverTimestamp(),
            });
          } else {
            await userDoc.update({
              'name': cleanName,
              'phone': cleanPhone,
              'accountTier': accountTier,
              'updatedAt': FieldValue.serverTimestamp(),
            });
          }
        } catch (e) {
          lastError = e.toString();
        }
      }
      return user;
    } catch (e) {
      lastError = e.toString();
      return null;
    }
  }

  Future<void> signInWithEmail({
    required String email,
    required String password,
    required String name,
    required String phone,
    required String role,
  }) async {
    if (!_initialized) return;
    try {
      final cred = await _auth!.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = cred.user;
      if (user != null) {
        await _db!.collection('users').doc(user.uid).set({
          'uid': user.uid,
          'email': email.trim(),
          'name': name,
          'phone': phone,
          'role': role,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        final cred = await _auth!.createUserWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
        final user = cred.user;
        if (user != null) {
          await _db!.collection('users').doc(user.uid).set({
            'uid': user.uid,
            'email': email.trim(),
            'name': name,
            'phone': phone,
            'role': role,
            'accountTier': 'Personal',
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      } else {
        rethrow;
      }
    }
  }

  Future<void> upsertDriverProfile({
    required String name,
    required String phone,
    required String vehicle,
    required String plate,
    required String tier,
    required bool online,
    double lat = 9.0765,
    double lng = 7.4892,
  }) async {
    if (!_initialized) return;
    final cleanName = name.trim().isEmpty ? 'KONECTA Driver' : name.trim();
    final cleanPhone = phone.trim().length >= 5 ? phone.trim() : '+2348000000000';
    final cleanVehicle = vehicle.trim().isEmpty ? 'Sedan' : vehicle.trim();
    final cleanPlate = plate.trim().length >= 2 ? plate.trim() : 'ABJ-001';
    final user = await ensureSignedIn(
      name: cleanName,
      phone: cleanPhone,
      role: 'driver',
    );
    if (user == null) return;
    try {
      await _db!.collection('drivers').doc(user.uid).set({
        'uid': user.uid,
        'name': cleanName,
        'phone': cleanPhone,
        'vehicle': cleanVehicle,
        'plate': cleanPlate,
        'tier': tier,
        'online': online,
        'lat': lat,
        'lng': lng,
        'verified': true,
        'rating': 4.9,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {}
  }

  Stream<List<OnlineDriverLocation>> streamOnlineDrivers() {
    if (!_initialized) return const Stream<List<OnlineDriverLocation>>.empty();
    return _db!
        .collection('drivers')
        .where('online', isEqualTo: true)
        .snapshots()
        .map((snap) => snap.docs.map(OnlineDriverLocation.fromFirestore).toList());
  }

  Stream<AbujaPricingConfig> streamPricingConfig() {
    if (!_initialized) return const Stream<AbujaPricingConfig>.empty();
    return _db!.collection('pricing').doc('abuja').snapshots().map(
          AbujaPricingConfig.fromFirestore,
        );
  }

  Future<String?> createRideRequest({
    required String riderName,
    required String riderPhone,
    required String pickup,
    required String destination,
    required String tierId,
    required int fareNgn,
    required int recommendedFareNgn,
    required double distanceKm,
    required String paymentMethod,
  }) async {
    if (!_initialized) return null;
    final cleanName = riderName.trim().isEmpty ? 'KONECTA Rider' : riderName.trim();
    final cleanPhone = riderPhone.trim().length >= 5 ? riderPhone.trim() : '+2348000000000';
    try {
      final user = await ensureSignedIn(
        name: cleanName,
        phone: cleanPhone,
        role: 'rider',
      );
      if (user == null) return null;
      final doc = await _db!.collection('rides').add({
        'riderId': user.uid,
        'riderName': cleanName,
        'riderPhone': cleanPhone,
        'driverId': null,
        'pickup': pickup.trim().isEmpty ? 'Wuse II, Abuja' : pickup.trim(),
        'destination': destination.trim().isEmpty ? 'Transcorp Hilton' : destination.trim(),
        'tierId': tierId,
        'fareNgn': fareNgn,
        'recommendedFareNgn': recommendedFareNgn,
        'distanceKm': double.parse(distanceKm.toStringAsFixed(1)),
        'paymentMethod': paymentMethod,
        'status': 'requested',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return doc.id;
    } catch (e) {
      lastError = e.toString();
      return null;
    }
  }

  Stream<RideDoc?> streamRide(String rideId) {
    if (!_initialized) return const Stream<RideDoc?>.empty();
    return _db!.collection('rides').doc(rideId).snapshots().map((snap) {
      if (!snap.exists) return null;
      return RideDoc.fromFirestore(snap);
    });
  }

  Stream<List<RideDoc>> streamIncomingRequests() {
    if (!_initialized) return const Stream<List<RideDoc>>.empty();
    return _db!
        .collection('rides')
        .where('status', isEqualTo: 'requested')
        .snapshots()
        .map((snap) {
          final rides = snap.docs.map(RideDoc.fromFirestore).toList();
          rides.sort(
            (a, b) => (b.createdAt ?? DateTime(0))
                .compareTo(a.createdAt ?? DateTime(0)),
          );
          return rides;
        });
  }

  Future<bool> acceptRide({
    required String rideId,
    required String driverName,
    required String driverPhone,
    required String driverVehicle,
    required String driverPlate,
    String? driverSelfieB64,
    String? driverVehicleB64,
  }) async {
    if (!_initialized) return false;
    final cleanName = driverName.trim().isEmpty ? 'KONECTA Driver' : driverName.trim();
    final cleanPhone = driverPhone.trim().length >= 5 ? driverPhone.trim() : '+2348000000000';
    final cleanVehicle = driverVehicle.trim().isEmpty ? 'Sedan' : driverVehicle.trim();
    final cleanPlate = driverPlate.trim().length >= 2 ? driverPlate.trim() : 'ABJ-001';
    try {
      final user = await ensureSignedIn(
        name: cleanName,
        phone: cleanPhone,
        role: 'driver',
      );
      if (user == null) return false;
      final payload = <String, dynamic>{
        'driverId': user.uid,
        'driverName': cleanName,
        'driverPhone': cleanPhone,
        'driverVehicle': cleanVehicle,
        'driverPlate': cleanPlate,
        'status': 'accepted',
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (driverSelfieB64 != null &&
          driverSelfieB64.isNotEmpty &&
          driverSelfieB64.length <= 290000) {
        payload['driverSelfieB64'] = driverSelfieB64;
      }
      if (driverVehicleB64 != null &&
          driverVehicleB64.isNotEmpty &&
          driverVehicleB64.length <= 290000) {
        payload['driverVehicleB64'] = driverVehicleB64;
      }
      await _db!.collection('rides').doc(rideId).update(payload);
      return true;
    } catch (e) {
      lastError = e.toString();
      return false;
    }
  }

  Future<void> updateRideStatus(String rideId, String status) async {
    if (!_initialized) return;
    try {
      await _db!.collection('rides').doc(rideId).update({
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }

  Stream<List<RideChatMessage>> streamRideMessages(String rideId) {
    if (!_initialized) return const Stream<List<RideChatMessage>>.empty();
    return _db!
        .collection('rides')
        .doc(rideId)
        .collection('messages')
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((snap) => snap.docs.map(RideChatMessage.fromFirestore).toList());
  }

  Future<void> sendRideMessage({
    required String rideId,
    required String senderRole,
    required String text,
  }) async {
    if (!_initialized || text.trim().isEmpty) return;
    final uid = currentUid;
    if (uid == null) return;
    try {
      await _db!.collection('rides').doc(rideId).collection('messages').add({
        'senderId': uid,
        'senderRole': senderRole,
        'text': text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }
}
