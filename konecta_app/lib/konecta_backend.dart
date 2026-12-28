import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

class AbujaTierRate {
  const AbujaTierRate({
    required this.baseFare,
    required this.perKm,
  });

  final int baseFare;
  final int perKm;

  factory AbujaTierRate.fromMap(Map<String, dynamic>? map, AbujaTierRate fallback) {
    if (map == null) return fallback;
    return AbujaTierRate(
      baseFare: (map['baseFare'] as num?)?.toInt() ?? fallback.baseFare,
      perKm: (map['perKm'] as num?)?.toInt() ?? fallback.perKm,
    );
  }
}

class AbujaPricingConfig {
  const AbujaPricingConfig({
    this.minFare = 1000,
    this.surgeMultiplier = 1.0,
    this.tiers = const {
      'economy': AbujaTierRate(baseFare: 1400, perKm: 300),
      'comfort': AbujaTierRate(baseFare: 2200, perKm: 450),
      'suv': AbujaTierRate(baseFare: 4200, perKm: 800),
      'bike': AbujaTierRate(baseFare: 700, perKm: 180),
    },
  });

  final int minFare;
  final double surgeMultiplier;
  final Map<String, AbujaTierRate> tiers;

  int calculateFare(String tierId, double distanceKm) {
    const defaults = AbujaPricingConfig();
    final rate = tiers[tierId] ??
        defaults.tiers[tierId] ??
        const AbujaTierRate(baseFare: 1400, perKm: 300);
    final raw = (rate.baseFare + (rate.perKm * distanceKm)) * surgeMultiplier;
    final rounded = ((raw / 100).round()) * 100;
    return rounded < minFare ? minFare : rounded;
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
      surgeMultiplier:
          (d['surgeMultiplier'] as num?)?.toDouble() ?? defaults.surgeMultiplier,
      tiers: parsed,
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

  Future<void> init() async {
    if (_initialized) return;
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      _initialized = true;
    } catch (_) {
      _initialized = false;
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
    try {
      var user = _auth!.currentUser;
      if (user == null) {
        final cred = await _auth!.signInAnonymously();
        user = cred.user;
      }
      if (user != null) {
        final userDoc = _db!.collection('users').doc(user.uid);
        final snap = await userDoc.get();
        if (!snap.exists) {
          await userDoc.set({
            'uid': user.uid,
            'name': name,
            'phone': phone,
            'role': role,
            'accountTier': accountTier,
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        } else {
          await userDoc.update({
            'name': name,
            'phone': phone,
            'accountTier': accountTier,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      }
      return user;
    } catch (_) {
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
    final user = await ensureSignedIn(
      name: name,
      phone: phone,
      role: 'driver',
    );
    if (user == null) return;
    await _db!.collection('drivers').doc(user.uid).set({
      'uid': user.uid,
      'name': name,
      'phone': phone,
      'vehicle': vehicle,
      'plate': plate,
      'tier': tier,
      'online': online,
      'lat': lat,
      'lng': lng,
      'verified': true,
      'rating': 4.9,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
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
    try {
      final user = await ensureSignedIn(
        name: riderName,
        phone: riderPhone,
        role: 'rider',
      );
      if (user == null) return null;
      final doc = await _db!.collection('rides').add({
        'riderId': user.uid,
        'riderName': riderName,
        'riderPhone': riderPhone,
        'driverId': null,
        'driverName': null,
        'driverPhone': null,
        'driverVehicle': null,
        'driverPlate': null,
        'pickup': pickup,
        'destination': destination,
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
    } catch (_) {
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
  }) async {
    if (!_initialized) return false;
    try {
      final user = await ensureSignedIn(
        name: driverName,
        phone: driverPhone,
        role: 'driver',
      );
      if (user == null) return false;
      await _db!.collection('rides').doc(rideId).update({
        'driverId': user.uid,
        'driverName': driverName,
        'driverPhone': driverPhone,
        'driverVehicle': driverVehicle,
        'driverPlate': driverPlate,
        'status': 'accepted',
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (_) {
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
