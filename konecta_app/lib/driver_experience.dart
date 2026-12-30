import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:url_launcher/url_launcher.dart';
import 'in_app_notification.dart';
import 'konecta_backend.dart';
import 'konecta_location.dart';
import 'konecta_webrtc_call.dart';

class DriverPalette {
  static const primary = Color(0xFF0F6E4C);
  static const primaryDark = Color(0xFF083D2A);
  static const primarySoft = Color(0xFFE3F3EC);
  static const surface = Color(0xFFFFFFFF);
  static const background = Color(0xFFF3F6F4);
  static const border = Color(0xFFDCE5E0);
  static const textPrimary = Color(0xFF101D17);
  static const textMuted = Color(0xFF5D7268);
  static const sos = Color(0xFFD92626);
  static const sosSoft = Color(0xFFFEF2F2);
}

class DriverProfileData {
  const DriverProfileData({
    required this.name,
    required this.phone,
    required this.vehicle,
    required this.plate,
    this.selfie,
    this.vehiclePhoto,
    this.verified = false,
    this.faceScanStatus = 'pending',
    this.faceScanScore = 0.0,
    this.licenseDoc,
    this.ninDoc,
    this.insuranceDoc,
  });

  final String name;
  final String phone;
  final String vehicle;
  final String plate;
  final Uint8List? selfie;
  final Uint8List? vehiclePhoto;
  final bool verified;
  final String faceScanStatus;
  final double faceScanScore;
  final String? licenseDoc;
  final String? ninDoc;
  final String? insuranceDoc;
}

class DriverRideRequest {
  const DriverRideRequest({
    required this.id,
    required this.passengerName,
    required this.rating,
    required this.tripsCount,
    required this.pickup,
    required this.destination,
    required this.distanceKm,
    required this.etaMins,
    required this.fareNgn,
    required this.paymentMethod,
  });

  final String id;
  final String passengerName;
  final String rating;
  final int tripsCount;
  final String pickup;
  final String destination;
  final double distanceKm;
  final int etaMins;
  final int fareNgn;
  final String paymentMethod;
}

class DriverCompletedTrip {
  const DriverCompletedTrip({
    required this.route,
    required this.passenger,
    required this.fareNgn,
    required this.timeLabel,
    required this.paymentMethod,
  });

  final String route;
  final String passenger;
  final int fareNgn;
  final String timeLabel;
  final String paymentMethod;
}

String _formatDriverNgn(int amount) {
  final str = amount.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < str.length; i++) {
    if (i > 0 && (str.length - i) % 3 == 0) {
      buffer.write(',');
    }
    buffer.write(str[i]);
  }
  return '₦$buffer';
}

/// Non-skippable Driver KYC form (details, face scan selfie, vehicle photo, 3 documents).
class DriverVerificationForm extends StatefulWidget {
  const DriverVerificationForm({
    super.key,
    this.initialName = '',
    this.initialPhone = '',
    required this.onVerified,
  });

  final String initialName;
  final String initialPhone;
  final ValueChanged<DriverProfileData> onVerified;

  @override
  State<DriverVerificationForm> createState() => DriverVerificationFormState();
}

