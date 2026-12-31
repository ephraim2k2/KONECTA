import 'dart:math' as math;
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
    this.pickupLat,
    this.pickupLng,
    this.destLat,
    this.destLng,
    this.distanceKm,
    this.etaMinutes,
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
  final double? pickupLat;
  final double? pickupLng;
  final double? destLat;
  final double? destLng;
  final double? distanceKm;
  final int? etaMinutes;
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
      pickupLat: (d['pickupLat'] as num?)?.toDouble(),
      pickupLng: (d['pickupLng'] as num?)?.toDouble(),
      destLat: (d['destLat'] as num?)?.toDouble(),
      destLng: (d['destLng'] as num?)?.toDouble(),
      distanceKm: (d['distanceKm'] as num?)?.toDouble(),
      etaMinutes: (d['etaMinutes'] as num?)?.toInt(),
      createdAt: d['createdAt'] is Timestamp
          ? (d['createdAt'] as Timestamp).toDate()
          : null,
    );
  }
}

/// Proximity dispatch & Haversine filtering for multi-hundred driver fleets.
class KonectaDispatch {
  static const double defaultDispatchRadiusKm = 12.0;

  static double haversineKm(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    const earthRadiusKm = 6371.0;
    final dLat = (lat2 - lat1) * (math.pi / 180.0);
    final dLng = (lng2 - lng1) * (math.pi / 180.0);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1 * (math.pi / 180.0)) *
            math.cos(lat2 * (math.pi / 180.0)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusKm * c;
  }

  static int pickupEtaMinutes(double straightLineKm) {
    final roadKm = (straightLineKm * 1.25).clamp(0.2, 350.0);
    return ((roadKm / 30.0) * 60.0).round().clamp(1, 120);
  }

  /// Filters `requested` rides to those not declined by the driver and within
  /// `maxRadiusKm` of the driver's live GPS, sorted closest-pickup-first.
  static List<RideDoc> rankNearbyRequests({
    required List<RideDoc> requests,
    required Set<String> declinedIds,
    double? driverLat,
    double? driverLng,
    double maxRadiusKm = defaultDispatchRadiusKm,
  }) {
    final candidates = <({RideDoc ride, double distKm})>[];
    for (final r in requests) {
      if (r.status != 'requested' || declinedIds.contains(r.id)) continue;
      if (driverLat != null &&
          driverLng != null &&
          r.pickupLat != null &&
          r.pickupLng != null) {
        final dist = haversineKm(
          driverLat,
          driverLng,
          r.pickupLat!,
          r.pickupLng!,
        );
        if (dist > maxRadiusKm) continue;
        candidates.add((ride: r, distKm: dist));
      } else {
        candidates.add((ride: r, distKm: 9999.0));
      }
    }

    candidates.sort((a, b) {
      final cmp = a.distKm.compareTo(b.distKm);
      if (cmp != 0) return cmp;
      return (b.ride.createdAt ?? DateTime(0))
          .compareTo(a.ride.createdAt ?? DateTime(0));
    });
    return candidates.map((c) => c.ride).toList();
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
  String? get currentEmail => _auth?.currentUser?.email;
  bool get hasEmailAccount {
    final user = _auth?.currentUser;
    return user != null && !user.isAnonymous && (user.email?.trim().isNotEmpty ?? false);
  }
  bool get isCurrentEmailVerified => _auth?.currentUser?.emailVerified ?? false;

  static final RegExp _emailRegex = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );

  static bool isValidEmail(String email) {
    final clean = email.trim();
    return clean.isNotEmpty && clean.length <= 120 && _emailRegex.hasMatch(clean);
  }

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
          final realEmail = user.email?.trim() ?? '';
          if (!snap.exists) {
            final payload = <String, dynamic>{
              'uid': user.uid,
              'name': cleanName,
              'phone': cleanPhone,
              'role': role,
              'accountTier': accountTier,
              'createdAt': FieldValue.serverTimestamp(),
              'updatedAt': FieldValue.serverTimestamp(),
            };
            if (isValidEmail(realEmail)) {
              payload['email'] = realEmail;
            }
            await userDoc.set(payload);
          } else {
            final update = <String, dynamic>{
              'name': cleanName,
              'phone': cleanPhone,
              'accountTier': accountTier,
              'updatedAt': FieldValue.serverTimestamp(),
            };
            if (isValidEmail(realEmail)) {
              update['email'] = realEmail;
            }
            await userDoc.update(update);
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

  Future<({bool ok, bool emailVerified, String? error})>
      registerOrSignInWithEmail({
    required String email,
    required String password,
    required String name,
    required String phone,
    required String role,
    String accountTier = 'Personal',
    bool signInOnly = false,
  }) async {
    if (!_initialized) {
      return (ok: false, emailVerified: false, error: 'Backend is unavailable.');
    }
    final cleanEmail = email.trim().toLowerCase();
    if (!isValidEmail(cleanEmail)) {
      return (
        ok: false,
        emailVerified: false,
        error: 'Please enter a valid email address.',
      );
    }
    if (password.length < 6) {
      return (
        ok: false,
        emailVerified: false,
        error: 'Password must be at least 6 characters.',
      );
    }

    final cleanName = name.trim().isEmpty ? 'KONECTA User' : name.trim();
    final cleanPhone =
        phone.trim().length >= 5 ? phone.trim() : '+2348000000000';

    try {
      User? user;
      if (signInOnly) {
        final cred = await _auth!.signInWithEmailAndPassword(
          email: cleanEmail,
          password: password,
        );
        user = cred.user;
      } else {
        try {
          final cred = await _auth!.createUserWithEmailAndPassword(
            email: cleanEmail,
            password: password,
          );
          user = cred.user;
        } on FirebaseAuthException catch (e) {
          if (e.code == 'email-already-in-use') {
            final cred = await _auth!.signInWithEmailAndPassword(
              email: cleanEmail,
              password: password,
            );
            user = cred.user;
          } else {
            rethrow;
          }
        }
      }

      if (user == null) {
        return (
          ok: false,
          emailVerified: false,
          error: 'Could not create account. Please try again.',
        );
      }

      final userDoc = _db!.collection('users').doc(user.uid);
      final snap = await userDoc.get();
      if (!snap.exists) {
        await userDoc.set({
          'uid': user.uid,
          'email': cleanEmail,
          'name': cleanName,
          'phone': cleanPhone,
          'role': role,
          'accountTier': accountTier,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        await userDoc.update({
          'email': cleanEmail,
          'name': cleanName,
          'phone': cleanPhone,
          'accountTier': accountTier,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      return (ok: true, emailVerified: true, error: null);
    } on FirebaseAuthException catch (e) {
      String msg = e.message ?? 'Authentication failed.';
      if (e.code == 'invalid-email') {
        msg = 'That email address is not valid.';
      } else if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        msg = 'Incorrect email or password for this account.';
      } else if (e.code == 'user-not-found') {
        msg = 'No account found for this email. Switch to Create Account.';
      } else if (e.code == 'weak-password') {
        msg = 'Choose a stronger password (at least 6 characters).';
      } else if (e.code == 'too-many-requests') {
        msg = 'Too many attempts. Wait a minute and try again.';
      }
      return (ok: false, emailVerified: false, error: msg);
    } catch (e) {
      return (ok: false, emailVerified: false, error: e.toString());
    }
  }

  Future<bool> refreshEmailVerified() async {
    if (!_initialized) return false;
    final user = _auth?.currentUser;
    if (user == null) return false;
    await user.reload();
    return _auth?.currentUser?.emailVerified ?? false;
  }

  Future<bool> resendVerificationEmail() async {
    if (!_initialized) return false;
    final user = _auth?.currentUser;
    if (user == null || user.emailVerified) return false;
    await user.sendEmailVerification();
    return true;
  }

  Future<void> signOutAuth() async {
    if (!_initialized) return;
    await _auth?.signOut();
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
    String? selfieB64,
    String? vehiclePhotoB64,
    String? faceScanStatus,
    double? faceScanScore,
    bool recordFaceScanTime = false,
    String? licenseDoc,
    String? ninDoc,
    String? insuranceDoc,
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
      final payload = <String, dynamic>{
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
      };
      if (selfieB64 != null &&
          selfieB64.isNotEmpty &&
          selfieB64.length <= 290000) {
        payload['selfieB64'] = selfieB64;
      }
      if (vehiclePhotoB64 != null &&
          vehiclePhotoB64.isNotEmpty &&
          vehiclePhotoB64.length <= 290000) {
        payload['vehiclePhotoB64'] = vehiclePhotoB64;
      }
      if (faceScanStatus != null &&
          (faceScanStatus == 'pending' ||
              faceScanStatus == 'verified' ||
              faceScanStatus == 'rejected')) {
        payload['faceScanStatus'] = faceScanStatus;
      }
      if (faceScanScore != null) {
        payload['faceScanScore'] = double.parse(
          faceScanScore.clamp(0.0, 1.0).toStringAsFixed(2),
        );
      }
      if (recordFaceScanTime) {
        payload['faceScanAt'] = FieldValue.serverTimestamp();
      }
      if (licenseDoc != null && licenseDoc.trim().isNotEmpty) {
        payload['licenseDoc'] = licenseDoc.trim().length > 200
            ? licenseDoc.trim().substring(0, 200)
            : licenseDoc.trim();
      }
      if (ninDoc != null && ninDoc.trim().isNotEmpty) {
        payload['ninDoc'] = ninDoc.trim().length > 200
            ? ninDoc.trim().substring(0, 200)
            : ninDoc.trim();
      }
      if (insuranceDoc != null && insuranceDoc.trim().isNotEmpty) {
        payload['insuranceDoc'] = insuranceDoc.trim().length > 200
            ? insuranceDoc.trim().substring(0, 200)
            : insuranceDoc.trim();
      }
      await _db!.collection('drivers').doc(user.uid).set(
            payload,
            SetOptions(merge: true),
          );
    } catch (_) {}
  }

  /// Streams up to `limit` online drivers to avoid N*M read fan-out at 500+ drivers.
  Stream<List<OnlineDriverLocation>> streamOnlineDrivers({int limit = 30}) {
    if (!_initialized) return const Stream<List<OnlineDriverLocation>>.empty();
    return _db!
        .collection('drivers')
        .where('online', isEqualTo: true)
        .limit(limit)
        .snapshots()
        .map((snap) => snap.docs.map(OnlineDriverLocation.fromFirestore).toList());
  }

  /// Dedicated 1-document stream for the Rider's assigned driver during an active trip.
  Stream<OnlineDriverLocation?> streamDriverLocation(String driverUid) {
    if (!_initialized || driverUid.trim().isEmpty) {
      return const Stream<OnlineDriverLocation?>.empty();
    }
    return _db!.collection('drivers').doc(driverUid).snapshots().map((snap) {
      if (!snap.exists) return null;
      return OnlineDriverLocation.fromFirestore(snap);
    });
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
    double? pickupLat,
    double? pickupLng,
    double? destLat,
    double? destLng,
    int? etaMinutes,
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
      final payload = <String, dynamic>{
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
      };
      if (pickupLat != null && pickupLng != null) {
        payload['pickupLat'] = pickupLat;
        payload['pickupLng'] = pickupLng;
      }
      if (destLat != null && destLng != null) {
        payload['destLat'] = destLat;
        payload['destLng'] = destLng;
      }
      if (etaMinutes != null && etaMinutes >= 0 && etaMinutes <= 1440) {
        payload['etaMinutes'] = etaMinutes;
      }
      final doc = await _db!.collection('rides').add(payload);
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

  Stream<List<RideDoc>> streamIncomingRequests({int limit = 40}) {
    if (!_initialized) return const Stream<List<RideDoc>>.empty();
    return _db!
        .collection('rides')
        .where('status', isEqualTo: 'requested')
        .limit(limit)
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
    lastError = null;
    final cleanName = driverName.trim().isEmpty ? 'KONECTA Driver' : driverName.trim();
    final cleanPhone = driverPhone.trim().length >= 5 ? phoneOrDefault(driverPhone) : '+2348000000000';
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
      final rideRef = _db!.collection('rides').doc(rideId);
      final accepted = await _db!.runTransaction<bool>((tx) async {
        final snap = await tx.get(rideRef);
        final data = snap.data();
        if (!snap.exists ||
            data == null ||
            data['status'] != 'requested' ||
            data['driverId'] != null) {
          return false;
        }
        tx.update(rideRef, payload);
        return true;
      });
      if (!accepted) {
        lastError = 'already_taken';
      }
      return accepted;
    } catch (e) {
      lastError = e.toString();
      return false;
    }
  }

  static String phoneOrDefault(String phone) =>
      phone.trim().length >= 5 ? phone.trim() : '+2348000000000';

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