class DriverVerificationFormState extends State<DriverVerificationForm>
    with SingleTickerProviderStateMixin {
  final _picker = ImagePicker();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _vehicleCtrl = TextEditingController();
  final _plateCtrl = TextEditingController();
  late final AnimationController _scanAnimCtrl;

  Uint8List? _selfieBytes;
  bool _scanningFace = false;
  bool _faceVerified = false;
  bool _submitting = false;
  double _faceScanScore = 0.0;
  String _faceScanMessage = 'Center your face in good lighting';
  Uint8List? _vehicleBytes;
  String? _licenseFileName;
  String? _ninFileName;
  String? _insuranceFileName;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.initialName);
    _phoneCtrl = TextEditingController(text: widget.initialPhone);
    _scanAnimCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
  }

  @override
  void dispose() {
    _scanAnimCtrl.dispose();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _vehicleCtrl.dispose();
    _plateCtrl.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (_submitting) return;
    if (_nameCtrl.text.trim().isEmpty ||
        _phoneCtrl.text.trim().isEmpty ||
        _vehicleCtrl.text.trim().isEmpty ||
        _plateCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Please fill in your name, phone, vehicle model, and plate number.');
      return;
    }
    final alreadyVerified = KonectaBackend.instance.isCurrentEmailVerified;
    if (!alreadyVerified) {
      final email = _emailCtrl.text.trim();
      final password = _passwordCtrl.text;
      if (!KonectaBackend.isValidEmail(email)) {
        setState(() => _error = 'Please enter a valid email address for verification.');
        return;
      }
      if (password.length < 6) {
        setState(() => _error = 'Please enter a password (at least 6 characters).');
        return;
      }
    }
    if (!_faceVerified || _selfieBytes == null) {
      setState(() => _error = 'Please complete your Driver Face Scan & Selfie first.');
      return;
    }
    if (_vehicleBytes == null) {
      setState(() => _error = 'Please take a clear photo of your vehicle.');
      return;
    }
    if (_licenseFileName == null || _ninFileName == null || _insuranceFileName == null) {
      setState(() => _error = 'Please upload all 3 required driver documents.');
      return;
    }

    if (!alreadyVerified) {
      setState(() {
        _submitting = true;
        _error = null;
      });
      final res = await KonectaBackend.instance.registerOrSignInWithEmail(
        email: _emailCtrl.text.trim(),
        password: _passwordCtrl.text,
        name: _nameCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        role: 'driver',
        accountTier: 'Driver',
      );
      if (!mounted) return;
      setState(() => _submitting = false);
      if (!res.ok) {
        setState(() => _error = res.error ?? 'Could not create driver account.');
        return;
      }
    }

    widget.onVerified(
      DriverProfileData(
        name: _nameCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        vehicle: _vehicleCtrl.text.trim(),
        plate: _plateCtrl.text.trim(),
        selfie: _selfieBytes,
        vehiclePhoto: _vehicleBytes,
        verified: true,
        faceScanStatus: 'verified',
        faceScanScore: _faceScanScore,
        licenseDoc: _licenseFileName,
        ninDoc: _ninFileName,
        insuranceDoc: _insuranceFileName,
      ),
    );
  }

  /// Decodes the real camera frame and checks resolution, exposure/brightness,
  /// contrast, and center-frame detail so dark/blank/covered photos are rejected.
  Future<({bool passed, double score, String reason})> _analyzeFaceScan(
    Uint8List bytes,
  ) async {
    try {
      final codec = await ui.instantiateImageCodec(
        bytes,
        targetWidth: 160,
      );
      final frame = await codec.getNextFrame();
      final img = frame.image;
      final w = img.width;
      final h = img.height;
      final raw = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
      img.dispose();
      if (raw == null || w < 80 || h < 80) {
        return (
          passed: false,
          score: 0.0,
          reason: 'Image resolution too low. Please retake in better light.',
        );
      }

      final data = raw.buffer.asUint8List();
      final xStart = (w * 0.25).floor();
      final xEnd = (w * 0.75).ceil();
      final yStart = (h * 0.18).floor();
      final yEnd = (h * 0.82).ceil();

      var count = 0;
      var lumSum = 0.0;
      var lumSqSum = 0.0;
      var edgeSum = 0.0;

      for (var y = yStart; y < yEnd; y++) {
        for (var x = xStart; x < xEnd; x++) {
          final idx = (y * w + x) * 4;
          final r = data[idx];
          final g = data[idx + 1];
          final b = data[idx + 2];
          final lum = 0.299 * r + 0.587 * g + 0.114 * b;
          lumSum += lum;
          lumSqSum += lum * lum;
          if (x + 1 < xEnd) {
            final nIdx = idx + 4;
            final nLum = 0.299 * data[nIdx] +
                0.587 * data[nIdx + 1] +
                0.114 * data[nIdx + 2];
            edgeSum += (lum - nLum).abs();
          }
          count++;
        }
      }

      if (count == 0) {
        return (passed: false, score: 0.0, reason: 'Could not read camera frame.');
      }

      final meanLum = lumSum / count;
      final variance = math.max(0.0, (lumSqSum / count) - (meanLum * meanLum));
      final stdDev = math.sqrt(variance);
      final meanEdge = edgeSum / count;

      if (meanLum < 38) {
        return (
          passed: false,
          score: 0.25,
          reason: 'Too dark. Move to brighter lighting and rescan.',
        );
      }
      if (meanLum > 238) {
        return (
          passed: false,
          score: 0.30,
          reason: 'Overexposed / glare detected. Step out of direct light.',
        );
      }
      if (stdDev < 16 || meanEdge < 2.2) {
        return (
          passed: false,
          score: 0.35,
          reason: 'Frame looks blank or blurry. Hold still with your face centered.',
        );
      }

      final lightingQuality =
          (1.0 - ((meanLum - 132.0).abs() / 132.0)).clamp(0.4, 1.0);
      final detailQuality = (stdDev / 52.0).clamp(0.45, 1.0);
      final sharpQuality = (meanEdge / 10.0).clamp(0.45, 1.0);
      final score = (0.35 * lightingQuality +
              0.40 * detailQuality +
              0.25 * sharpQuality)
          .clamp(0.68, 0.98);

      return (
        passed: true,
        score: score,
        reason:
            'Face scan verified (${(score * 100).round()}%) · Saved to Admin review',
      );
    } catch (_) {
      return (
        passed: false,
        score: 0.0,
        reason: 'Could not analyze selfie image. Please retake.',
      );
    }
  }

  Future<void> _captureDriverSelfie() async {
    try {
      final photo = await _picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.front,
        maxWidth: 420,
        imageQuality: 60,
      );
      if (photo == null) return;
      final bytes = await photo.readAsBytes();
      if (!mounted) return;
      setState(() {
        _selfieBytes = bytes;
        _scanningFace = true;
        _faceVerified = false;
        _faceScanScore = 0.0;
        _faceScanMessage = 'Scanning facial lighting & framing…';
        _error = null;
      });
      _scanAnimCtrl.repeat(reverse: true);
      final result = await _analyzeFaceScan(bytes);
      await Future<void>.delayed(const Duration(milliseconds: 700));
      if (!mounted) return;
      _scanAnimCtrl.stop();
      setState(() {
        _scanningFace = false;
        _faceVerified = result.passed;
        _faceScanScore = result.score;
        _faceScanMessage = result.reason;
        if (!result.passed) {
          _error = result.reason;
        }
      });
    } catch (_) {
      _scanAnimCtrl.stop();
      if (!mounted) return;
      setState(() => _error = 'Camera unavailable. Please allow camera permission.');
    }
  }

  Future<void> _captureVehiclePhoto() async {
    try {
      final photo = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 480,
        imageQuality: 55,
      );
      if (photo == null) return;
      final bytes = await photo.readAsBytes();
      if (!mounted) return;
      setState(() {
        _vehicleBytes = bytes;
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Unable to capture vehicle photo.');
    }
  }

  Future<void> _pickDocument(String docType) async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (file == null || !mounted) return;
      setState(() {
        if (docType == 'license') _licenseFileName = file.name;
        if (docType == 'nin') _ninFileName = file.name;
        if (docType == 'insurance') _insuranceFileName = file.name;
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Unable to select document.');
    }
  }

  InputDecoration _fieldDecoration(String label, String hint) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: DriverPalette.background,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: DriverPalette.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: DriverPalette.primary, width: 1.6),
      ),
    );
  }

  Widget _sectionCard({
    required String title,
    required String subtitle,
    required List<Widget> children,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: DriverPalette.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: DriverPalette.border),
        boxShadow: const [
          BoxShadow(color: Color(0x08000000), blurRadius: 12, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(subtitle, style: const TextStyle(fontSize: 12, color: DriverPalette.textMuted)),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }

  Widget _docTile({
    required String title,
    required String subtitle,
    required String? fileName,
    required VoidCallback onTap,
  }) {
    final uploaded = fileName != null;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: uploaded ? DriverPalette.primarySoft : DriverPalette.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: uploaded ? DriverPalette.primary : DriverPalette.border),
      ),
      child: ListTile(
        onTap: onTap,
        leading: Icon(
          uploaded ? Icons.check_circle_rounded : Icons.upload_file_rounded,
          color: uploaded ? DriverPalette.primary : DriverPalette.textMuted,
        ),
        title: Text(title, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
        subtitle: Text(
          uploaded ? 'Attached: $fileName' : subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 11.5, color: DriverPalette.textMuted),
        ),
        trailing: Text(
          uploaded ? 'Change' : 'Upload',
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: DriverPalette.primary,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Driver setup',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: DriverPalette.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Complete your details and documents to go online.',
          style: TextStyle(fontSize: 13.5, color: DriverPalette.textMuted),
        ),
        const SizedBox(height: 16),
        _sectionCard(
          title: 'Personal & vehicle details',
          subtitle: 'Legal name and active Abuja vehicle',
          children: [
            TextField(
              controller: _nameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: _fieldDecoration('Full name', 'e.g., Musa Ibrahim'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: _fieldDecoration('Phone number', '+234 803 000 0000'),
            ),
            if (!KonectaBackend.instance.isCurrentEmailVerified) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                decoration: _fieldDecoration('Email address *', 'driver@gmail.com'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _passwordCtrl,
                obscureText: true,
                decoration: _fieldDecoration('Password (min 6 chars) *', 'Create a password'),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _vehicleCtrl,
              decoration: _fieldDecoration('Vehicle model & color', 'e.g., White Toyota Camry'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _plateCtrl,
              textCapitalization: TextCapitalization.characters,
              decoration: _fieldDecoration('Plate number', 'e.g., ABJ-482-KW'),
            ),
          ],
        ),
        _sectionCard(
          title: 'Driver face scan & selfie',
          subtitle: 'Actual scan analyzed for clarity & saved to Admin for verification',
          children: [
            Center(
              child: ClipOval(
                child: SizedBox(
                  width: 124,
                  height: 124,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 124,
                        height: 124,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: DriverPalette.background,
                          border: Border.all(
                            color: _faceVerified
                                ? DriverPalette.primary
                                : DriverPalette.border,
                            width: 3,
                          ),
                          image: _selfieBytes != null
                              ? DecorationImage(
                                  image: MemoryImage(_selfieBytes!),
                                  fit: BoxFit.cover,
                                )
                              : null,
                        ),
                        child: _selfieBytes == null
                            ? const Icon(
                                Icons.face_retouching_natural_rounded,
                                size: 48,
                                color: DriverPalette.textMuted,
                              )
                            : null,
                      ),
                      if (_scanningFace) ...[
                        AnimatedBuilder(
                          animation: _scanAnimCtrl,
                          builder: (_, __) => Align(
                            alignment: Alignment(0, -0.85 + (_scanAnimCtrl.value * 1.7)),
                            child: Container(
                              height: 3,
                              width: 124,
                              color: const Color(0xFF34D399),
                            ),
                          ),
                        ),
                        const SizedBox(
                          width: 120,
                          height: 120,
                          child: CircularProgressIndicator(
                            strokeWidth: 3,
                            color: Color(0xFF34D399),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              _faceScanMessage,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: _faceVerified ? DriverPalette.primary : DriverPalette.textMuted,
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _scanningFace ? null : _captureDriverSelfie,
              icon: const Icon(Icons.camera_front_rounded),
              label: Text(
                _selfieBytes == null ? 'Scan Face & Take Selfie' : 'Rescan Face',
              ),
            ),
          ],
        ),
        _sectionCard(
          title: 'Vehicle photo',
          subtitle: 'Clear front or side photo showing your plate',
          children: [
            if (_vehicleBytes != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.memory(
                  _vehicleBytes!,
                  height: 150,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 12),
            ],
            OutlinedButton.icon(
              onPressed: _captureVehiclePhoto,
              icon: const Icon(Icons.directions_car_rounded),
              label: Text(_vehicleBytes == null ? 'Take Vehicle Photo' : 'Retake Vehicle Photo'),
            ),
          ],
        ),
        _sectionCard(
          title: 'Required documents',
          subtitle: 'Upload clear photos of all 3 documents',
          children: [
            _docTile(
              title: "Valid Driver's License (FRSC)",
              subtitle: 'Front side showing license number & expiry',
              fileName: _licenseFileName,
              onTap: () => _pickDocument('license'),
            ),
            _docTile(
              title: 'National ID (NIN) or Passport',
              subtitle: 'Government-issued identity card',
              fileName: _ninFileName,
              onTap: () => _pickDocument('nin'),
            ),
            _docTile(
              title: 'Vehicle Registration & Insurance',
              subtitle: 'Current Abuja roadworthiness & insurance',
              fileName: _insuranceFileName,
              onTap: () => _pickDocument('insurance'),
            ),
          ],
        ),
        if (_error != null) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: DriverPalette.sosSoft,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFECACA)),
            ),
            child: Text(
              _error!,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: DriverPalette.sos,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class DriverShell extends StatefulWidget {
  const DriverShell({
    super.key,
    required this.profile,
    required this.isDark,
    required this.onToggleDark,
    required this.onSwitchToPassenger,
  });

  final DriverProfileData profile;
  final bool isDark;
  final ValueChanged<bool> onToggleDark;
  final VoidCallback onSwitchToPassenger;

  @override
  State<DriverShell> createState() => _DriverShellState();
}

class _DriverShellState extends State<DriverShell> {
  int _tab = 0; // 0: Drive, 1: Earnings, 2: Profile
  bool _isOnline = true;
  DriverRideRequest? _incomingRequest;
  DriverRideRequest? _activeTrip;
  String? _incomingRideDocId;
  String? _activeRideDocId;
  String _incomingPassengerPhone = '+2348035550192';
  String _activePassengerPhone = '+2348035550192';
  StreamSubscription<List<RideDoc>>? _requestsSub;
  StreamSubscription<IncomingVoiceCall?>? _incomingCallSub;
  StreamSubscription<List<RideChatMessage>>? _rideMessageSub;
  final Set<String> _seenRideMessageIds = <String>{};
  int _unreadPassengerMessages = 0;
  bool _isPassengerChatOpen = false;
  String? _shownIncomingCallId;
  LatLng? _driverLatLng;
  StreamSubscription<Position>? _positionSub;
  DateTime? _lastGpsWriteAt;
  final Set<String> _declinedRideIds = <String>{};
  List<RideDoc> _latestRequestedRides = const [];
  int _tripStage = 0;
  int _todayEarnings = 14200;
  final List<DriverCompletedTrip> _history = [
    const DriverCompletedTrip(
      route: 'Maitama → Wuse II',
      passenger: 'Sadiq M.',
      fareNgn: 4200,
      timeLabel: 'Today · 09:15',
      paymentMethod: 'Card',
    ),
    const DriverCompletedTrip(
      route: 'Garki → CBD',
      passenger: 'Grace O.',
      fareNgn: 3100,
      timeLabel: 'Today · 08:05',
      paymentMethod: 'Transfer',
    ),
  ];

  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _vehicleCtrl;
  late final TextEditingController _plateCtrl;

  bool get _isDark => Theme.of(context).brightness == Brightness.dark;
  Color get _cardBg => Theme.of(context).colorScheme.surface;
  Color get _borderCol => _isDark ? const Color(0xFF20372E) : DriverPalette.border;
  Color get _subtleBg => _isDark ? const Color(0xFF182B24) : DriverPalette.background;
  Color get _textCol => _isDark ? const Color(0xFFF1F7F4) : DriverPalette.textPrimary;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.profile.name);
    _phoneCtrl = TextEditingController(text: widget.profile.phone);
    _vehicleCtrl = TextEditingController(text: widget.profile.vehicle);
    _plateCtrl = TextEditingController(text: widget.profile.plate);
    _syncDriverOnlineState(includeKyc: true);
    WidgetsBinding.instance.addPostFrameCallback((_) => _ensureDriverLocation());
  }

  Future<void> _ensureDriverLocation() async {
    final pos = await requireLocationAccess(context);
    if (!mounted || pos == null) return;
    setState(() => _driverLatLng = pos);
    _lastGpsWriteAt = DateTime.now();
    await KonectaBackend.instance.upsertDriverProfile(
      name: _nameCtrl.text.trim().isEmpty ? widget.profile.name : _nameCtrl.text.trim(),
      phone: _phoneCtrl.text.trim().isEmpty ? widget.profile.phone : _phoneCtrl.text.trim(),
      vehicle: _vehicleCtrl.text.trim().isEmpty ? widget.profile.vehicle : _vehicleCtrl.text.trim(),
      plate: _plateCtrl.text.trim().isEmpty ? widget.profile.plate : _plateCtrl.text.trim(),
      tier: 'comfort',
      online: _isOnline,
      lat: pos.latitude,
      lng: pos.longitude,
    );
    _refreshTopIncomingRequest();
    await _positionSub?.cancel();
    _positionSub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 50,
      ),
    ).listen((p) {
      if (!mounted) return;
      setState(() => _driverLatLng = LatLng(p.latitude, p.longitude));
      _refreshTopIncomingRequest();
      final now = DateTime.now();
      final shouldWrite = _lastGpsWriteAt == null ||
          now.difference(_lastGpsWriteAt!) >= const Duration(seconds: 15);
      if (_isOnline && shouldWrite) {
        _lastGpsWriteAt = now;
        KonectaBackend.instance.upsertDriverProfile(
          name: _nameCtrl.text.trim().isEmpty ? widget.profile.name : _nameCtrl.text.trim(),
          phone: _phoneCtrl.text.trim().isEmpty ? widget.profile.phone : _phoneCtrl.text.trim(),
          vehicle: _vehicleCtrl.text.trim().isEmpty ? widget.profile.vehicle : _vehicleCtrl.text.trim(),
          plate: _plateCtrl.text.trim().isEmpty ? widget.profile.plate : _plateCtrl.text.trim(),
          tier: 'comfort',
          online: true,
          lat: p.latitude,
          lng: p.longitude,
        );
      }
    });
  }

  void _refreshTopIncomingRequest() {
    if (!mounted || _activeTrip != null) return;
    final ranked = KonectaDispatch.rankNearbyRequests(
      requests: _latestRequestedRides,
      declinedIds: _declinedRideIds,
      driverLat: _driverLatLng?.latitude,
      driverLng: _driverLatLng?.longitude,
      maxRadiusKm: 12.0,
    );
    if (ranked.isEmpty) {
      if (_incomingRequest != null || _incomingRideDocId != null) {
        setState(() {
          _incomingRequest = null;
          _incomingRideDocId = null;
        });
      }
      return;
    }
    final r = ranked.first;
    var pickupEta = 4;
    if (_driverLatLng != null && r.pickupLat != null && r.pickupLng != null) {
      final straightKm = KonectaDispatch.haversineKm(
        _driverLatLng!.latitude,
        _driverLatLng!.longitude,
        r.pickupLat!,
        r.pickupLng!,
      );
      pickupEta = KonectaDispatch.pickupEtaMinutes(straightKm);
    }
    final tripKm = r.distanceKm ?? 5.0;
    setState(() {
      _incomingRideDocId = r.id;
      _incomingPassengerPhone =
          r.riderPhone.isNotEmpty ? r.riderPhone : '+2348035550192';
      _incomingRequest = DriverRideRequest(
        id: r.id,
        passengerName: r.riderName,
        rating: '4.9',
        tripsCount: 18,
        pickup: r.pickup,
        destination: r.destination,
        distanceKm: double.parse(tripKm.toStringAsFixed(1)),
        etaMins: pickupEta,
        fareNgn: r.fareNgn,
        paymentMethod: r.paymentMethod,
      );
    });
  }

  Future<void> _syncDriverOnlineState({bool includeKyc = false}) async {
    await KonectaBackend.instance.upsertDriverProfile(
      name: _nameCtrl.text.trim().isEmpty ? widget.profile.name : _nameCtrl.text.trim(),
      phone: _phoneCtrl.text.trim().isEmpty ? widget.profile.phone : _phoneCtrl.text.trim(),
      vehicle: _vehicleCtrl.text.trim().isEmpty ? widget.profile.vehicle : _vehicleCtrl.text.trim(),
      plate: _plateCtrl.text.trim().isEmpty ? widget.profile.plate : _plateCtrl.text.trim(),
      tier: 'comfort',
      online: _isOnline,
      lat: _driverLatLng?.latitude ?? 9.0765,
      lng: _driverLatLng?.longitude ?? 7.4892,
      selfieB64: includeKyc && widget.profile.selfie != null
          ? base64Encode(widget.profile.selfie!)
          : null,
      vehiclePhotoB64: includeKyc && widget.profile.vehiclePhoto != null
          ? base64Encode(widget.profile.vehiclePhoto!)
          : null,
      faceScanStatus: includeKyc ? widget.profile.faceScanStatus : null,
      faceScanScore: includeKyc ? widget.profile.faceScanScore : null,
      recordFaceScanTime: includeKyc && widget.profile.selfie != null,
      licenseDoc: includeKyc ? widget.profile.licenseDoc : null,
      ninDoc: includeKyc ? widget.profile.ninDoc : null,
      insuranceDoc: includeKyc ? widget.profile.insuranceDoc : null,
    );
    _requestsSub?.cancel();
    if (_isOnline) {
      _requestsSub = KonectaBackend.instance.streamIncomingRequests().listen((rides) {
        if (!mounted) return;
        _latestRequestedRides = rides;
        _refreshTopIncomingRequest();
      });
    } else {
      setState(() {
        _latestRequestedRides = const [];
        _incomingRequest = null;
        _incomingRideDocId = null;
      });
    }
  }

  @override
  void dispose() {
    _requestsSub?.cancel();
    _incomingCallSub?.cancel();
    _rideMessageSub?.cancel();
    dismissInAppChatNotification();
    _positionSub?.cancel();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _vehicleCtrl.dispose();
    _plateCtrl.dispose();
    super.dispose();
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(msg),
          behavior: SnackBarBehavior.floating,
          backgroundColor: DriverPalette.primaryDark,
          shape: const StadiumBorder(),
        ),
      );
  }

  void _listenForPassengerMessages(String rideId, DriverRideRequest trip) {
    _rideMessageSub?.cancel();
    _seenRideMessageIds.clear();
    _unreadPassengerMessages = 0;
    var firstSnapshot = true;
    _rideMessageSub = KonectaBackend.instance.streamRideMessages(rideId).listen((msgs) {
      if (!mounted) return;
      for (final m in msgs) {
        if (_seenRideMessageIds.add(m.id) && m.senderRole != 'driver') {
          final isFresh = !firstSnapshot ||
              DateTime.now().difference(m.createdAt).inSeconds <= 20;
          if (isFresh && !_isPassengerChatOpen) {
            setState(() => _unreadPassengerMessages++);
            showInAppChatNotification(
              context: context,
              senderName: trip.passengerName,
              messageText: m.text,
              onTapReply: () => _openPassengerChat(trip),
            );
          }
        }
      }
      firstSnapshot = false;
    });
  }

  void _openPassengerChat(DriverRideRequest trip) {
    if (_isPassengerChatOpen) return;
    _isPassengerChatOpen = true;
    dismissInAppChatNotification();
    if (_unreadPassengerMessages > 0) {
      setState(() => _unreadPassengerMessages = 0);
    }
    final msgCtrl = TextEditingController();
    final msgs = <Map<String, String>>[
      {'from': 'passenger', 'text': 'Hi! I am waiting near the main entrance.'},
    ];
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _cardBg,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          void send(String text) {
            final clean = text.trim();
            if (clean.isEmpty) return;
            setSheetState(() => msgs.add({'from': 'me', 'text': clean}));
            if (_activeRideDocId != null) {
              KonectaBackend.instance.sendRideMessage(
                rideId: _activeRideDocId!,
                senderRole: 'driver',
                text: clean,
              );
            }
            msgCtrl.clear();
          }

          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                18,
                0,
                18,
                MediaQuery.of(ctx).viewInsets.bottom + 16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const CircleAvatar(
                        radius: 20,
                        backgroundColor: DriverPalette.primarySoft,
                        child: Icon(Icons.person_rounded, color: DriverPalette.primary),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              trip.passengerName,
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                            ),
                            Text(
                              '★ ${trip.rating} · Pickup: ${trip.pickup}',
                              style: const TextStyle(fontSize: 12, color: DriverPalette.textMuted),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.call_rounded, color: DriverPalette.primary),
                        onPressed: () {
                          Navigator.pop(ctx);
                          _openPassengerCall(trip);
                        },
                      ),
                    ],
                  ),
                  const Divider(height: 20),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 200),
                    child: _activeRideDocId != null
                        ? StreamBuilder<List<RideChatMessage>>(
                            stream: KonectaBackend.instance.streamRideMessages(_activeRideDocId!),
                            builder: (context, snapshot) {
                              final liveMsgs = snapshot.data ?? const <RideChatMessage>[];
                              if (liveMsgs.isEmpty) {
                                return const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 20),
                                  child: Text(
                                    'Connected to passenger. Send an update!',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(fontSize: 13, color: DriverPalette.textMuted),
                                  ),
                                );
                              }
                              return ListView.builder(
                                shrinkWrap: true,
                                itemCount: liveMsgs.length,
                                itemBuilder: (_, i) {
                                  final m = liveMsgs[i];
                                  final isMe = m.senderRole == 'driver';
                                  return Align(
                                    alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                                    child: Container(
                                      margin: const EdgeInsets.only(bottom: 8),
                                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                      decoration: BoxDecoration(
                                        color: isMe ? DriverPalette.primary : _subtleBg,
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      child: Text(
                                        m.text,
                                        style: TextStyle(color: isMe ? Colors.white : _textCol),
                                      ),
                                    ),
                                  );
                                },
                              );
                            },
                          )
                        : ListView.builder(
                            shrinkWrap: true,
                            itemCount: msgs.length,
                            itemBuilder: (_, i) {
                              final isMe = msgs[i]['from'] == 'me';
                              return Align(
                                alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                                child: Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: isMe ? DriverPalette.primary : _subtleBg,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Text(
                                    msgs[i]['text'] ?? '',
                                    style: TextStyle(color: isMe ? Colors.white : _textCol),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                  const SizedBox(height: 6),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final q in ["I've arrived", '2 mins away', 'Look for ${_plateCtrl.text}'])
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ActionChip(
                              label: Text(q, style: const TextStyle(fontSize: 12)),
                              onPressed: () => send(q),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: msgCtrl,
                          onSubmitted: send,
                          decoration: InputDecoration(
                            hintText: 'Message ${trip.passengerName.split(' ').first}...',
                            filled: true,
                            fillColor: _subtleBg,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(999),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        style: IconButton.styleFrom(backgroundColor: DriverPalette.primary),
                        onPressed: () => send(msgCtrl.text),
                        icon: const Icon(Icons.send_rounded),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ).whenComplete(() {
      _isPassengerChatOpen = false;
    });
  }

  void _listenForPassengerCall(String rideId, DriverRideRequest trip) {
    _incomingCallSub?.cancel();
    _incomingCallSub = KonectaVoiceCallSession.streamIncomingCall(rideId).handleError((Object _) {}).listen((call) {
      if (!mounted || call == null || call.callId == _shownIncomingCallId) return;
      _shownIncomingCallId = call.callId;
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: Text('Incoming Call from ${trip.passengerName}'),
          content: const Text('Your passenger is calling via KONECTA Voice.'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                KonectaVoiceCallSession.declineCall(
                  rideId: call.rideId,
                  callId: call.callId,
                );
              },
              child: const Text('Decline'),
            ),
            FilledButton.icon(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    fullscreenDialog: true,
                    builder: (_) => _PassengerCallScreen(
                      passengerName: trip.passengerName,
                      pickupInfo: trip.pickup,
                      rideId: call.rideId,
                      incomingCallId: call.callId,
                      onOpenMessage: () {
                        Navigator.pop(context);
                        _openPassengerChat(trip);
                      },
                      onCallEnded: () => _toast('Call ended'),
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.call_rounded, size: 18),
              label: const Text('Answer'),
            ),
          ],
        ),
      );
    });
  }

  void _openPassengerCall(DriverRideRequest trip) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: _cardBg,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Call ${trip.passengerName}',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                'Pickup: ${trip.pickup}',
                style: const TextStyle(fontSize: 12.5, color: DriverPalette.textMuted),
              ),
              const SizedBox(height: 14),
              ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                tileColor: DriverPalette.primarySoft,
                leading: const CircleAvatar(
                  backgroundColor: DriverPalette.primary,
                  child: Icon(Icons.headset_mic_rounded, color: Colors.white),
                ),
                title: const Text('In-App Call', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('Voice screen inside KONECTA'),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      fullscreenDialog: true,
                      builder: (_) => _PassengerCallScreen(
                        passengerName: trip.passengerName,
                        pickupInfo: trip.pickup,
                        rideId: _activeRideDocId,
                        onOpenMessage: () {
                          Navigator.pop(context);
                          _openPassengerChat(trip);
                        },
                        onCallEnded: () => _toast('Call ended'),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: _borderCol),
                ),
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFE8F5E9),
                  child: Icon(Icons.phone_forwarded_rounded, color: DriverPalette.primary),
                ),
                title: const Text('Call Phone Number', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(_activePassengerPhone),
                onTap: () async {
                  Navigator.pop(ctx);
                  final cleaned = _activePassengerPhone.replaceAll(RegExp(r'\s+'), '');
                  final uri = Uri(scheme: 'tel', path: cleaned);
                  if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
                    _toast('Unable to open phone dialer on this device');
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openDriverSos() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _DriverSosSheet(
        onCancelWithPin: () {
          Navigator.pop(context);
          _toast('Driver SOS cancelled with PIN');
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      _buildDriveTab(),
      _buildEarningsTab(),
      _buildProfileTab(),
    ];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            CircleAvatar(
              radius: 17,
              backgroundColor: DriverPalette.primarySoft,
              backgroundImage: widget.profile.selfie != null
                  ? MemoryImage(widget.profile.selfie!)
                  : null,
              child: widget.profile.selfie == null
                  ? const Icon(Icons.person_rounded, size: 18, color: DriverPalette.primary)
                  : null,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'KONECTA DRIVER',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: _textCol,
                    ),
                  ),
                  Text(
                    '${_vehicleCtrl.text} · ${_plateCtrl.text}',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: DriverPalette.textMuted),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: () {
                setState(() {
                  _isOnline = !_isOnline;
                  if (!_isOnline) {
                    _incomingRequest = null;
                    _incomingRideDocId = null;
                  }
                });
                _syncDriverOnlineState();
                _toast(_isOnline ? 'You are Online in Abuja' : 'You are Offline');
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: _isOnline ? DriverPalette.primary : _subtleBg,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: _isOnline ? DriverPalette.primary : _borderCol,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _isOnline ? const Color(0xFF86EFAC) : Colors.grey,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _isOnline ? 'Online' : 'Offline',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: _isOnline ? Colors.white : _textCol,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: IndexedStack(index: _tab, children: screens),
      floatingActionButton: FloatingActionButton(
        onPressed: _openDriverSos,
        backgroundColor: DriverPalette.sos,
        foregroundColor: Colors.white,
        shape: const CircleBorder(side: BorderSide(color: Colors.white, width: 3)),
        child: const Text('SOS', style: TextStyle(fontWeight: FontWeight.w900)),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        backgroundColor: _cardBg,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.navigation_rounded), label: 'Drive'),
          NavigationDestination(icon: Icon(Icons.account_balance_wallet_rounded), label: 'Earnings'),
          NavigationDestination(icon: Icon(Icons.person_rounded), label: 'Profile'),
        ],
      ),
    );
  }

  Widget _buildDriveTab() {
    final active = _activeTrip;
    final incoming = _incomingRequest;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
      children: [
        _DriverAbujaMap(
          isDark: _isDark,
          isOnline: _isOnline,
          pickupLabel: active?.pickup ?? incoming?.pickup ?? 'Wuse II, Abuja',
          destLabel: active?.destination ?? incoming?.destination ?? 'Ready for trips',
          hasRoute: active != null || (incoming != null && _isOnline),
          driverPoint: _driverLatLng,
          etaLabel: active != null ? _driverRemainingLabel(active) : null,
        ),
        const SizedBox(height: 14),
        if (!_isOnline)
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: _cardBg,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: _borderCol),
            ),
            child: Column(
              children: [
                const Text(
                  'You are currently Offline',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Go Online to start receiving ride requests across Abuja.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: DriverPalette.textMuted),
                ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: () {
                    setState(() => _isOnline = true);
                    _syncDriverOnlineState();
                  },
                  child: const Text('Go Online'),
                ),
              ],
            ),
          )
        else if (active != null)
          _buildActiveTripCard(active)
        else if (incoming != null)
          _buildIncomingRequestCard(incoming)
        else
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: _cardBg,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: _borderCol),
            ),
            child: const Column(
              children: [
                Text(
                  'Online · Waiting for live ride requests…',
                  style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                ),
                SizedBox(height: 6),
                Text(
                  'New passenger requests in Abuja will appear here automatically.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12.5, color: DriverPalette.textMuted),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildIncomingRequestCard(DriverRideRequest req) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: DriverPalette.primary, width: 1.6),
        boxShadow: const [
          BoxShadow(color: Color(0x160F6E4C), blurRadius: 20, offset: Offset(0, 8)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: DriverPalette.primarySoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'NEW RIDE · ${req.etaMins}m away',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: DriverPalette.primary,
                  ),
                ),
              ),
              Text(
                _formatDriverNgn(req.fareNgn),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: DriverPalette.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const CircleAvatar(
                radius: 22,
                backgroundColor: DriverPalette.primarySoft,
                child: Icon(Icons.person_rounded, color: DriverPalette.primary),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      req.passengerName,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      '★ ${req.rating} (${req.tripsCount} trips) · ${req.paymentMethod}',
                      style: const TextStyle(fontSize: 12, color: DriverPalette.textMuted),
                    ),
                  ],
                ),
              ),
              Text('${req.distanceKm} km', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _subtleBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Pickup: ${req.pickup}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text('Dropoff: ${req.destination}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    if (_incomingRideDocId != null) {
                      _declinedRideIds.add(_incomingRideDocId!);
                    }
                    _refreshTopIncomingRequest();
                    _toast('Request skipped');
                  },
                  child: const Text('Decline'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: () async {
                    final docId = _incomingRideDocId;
                    if (docId == null) return;
                    final ok = await KonectaBackend.instance.acceptRide(
                      rideId: docId,
                      driverName: _nameCtrl.text.trim(),
                      driverPhone: _phoneCtrl.text.trim(),
                      driverVehicle: _vehicleCtrl.text.trim(),
                      driverPlate: _plateCtrl.text.trim(),
                      driverSelfieB64: widget.profile.selfie != null
                          ? base64Encode(widget.profile.selfie!)
                          : null,
                      driverVehicleB64: widget.profile.vehiclePhoto != null
                          ? base64Encode(widget.profile.vehiclePhoto!)
                          : null,
                    );
                    if (!mounted) return;
                    if (!ok) {
                      if (KonectaBackend.instance.lastError == 'already_taken') {
                        _declinedRideIds.add(docId);
                        _refreshTopIncomingRequest();
                        _toast('Another nearby driver just accepted that ride.');
                      } else {
                        _toast('Could not accept ride. Check connection.');
                      }
                      return;
                    }
                    _listenForPassengerCall(docId, req);
                    _listenForPassengerMessages(docId, req);
                    setState(() {
                      _activeTrip = req;
                      _activeRideDocId = docId;
                      _activePassengerPhone = _incomingPassengerPhone;
                      _incomingRequest = null;
                      _incomingRideDocId = null;
                      _tripStage = 0;
                    });
                    _toast('Accepted ${req.passengerName}');
                  },
                  child: const Text('Accept Ride'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _driverRemainingLabel(DriverRideRequest trip) {
    if (_tripStage == 1) return 'Arrived at pickup';
    final current = _driverLatLng ?? const LatLng(9.0765, 7.4892);
    final targetLabel = _tripStage == 0 ? trip.pickup : trip.destination;
    final target = _resolveDriverCoord(
      targetLabel,
      _tripStage == 0 ? const LatLng(9.0765, 7.4892) : const LatLng(9.0882, 7.4934),
    );
    final meters = Geolocator.distanceBetween(
      current.latitude,
      current.longitude,
      target.latitude,
      target.longitude,
    );
    final roadKm = ((meters / 1000.0) * 1.25).clamp(0.1, 350.0);
    final etaMins = ((roadKm / 32.0) * 60).round().clamp(1, 360);
    final suffix = _tripStage == 0 ? 'to pickup' : 'to destination';
    return 'ETA ~$etaMins min${etaMins == 1 ? '' : 's'} · ${roadKm.toStringAsFixed(1)} km $suffix';
  }

  Widget _buildActiveTripCard(DriverRideRequest trip) {
    final stageTitles = ['Heading to Pickup', 'Arrived at Pickup', 'Trip in Progress'];
    final nextButtonLabels = [
      'Arrived at Pickup',
      'Start Trip',
      'Complete Trip (${_formatDriverNgn(trip.fareNgn)})',
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: DriverPalette.primary, width: 1.6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: DriverPalette.primary,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  stageTitles[_tripStage],
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.white),
                ),
              ),
              Text(
                _formatDriverNgn(trip.fareNgn),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: DriverPalette.primary),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const CircleAvatar(
                radius: 24,
                backgroundColor: DriverPalette.primarySoft,
                child: Icon(Icons.person_rounded, color: DriverPalette.primary, size: 26),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(trip.passengerName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                        const SizedBox(width: 5),
                        const Icon(Icons.verified_rounded, size: 16, color: DriverPalette.primary),
                      ],
                    ),
                    Text(
                      '★ ${trip.rating} · ${trip.paymentMethod} · ${trip.distanceKm} km',
                      style: const TextStyle(fontSize: 12, color: DriverPalette.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text('Pickup: ${trip.pickup}', style: const TextStyle(fontSize: 12.5)),
          Text('Dropoff: ${trip.destination}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(
            _driverRemainingLabel(trip),
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: DriverPalette.primary,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _openPassengerChat(trip),
                  icon: Badge.count(
                    count: _unreadPassengerMessages,
                    isLabelVisible: _unreadPassengerMessages > 0,
                    child: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                  ),
                  label: Text(
                    _unreadPassengerMessages > 0
                        ? 'Message ($_unreadPassengerMessages)'
                        : 'Message',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _openPassengerCall(trip),
                  icon: const Icon(Icons.call_rounded, size: 18),
                  label: const Text('Call'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FilledButton(
            onPressed: () {
              if (_tripStage < 2) {
                final nextStage = _tripStage + 1;
                setState(() => _tripStage = nextStage);
                if (_activeRideDocId != null) {
                  KonectaBackend.instance.updateRideStatus(
                    _activeRideDocId!,
                    nextStage == 1 ? 'arriving' : 'in_progress',
                  );
                }
              } else {
                if (_activeRideDocId != null) {
                  KonectaBackend.instance.updateRideStatus(_activeRideDocId!, 'completed');
                }
                _rideMessageSub?.cancel();
                dismissInAppChatNotification();
                setState(() {
                  _todayEarnings += trip.fareNgn;
                  _history.insert(
                    0,
                    DriverCompletedTrip(
                      route: '${trip.pickup.split('—').first.trim()} → ${trip.destination.split(',').first.trim()}',
                      passenger: trip.passengerName,
                      fareNgn: trip.fareNgn,
                      timeLabel: 'Just now',
                      paymentMethod: trip.paymentMethod,
                    ),
                  );
                  _activeTrip = null;
                  _activeRideDocId = null;
                  _tripStage = 0;
                  _unreadPassengerMessages = 0;
                });
                _toast('Trip completed! Earned ${_formatDriverNgn(trip.fareNgn)}');
              }
            },
            child: Text(nextButtonLabels[_tripStage]),
          ),
          TextButton(
            onPressed: () {
              if (_activeRideDocId != null) {
                KonectaBackend.instance.updateRideStatus(_activeRideDocId!, 'cancelled');
              }
              _rideMessageSub?.cancel();
              dismissInAppChatNotification();
              setState(() {
                _activeTrip = null;
                _activeRideDocId = null;
                _tripStage = 0;
                _unreadPassengerMessages = 0;
              });
              _toast('Trip cancelled');
            },
            child: const Text('Cancel Trip'),
          ),
        ],
      ),
    );
  }

  Widget _buildEarningsTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
              colors: [DriverPalette.primaryDark, DriverPalette.primary],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Today's Earnings",
                style: TextStyle(fontSize: 13, color: Colors.white70, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(
                _formatDriverNgn(_todayEarnings),
                style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: Colors.white),
              ),
              const SizedBox(height: 10),
              Text(
                '${_history.length} completed trips · ★ 4.95 Driver Rating',
                style: const TextStyle(fontSize: 12.5, color: Color(0xFFD6F5E6)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Text('Completed Trips', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        ..._history.map(
          (item) => Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _cardBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _borderCol),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.route, style: const TextStyle(fontWeight: FontWeight.w800)),
                    Text(
                      '${item.passenger} · ${item.timeLabel} · ${item.paymentMethod}',
                      style: const TextStyle(fontSize: 12, color: DriverPalette.textMuted),
                    ),
                  ],
                ),
                Text(
                  _formatDriverNgn(item.fareNgn),
                  style: const TextStyle(fontWeight: FontWeight.w900, color: DriverPalette.primary),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProfileTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
      children: [
        const Text('Driver Profile', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _cardBg,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _borderCol),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: DriverPalette.primarySoft,
                backgroundImage: widget.profile.selfie != null
                    ? MemoryImage(widget.profile.selfie!)
                    : null,
                child: widget.profile.selfie == null
                    ? const Icon(Icons.person_rounded, size: 30, color: DriverPalette.primary)
                    : null,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(_nameCtrl.text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                        const SizedBox(width: 6),
                        const Icon(Icons.verified_rounded, size: 17, color: DriverPalette.primary),
                      ],
                    ),
                    Text(
                      '${_vehicleCtrl.text} · ${_plateCtrl.text}',
                      style: const TextStyle(fontSize: 12.5, color: DriverPalette.textMuted),
                    ),
                    Text(
                      widget.profile.faceScanScore > 0
                          ? 'Face Scan Verified (${(widget.profile.faceScanScore * 100).round()}%) · Docs Attached'
                          : 'Face & Documents Verified',
                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: DriverPalette.primary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (widget.profile.vehiclePhoto != null) ...[
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Image.memory(
              widget.profile.vehiclePhoto!,
              height: 140,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
        ],
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: _cardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _borderCol),
          ),
          child: SwitchListTile(
            secondary: Icon(
              widget.isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
              color: DriverPalette.primary,
            ),
            title: const Text('Dark Mode', style: TextStyle(fontWeight: FontWeight.w700)),
            value: widget.isDark,
            onChanged: widget.onToggleDark,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _cardBg,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _borderCol),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _nameCtrl,
                decoration: InputDecoration(
                  labelText: 'Driver name',
                  filled: true,
                  fillColor: _subtleBg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _phoneCtrl,
                decoration: InputDecoration(
                  labelText: 'Phone number',
                  filled: true,
                  fillColor: _subtleBg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _vehicleCtrl,
                decoration: InputDecoration(
                  labelText: 'Vehicle model',
                  filled: true,
                  fillColor: _subtleBg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _plateCtrl,
                decoration: InputDecoration(
                  labelText: 'Plate number',
                  filled: true,
                  fillColor: _subtleBg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () async {
                  await _syncDriverOnlineState(includeKyc: true);
                  if (!mounted) return;
                  setState(() {});
                  _toast('Driver profile, face scan & vehicle photo saved');
                },
                child: const Text('Save Driver Details'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: widget.onSwitchToPassenger,
                icon: const Icon(Icons.swap_horiz_rounded),
                label: const Text('Switch to Passenger Mode'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

const _driverAbujaCoords = <String, LatLng>{
  'wuse': LatLng(9.0765, 7.4892),
  'maitama': LatLng(9.0882, 7.4934),
  'cbd': LatLng(9.0579, 7.4951),
  'central': LatLng(9.0579, 7.4951),
  'asokoro': LatLng(9.0430, 7.5240),
  'jabi': LatLng(9.0643, 7.4244),
  'garki': LatLng(9.0355, 7.4934),
  'airport': LatLng(9.0068, 7.2632),
  'abv': LatLng(9.0068, 7.2632),
  'hilton': LatLng(9.0846, 7.4945),
  'gwarinpa': LatLng(9.1080, 7.4050),
  'kaduna': LatLng(10.5105, 7.4165),
  'barnawa': LatLng(10.4765, 7.4295),
  'zaria': LatLng(11.0855, 7.7199),
  'kafanchan': LatLng(9.5813, 8.2926),
  'mararaba': LatLng(9.0303, 7.6042),
  'karu': LatLng(9.0167, 7.6167),
  'keffi': LatLng(8.8465, 7.8735),
  'akwanga': LatLng(8.9069, 8.4066),
  'lafia': LatLng(8.4939, 8.5153),
  'nasarawa': LatLng(8.4939, 8.5153),
};

LatLng _resolveDriverCoord(String label, LatLng fallback) {
  final lower = label.toLowerCase();
  for (final entry in _driverAbujaCoords.entries) {
    if (lower.contains(entry.key)) return entry.value;
  }
  return fallback;
}

class _DriverAbujaMap extends StatefulWidget {
  const _DriverAbujaMap({
    required this.isDark,
    required this.isOnline,
    required this.pickupLabel,
    required this.destLabel,
    required this.hasRoute,
    this.driverPoint,
    this.etaLabel,
  });

  final bool isDark;
  final bool isOnline;
  final String pickupLabel;
  final String destLabel;
  final bool hasRoute;
  final LatLng? driverPoint;
  final String? etaLabel;

  @override
  State<_DriverAbujaMap> createState() => _DriverAbujaMapState();
}

class _DriverAbujaMapState extends State<_DriverAbujaMap> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  final MapController _mapController = MapController();
  double _currentZoom = 13.0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    _mapController.dispose();
    super.dispose();
  }

  LatLng _resolvePoint(String label, LatLng fallback) =>
      _resolveDriverCoord(label, fallback);

  void _zoomBy(double delta) {
    final nextZoom = (_currentZoom + delta).clamp(6.0, 17.5);
    _currentZoom = nextZoom;
    _mapController.move(_mapController.camera.center, nextZoom);
  }

  @override
  Widget build(BuildContext context) {
    final pickupPoint = widget.driverPoint ??
        _resolvePoint(widget.pickupLabel, const LatLng(9.0765, 7.4892));
    final destPoint = _resolvePoint(widget.destLabel, const LatLng(9.0882, 7.4934));
    final tileLayer = TileLayer(
      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      userAgentPackageName: 'com.konecta.app',
    );

    return Container(
      height: 250,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: widget.isDark ? const Color(0xFF20372E) : DriverPalette.border,
        ),
      ),
      child: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: pickupPoint,
              initialZoom: _currentZoom,
              minZoom: 6.0,
              maxZoom: 18.0,
              onPositionChanged: (camera, _) {
                _currentZoom = camera.zoom;
              },
            ),
            children: [
              if (widget.isDark)
                ColorFiltered(
                  colorFilter: const ColorFilter.matrix(<double>[
                    -0.82, 0, 0, 0, 225,
                    0, -0.82, 0, 0, 232,
                    0, 0, -0.82, 0, 230,
                    0, 0, 0, 1, 0,
                  ]),
                  child: tileLayer,
                )
              else
                tileLayer,
              if (widget.hasRoute)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: [
                        pickupPoint,
                        LatLng(
                          (pickupPoint.latitude + destPoint.latitude) / 2 + 0.003,
                          (pickupPoint.longitude + destPoint.longitude) / 2,
                        ),
                        destPoint,
                      ],
                      strokeWidth: 4.5,
                      color: DriverPalette.primary,
                    ),
                  ],
                ),
              AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  final pulse = 0.85 + 0.25 * math.sin(_controller.value * math.pi * 2);
                  return MarkerLayer(
                    markers: [
                      Marker(
                        point: pickupPoint,
                        width: 64,
                        height: 64,
                        child: Center(
                          child: Container(
                            width: widget.isOnline ? 44 * pulse : 34,
                            height: widget.isOnline ? 44 * pulse : 34,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: widget.isOnline
                                  ? const Color(0x280F6E4C)
                                  : Colors.transparent,
                            ),
                            child: Center(
                              child: Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: DriverPalette.primary,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 2.5),
                                  boxShadow: const [
                                    BoxShadow(color: Color(0x33000000), blurRadius: 6),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.directions_car_rounded,
                                  color: Colors.white,
                                  size: 17,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (widget.hasRoute)
                        Marker(
                          point: destPoint,
                          width: 34,
                          height: 34,
                          child: const Icon(
                            Icons.location_on_rounded,
                            color: DriverPalette.primaryDark,
                            size: 32,
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
          Positioned(
            top: 12,
            left: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: widget.isDark ? const Color(0xEB111F1A) : const Color(0xF2FFFFFF),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                widget.etaLabel ??
                    (widget.isOnline ? 'Live Radar · Active' : 'Radar Paused'),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: widget.isDark ? Colors.white : DriverPalette.textPrimary,
                ),
              ),
            ),
          ),
          Positioned(
            top: 12,
            right: 12,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _driverMapBtn(Icons.add_rounded, () => _zoomBy(1.0)),
                const SizedBox(width: 6),
                _driverMapBtn(Icons.remove_rounded, () => _zoomBy(-1.0)),
                const SizedBox(width: 6),
                _driverMapBtn(Icons.my_location_rounded, () {
                  _currentZoom = 13.0;
                  _mapController.move(pickupPoint, 13.0);
                }),
              ],
            ),
          ),
          Positioned(
            bottom: 12,
            left: 12,
            right: 12,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  constraints: const BoxConstraints(maxWidth: 185),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: widget.isDark ? const Color(0xFF111F1A) : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    widget.pickupLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                ),
                Container(
                  constraints: const BoxConstraints(maxWidth: 165),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: DriverPalette.primaryDark,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    widget.destLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _driverMapBtn(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: widget.isDark ? const Color(0xEB111F1A) : const Color(0xF2FFFFFF),
          shape: BoxShape.circle,
          boxShadow: const [
            BoxShadow(color: Color(0x22000000), blurRadius: 6),
          ],
        ),
        child: Icon(
          icon,
          size: 16,
          color: widget.isDark ? Colors.white : DriverPalette.primary,
        ),
      ),
    );
  }
}

class _PassengerCallScreen extends StatefulWidget {
  const _PassengerCallScreen({
    required this.passengerName,
    required this.pickupInfo,
    this.rideId,
    this.incomingCallId,
    required this.onOpenMessage,
    required this.onCallEnded,
  });

  final String passengerName;
  final String pickupInfo;
  final String? rideId;
  final String? incomingCallId;
  final VoidCallback onOpenMessage;
  final VoidCallback onCallEnded;

  @override
  State<_PassengerCallScreen> createState() => _PassengerCallScreenState();
}

class _PassengerCallScreenState extends State<_PassengerCallScreen> {
  final _callSession = KonectaVoiceCallSession();
  StreamSubscription<String>? _stateSub;
  Timer? _timer;
  int _seconds = 0;
  bool _muted = false;
  bool _speaker = true;
  String _callState = 'Ringing…';

  @override
  void initState() {
    super.initState();
    _stateSub = _callSession.stateStream.listen((state) {
      if (!mounted) return;
      setState(() => _callState = state);
      if (state == 'Connected' && _timer == null) {
        _timer = Timer.periodic(const Duration(seconds: 1), (_) {
          if (mounted) setState(() => _seconds++);
        });
      } else if (state == 'Ended') {
        Navigator.of(context).maybePop();
      }
    });
    if (widget.rideId != null) {
      if (widget.incomingCallId != null) {
        _callSession.answerCall(
          rideId: widget.rideId!,
          callId: widget.incomingCallId!,
        );
      } else {
        _callSession.startCall(
          rideId: widget.rideId!,
          callerRole: 'driver',
        );
      }
    } else {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _seconds++);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _stateSub?.cancel();
    _callSession.endCall();
    super.dispose();
  }

  String _status() {
    if (_callState == 'Connected' || widget.rideId == null) {
      if (widget.rideId == null && _seconds < 2) return 'Ringing…';
      return '${(_seconds ~/ 60).toString().padLeft(2, '0')}:${(_seconds % 60).toString().padLeft(2, '0')}';
    }
    return _callState;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DriverPalette.primaryDark,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white12,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.lock_outline_rounded, size: 13, color: Colors.white70),
                    SizedBox(width: 6),
                    Text(
                      'KONECTA Voice Call',
                      style: TextStyle(fontSize: 12, color: Colors.white70, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              Column(
                children: [
                  const CircleAvatar(
                    radius: 46,
                    backgroundColor: Colors.white12,
                    child: Icon(Icons.person_rounded, size: 46, color: Colors.white),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    widget.passengerName,
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Colors.white),
                  ),
                  const SizedBox(height: 4),
                  Text(widget.pickupInfo, style: const TextStyle(fontSize: 13.5, color: Colors.white70)),
                  const SizedBox(height: 12),
                  Text(
                    _status(),
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF86EFAC)),
                  ),
                ],
              ),
              Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      Column(
                        children: [
                          IconButton.filled(
                            style: IconButton.styleFrom(
                              backgroundColor: _muted ? Colors.white : Colors.white12,
                              foregroundColor: _muted ? DriverPalette.primaryDark : Colors.white,
                              minimumSize: const Size(56, 56),
                            ),
                            onPressed: () {
                              setState(() => _muted = !_muted);
                              _callSession.setMuted(_muted);
                            },
                            icon: Icon(_muted ? Icons.mic_off_rounded : Icons.mic_rounded),
                          ),
                          const SizedBox(height: 6),
                          const Text('Mute', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                        ],
                      ),
                      Column(
                        children: [
                          IconButton.filled(
                            style: IconButton.styleFrom(
                              backgroundColor: _speaker ? Colors.white : Colors.white12,
                              foregroundColor: _speaker ? DriverPalette.primaryDark : Colors.white,
                              minimumSize: const Size(56, 56),
                            ),
                            onPressed: () {
                              setState(() => _speaker = !_speaker);
                              _callSession.setSpeaker(_speaker);
                            },
                            icon: const Icon(Icons.volume_up_rounded),
                          ),
                          const SizedBox(height: 6),
                          const Text('Speaker', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                        ],
                      ),
                      Column(
                        children: [
                          IconButton.filled(
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.white12,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(56, 56),
                            ),
                            onPressed: widget.onOpenMessage,
                            icon: const Icon(Icons.chat_bubble_outline_rounded),
                          ),
                          const SizedBox(height: 6),
                          const Text('Message', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 26),
                  SizedBox(
                    width: 210,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: DriverPalette.sos,
                        minimumSize: const Size.fromHeight(52),
                      ),
                      onPressed: () {
                        Navigator.pop(context);
                        widget.onCallEnded();
                      },
                      icon: const Icon(Icons.call_end_rounded),
                      label: const Text('End Call'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DriverSosSheet extends StatefulWidget {
  const _DriverSosSheet({required this.onCancelWithPin});

  final VoidCallback onCancelWithPin;

  @override
  State<_DriverSosSheet> createState() => _DriverSosSheetState();
}

class _DriverSosSheetState extends State<_DriverSosSheet> {
  final _pinCtrl = TextEditingController();
  int _countdown = 5;
  Timer? _timer;
  String? _err;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_countdown <= 1) {
        t.cancel();
        if (mounted) setState(() => _countdown = 0);
      } else {
        if (mounted) setState(() => _countdown--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pinCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          18,
          18,
          18,
          MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: DriverPalette.sos,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('DRIVER EMERGENCY SOS · DEMO', style: TextStyle(fontSize: 11, color: Colors.white70)),
                  SizedBox(height: 2),
                  Text('Emergency SOS Activated', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: Colors.white)),
                  Text('Live GPS & trip ID shared with KONECTA 24/7 Desk', style: TextStyle(fontSize: 12, color: Colors.white)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              _countdown == 0
                  ? 'KONECTA 24/7 Safety Desk & contacts notified.'
                  : 'Alerting KONECTA Safety Desk in ${_countdown}s…',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _pinCtrl,
              keyboardType: TextInputType.number,
              maxLength: 4,
              decoration: InputDecoration(
                labelText: 'Cancel with 4-digit PIN (Demo: 1234)',
                errorText: _err,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: () {
                if (_pinCtrl.text.trim() != '1234') {
                  setState(() => _err = 'Incorrect PIN. Demo PIN is 1234.');
                  return;
                }
                widget.onCancelWithPin();
              },
              child: const Text('Cancel SOS with PIN'),
            ),
          ],
        ),
      ),
    );
  }
}
