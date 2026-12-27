import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

void main() {
  runApp(const KonectaDriverApp());
}

class DriverColors {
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

class RideRequest {
  const RideRequest({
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

class CompletedTrip {
  const CompletedTrip({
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

const _sampleRequests = [
  RideRequest(
    id: 'REQ-104',
    passengerName: 'Ephraim Ogunlade',
    rating: '4.94',
    tripsCount: 48,
    pickup: 'Wuse II — Aminu Kano Crescent',
    destination: 'Transcorp Hilton, Maitama',
    distanceKm: 4.8,
    etaMins: 4,
    fareNgn: 3800,
    paymentMethod: 'Card',
  ),
  RideRequest(
    id: 'REQ-105',
    passengerName: 'Amina Bello',
    rating: '4.89',
    tripsCount: 31,
    pickup: 'Jabi Lake Mall',
    destination: 'Central Business District (CBD)',
    distanceKm: 7.2,
    etaMins: 6,
    fareNgn: 5200,
    paymentMethod: 'Transfer',
  ),
  RideRequest(
    id: 'REQ-106',
    passengerName: 'Chidi Nwosu',
    rating: '4.97',
    tripsCount: 84,
    pickup: 'Asokoro — Yakubu Gowon',
    destination: 'Abuja Airport (ABV)',
    distanceKm: 22.5,
    etaMins: 5,
    fareNgn: 16500,
    paymentMethod: 'Corporate',
  ),
];

String formatNgn(int amount) {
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

class KonectaDriverApp extends StatefulWidget {
  const KonectaDriverApp({super.key});

  @override
  State<KonectaDriverApp> createState() => _KonectaDriverAppState();
}

class _KonectaDriverAppState extends State<KonectaDriverApp> {
  bool _isDark = false;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KONECTA Driver',
      debugShowCheckedModeBanner: false,
      themeMode: _isDark ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: DriverColors.primary,
          primary: DriverColors.primary,
          surface: DriverColors.surface,
        ),
        scaffoldBackgroundColor: DriverColors.background,
        appBarTheme: const AppBarTheme(
          backgroundColor: DriverColors.surface,
          foregroundColor: DriverColors.textPrimary,
          elevation: 0,
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: DriverColors.primary,
            foregroundColor: Colors.white,
            shape: const StadiumBorder(),
            minimumSize: const Size.fromHeight(50),
            textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: DriverColors.textPrimary,
            side: const BorderSide(color: DriverColors.border, width: 1.2),
            shape: const StadiumBorder(),
            minimumSize: const Size(0, 46),
            textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          ),
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          brightness: Brightness.dark,
          seedColor: DriverColors.primary,
          primary: const Color(0xFF22B573),
          surface: const Color(0xFF111F1A),
        ),
        scaffoldBackgroundColor: const Color(0xFF09130F),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF111F1A),
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF189861),
            foregroundColor: Colors.white,
            shape: const StadiumBorder(),
            minimumSize: const Size.fromHeight(50),
            textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.white,
            side: const BorderSide(color: Color(0xFF243B32), width: 1.2),
            shape: const StadiumBorder(),
            minimumSize: const Size(0, 46),
            textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          ),
        ),
      ),
      home: _DriverRoot(
        isDark: _isDark,
        onToggleDark: (v) => setState(() => _isDark = v),
      ),
    );
  }
}

class _DriverRoot extends StatefulWidget {
  const _DriverRoot({required this.isDark, required this.onToggleDark});

  final bool isDark;
  final ValueChanged<bool> onToggleDark;

  @override
  State<_DriverRoot> createState() => _DriverRootState();
}

class _DriverRootState extends State<_DriverRoot> {
  bool _onboarded = false;
  String _driverName = 'Musa Ibrahim';
  String _driverPhone = '+234 803 555 4820';
  String _vehicleName = 'White Toyota Camry';
  String _plateNumber = 'ABJ-482-KW';
  Uint8List? _driverSelfie;
  Uint8List? _vehiclePhoto;

  @override
  Widget build(BuildContext context) {
    if (!_onboarded) {
      return _DriverOnboardingScreen(
        onFinish: (name, phone, vehicle, plate, selfie, vehiclePhoto) => setState(() {
          _driverName = name.trim();
          _driverPhone = phone.trim();
          _vehicleName = vehicle.trim();
          _plateNumber = plate.trim();
          _driverSelfie = selfie;
          _vehiclePhoto = vehiclePhoto;
          _onboarded = true;
        }),
      );
    }

    return DriverShell(
      initialName: _driverName,
      initialPhone: _driverPhone,
      initialVehicle: _vehicleName,
      initialPlate: _plateNumber,
      driverSelfie: _driverSelfie,
      vehiclePhoto: _vehiclePhoto,
      isDark: widget.isDark,
      onToggleDark: widget.onToggleDark,
      onReplayOnboarding: () => setState(() => _onboarded = false),
    );
  }
}

class _DriverOnboardingScreen extends StatefulWidget {
  const _DriverOnboardingScreen({required this.onFinish});

  final void Function(
    String name,
    String phone,
    String vehicle,
    String plate,
    Uint8List? selfie,
    Uint8List? vehiclePhoto,
  ) onFinish;

  @override
  State<_DriverOnboardingScreen> createState() => _DriverOnboardingScreenState();
}

class _DriverOnboardingScreenState extends State<_DriverOnboardingScreen> {
  final _pageController = PageController();
  final _picker = ImagePicker();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _vehicleCtrl = TextEditingController();
  final _plateCtrl = TextEditingController();

  Uint8List? _selfieBytes;
  bool _scanningFace = false;
  bool _faceVerified = false;
  Uint8List? _vehicleBytes;
  String? _licenseFileName;
  String? _ninFileName;
  String? _insuranceFileName;
  String? _error;
  int _page = 0;

  static const _slides = [
    (
      tag: 'DRIVE & EARN',
      title: 'Accept Abuja rides on your terms',
      body: 'Go online anytime, see passenger pickup, destination, and fare upfront before accepting.',
      icon: Icons.directions_car_filled_rounded,
      color: DriverColors.primary,
    ),
    (
      tag: 'DRIVER SAFETY',
      title: '24/7 SOS & masked calling',
      body: 'Call or text passengers without exposing your personal number, with instant Emergency SOS backup.',
      icon: Icons.shield_rounded,
      color: DriverColors.sos,
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _vehicleCtrl.dispose();
    _plateCtrl.dispose();
    super.dispose();
  }

  Future<void> _captureDriverSelfie() async {
    try {
      final photo = await _picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.front,
        imageQuality: 80,
      );
      if (photo == null) return;
      final bytes = await photo.readAsBytes();
      if (!mounted) return;
      setState(() {
        _selfieBytes = bytes;
        _scanningFace = true;
        _faceVerified = false;
        _error = null;
      });
      await Future<void>.delayed(const Duration(milliseconds: 1100));
      if (!mounted) return;
      setState(() {
        _scanningFace = false;
        _faceVerified = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Camera unavailable. Please allow camera permission.');
    }
  }

  Future<void> _captureVehiclePhoto() async {
    try {
      final photo = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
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

  void _next() {
    if (_page < _slides.length) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
      return;
    }

    if (_nameCtrl.text.trim().isEmpty ||
        _phoneCtrl.text.trim().isEmpty ||
        _vehicleCtrl.text.trim().isEmpty ||
        _plateCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Please fill in your name, phone, vehicle model, and plate number.');
      return;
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

    widget.onFinish(
      _nameCtrl.text,
      _phoneCtrl.text,
      _vehicleCtrl.text,
      _plateCtrl.text,
      _selfieBytes,
      _vehicleBytes,
    );
  }

  InputDecoration _fieldDecoration(String label, String hint) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: DriverColors.background,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: DriverColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: DriverColors.primary, width: 1.6),
      ),
    );
  }

  Widget _sectionCard({required String title, required String subtitle, required List<Widget> children}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: DriverColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: DriverColors.border),
        boxShadow: const [
          BoxShadow(color: Color(0x08000000), blurRadius: 12, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(subtitle, style: const TextStyle(fontSize: 12, color: DriverColors.textMuted)),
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
        color: uploaded ? DriverColors.primarySoft : DriverColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: uploaded ? DriverColors.primary : DriverColors.border),
      ),
      child: ListTile(
        onTap: onTap,
        leading: Icon(
          uploaded ? Icons.check_circle_rounded : Icons.upload_file_rounded,
          color: uploaded ? DriverColors.primary : DriverColors.textMuted,
        ),
        title: Text(title, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
        subtitle: Text(
          uploaded ? 'Attached: $fileName' : subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 11.5, color: DriverColors.textMuted),
        ),
        trailing: Text(
          uploaded ? 'Change' : 'Upload',
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: DriverColors.primary,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isRegistrationPage = _page == _slides.length;
    return Scaffold(
      backgroundColor: DriverColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.circle, size: 10, color: DriverColors.primary),
                      SizedBox(width: 6),
                      Text(
                        'KONECTA DRIVER',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.4,
                          color: DriverColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  if (!isRegistrationPage)
                    TextButton(
                      onPressed: () => _pageController.animateToPage(
                        _slides.length,
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOutCubic,
                      ),
                      child: const Text(
                        'Next',
                        style: TextStyle(fontWeight: FontWeight.w700, color: DriverColors.primary),
                      ),
                    ),
                ],
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _slides.length + 1,
                  onPageChanged: (i) => setState(() => _page = i),
                  itemBuilder: (_, index) {
                    if (index == _slides.length) {
                      return SingleChildScrollView(
                        padding: const EdgeInsets.only(top: 10, bottom: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'DRIVER VERIFICATION',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8,
                                color: DriverColors.primary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Complete your driver profile',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                                color: DriverColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Required before you can go online and accept rides in Abuja.',
                              style: TextStyle(fontSize: 13, color: DriverColors.textMuted),
                            ),
                            const SizedBox(height: 16),

                            _sectionCard(
                              title: '1. Personal & Vehicle Details',
                              subtitle: 'Enter your legal name and active Abuja vehicle',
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
                              title: '2. Face Scan & Driver Selfie',
                              subtitle: 'Used for identity check & automatically set as your profile photo',
                              children: [
                                Center(
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      Container(
                                        width: 112,
                                        height: 112,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: DriverColors.background,
                                          border: Border.all(
                                            color: _faceVerified
                                                ? DriverColors.primary
                                                : DriverColors.border,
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
                                                size: 46,
                                                color: DriverColors.textMuted,
                                              )
                                            : null,
                                      ),
                                      if (_scanningFace)
                                        const SizedBox(
                                          width: 116,
                                          height: 116,
                                          child: CircularProgressIndicator(strokeWidth: 3),
                                        ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  _scanningFace
                                      ? 'Scanning face for liveness…'
                                      : _faceVerified
                                          ? 'Face verified ✓ · Set as profile photo'
                                          : 'Center your face in good lighting',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: _faceVerified
                                        ? DriverColors.primary
                                        : DriverColors.textMuted,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                OutlinedButton.icon(
                                  onPressed: _scanningFace ? null : _captureDriverSelfie,
                                  icon: const Icon(Icons.camera_front_rounded),
                                  label: Text(_selfieBytes == null
                                      ? 'Scan Face & Take Selfie'
                                      : 'Retake Selfie'),
                                ),
                              ],
                            ),

                            _sectionCard(
                              title: '3. Vehicle Photo',
                              subtitle: 'Take a clear front/side photo showing your plate number',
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
                                  label: Text(_vehicleBytes == null
                                      ? 'Take Vehicle Photo'
                                      : 'Retake Vehicle Photo'),
                                ),
                              ],
                            ),

                            _sectionCard(
                              title: '4. Required Driver Documents',
                              subtitle: 'Upload clear photos of all 3 official documents',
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
                                  color: DriverColors.sosSoft,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: const Color(0xFFFECACA)),
                                ),
                                child: Text(
                                  _error!,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: DriverColors.sos,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    }

                    final s = _slides[index];
                    return TweenAnimationBuilder<double>(
                      key: ValueKey('driver-onboard-$index-$_page'),
                      tween: Tween(begin: 0.0, end: 1.0),
                      duration: const Duration(milliseconds: 400),
                      curve: Curves.easeOutCubic,
                      builder: (context, anim, child) => Opacity(
                        opacity: anim,
                        child: Transform.translate(
                          offset: Offset(0, (1 - anim) * 18),
                          child: child,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 136,
                            height: 136,
                            decoration: BoxDecoration(
                              color: s.color.withAlpha(24),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(s.icon, size: 64, color: s.color),
                          ),
                          const SizedBox(height: 26),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                            decoration: BoxDecoration(
                              color: DriverColors.surface,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              s.tag,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8,
                                color: s.color,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            s.title,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                              color: DriverColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            s.body,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 14.5,
                              height: 1.5,
                              color: DriverColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_slides.length + 1, (i) {
                  final active = i == _page;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: active ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: active ? DriverColors.primary : DriverColors.border,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _next,
                child: Text(isRegistrationPage ? 'Submit & Start Driving' : 'Continue'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class DriverShell extends StatefulWidget {
  const DriverShell({
    super.key,
    required this.initialName,
    required this.initialPhone,
    required this.initialVehicle,
    required this.initialPlate,
    this.driverSelfie,
    this.vehiclePhoto,
    required this.isDark,
    required this.onToggleDark,
    required this.onReplayOnboarding,
  });

  final String initialName;
  final String initialPhone;
  final String initialVehicle;
  final String initialPlate;
  final Uint8List? driverSelfie;
  final Uint8List? vehiclePhoto;
  final bool isDark;
  final ValueChanged<bool> onToggleDark;
  final VoidCallback onReplayOnboarding;

  @override
  State<DriverShell> createState() => _DriverShellState();
}

class _DriverShellState extends State<DriverShell> {
  int _tab = 0; // 0: Drive, 1: Earnings, 2: Profile
  bool _isOnline = true;
  int _requestIndex = 0;
  RideRequest? _incomingRequest = _sampleRequests[0];
  RideRequest? _activeTrip;
  int _tripStage = 0; // 0: Heading to pickup, 1: Arrived, 2: In progress
  int _todayEarnings = 14200;
  final List<CompletedTrip> _history = [
    const CompletedTrip(
      route: 'Maitama → Wuse II',
      passenger: 'Sadiq M.',
      fareNgn: 4200,
      timeLabel: 'Today · 09:15',
      paymentMethod: 'Card',
    ),
    const CompletedTrip(
      route: 'Garki → CBD',
      passenger: 'Grace O.',
      fareNgn: 3100,
      timeLabel: 'Today · 08:05',
      paymentMethod: 'Transfer',
    ),
    const CompletedTrip(
      route: 'Jabi → Gwarinpa',
      passenger: 'Tunde A.',
      fareNgn: 6900,
      timeLabel: 'Today · 07:10',
      paymentMethod: 'Cash',
    ),
  ];

  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _vehicleCtrl;
  late final TextEditingController _plateCtrl;

  bool get _isDark => Theme.of(context).brightness == Brightness.dark;
  Color get _cardBg => Theme.of(context).colorScheme.surface;
  Color get _borderCol => _isDark ? const Color(0xFF20372E) : DriverColors.border;
  Color get _subtleBg => _isDark ? const Color(0xFF182B24) : DriverColors.background;
  Color get _textCol => _isDark ? const Color(0xFFF1F7F4) : DriverColors.textPrimary;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.initialName);
    _phoneCtrl = TextEditingController(text: widget.initialPhone);
    _vehicleCtrl = TextEditingController(text: widget.initialVehicle);
    _plateCtrl = TextEditingController(text: widget.initialPlate);
  }

  @override
  void dispose() {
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
          backgroundColor: DriverColors.primaryDark,
          shape: const StadiumBorder(),
        ),
      );
  }

  void _nextSimulatedRequest() {
    setState(() {
      _requestIndex = (_requestIndex + 1) % _sampleRequests.length;
      _incomingRequest = _sampleRequests[_requestIndex];
    });
  }

  void _openPassengerChat(RideRequest trip) {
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
                        backgroundColor: DriverColors.primarySoft,
                        child: Icon(Icons.person_rounded, color: DriverColors.primary),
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
                              style: const TextStyle(fontSize: 12, color: DriverColors.textMuted),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.call_rounded, color: DriverColors.primary),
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
                    child: ListView.builder(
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
                              color: isMe ? DriverColors.primary : _subtleBg,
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
                        style: IconButton.styleFrom(backgroundColor: DriverColors.primary),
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
    );
  }

  void _openPassengerCall(RideRequest trip) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => _PassengerCallScreen(
          passengerName: trip.passengerName,
          pickupInfo: trip.pickup,
          onOpenMessage: () {
            Navigator.pop(context);
            _openPassengerChat(trip);
          },
          onCallEnded: () => _toast('Call ended'),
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
              backgroundColor: DriverColors.primarySoft,
              backgroundImage:
                  widget.driverSelfie != null ? MemoryImage(widget.driverSelfie!) : null,
              child: widget.driverSelfie == null
                  ? const Icon(Icons.person_rounded, size: 18, color: DriverColors.primary)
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
                    style: const TextStyle(fontSize: 11, color: DriverColors.textMuted),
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
                  if (_isOnline && _activeTrip == null && _incomingRequest == null) {
                    _incomingRequest = _sampleRequests[_requestIndex];
                  }
                });
                _toast(_isOnline ? 'You are Online in Abuja' : 'You are Offline');
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: _isOnline ? DriverColors.primary : _subtleBg,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: _isOnline ? DriverColors.primary : _borderCol,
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
        backgroundColor: DriverColors.sos,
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
        // 60fps Abuja Driver Navigation Map
        _DriverAbujaMap(
          isDark: _isDark,
          isOnline: _isOnline,
          pickupLabel: active?.pickup ?? incoming?.pickup ?? 'Wuse II, Abuja',
          destLabel: active?.destination ?? incoming?.destination ?? 'Ready for trips',
          hasRoute: active != null || (incoming != null && _isOnline),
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
                  style: TextStyle(fontSize: 13, color: DriverColors.textMuted),
                ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: () {
                    setState(() {
                      _isOnline = true;
                      _incomingRequest ??= _sampleRequests[_requestIndex];
                    });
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
            child: Column(
              children: [
                const Text(
                  'Searching for nearby riders…',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: _nextSimulatedRequest,
                  child: const Text('Simulate Incoming Request'),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildIncomingRequestCard(RideRequest req) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: DriverColors.primary, width: 1.6),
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
                  color: DriverColors.primarySoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'NEW RIDE · ${req.etaMins}m away',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: DriverColors.primary,
                  ),
                ),
              ),
              Text(
                formatNgn(req.fareNgn),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: DriverColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const CircleAvatar(
                radius: 22,
                backgroundColor: DriverColors.primarySoft,
                child: Icon(Icons.person_rounded, color: DriverColors.primary),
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
                      style: const TextStyle(fontSize: 12, color: DriverColors.textMuted),
                    ),
                  ],
                ),
              ),
              Text(
                '${req.distanceKm} km',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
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
                    setState(() => _incomingRequest = null);
                    _toast('Request declined');
                  },
                  child: const Text('Decline'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: () {
                    setState(() {
                      _activeTrip = req;
                      _incomingRequest = null;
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

  Widget _buildActiveTripCard(RideRequest trip) {
    final stageTitles = [
      'Heading to Pickup',
      'Arrived at Pickup',
      'Trip in Progress',
    ];
    final nextButtonLabels = [
      'Arrived at Pickup',
      'Start Trip',
      'Complete Trip (${formatNgn(trip.fareNgn)})',
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: DriverColors.primary, width: 1.6),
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
                  color: DriverColors.primary,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  stageTitles[_tripStage],
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
              Text(
                formatNgn(trip.fareNgn),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: DriverColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const CircleAvatar(
                radius: 24,
                backgroundColor: DriverColors.primarySoft,
                child: Icon(Icons.person_rounded, color: DriverColors.primary, size: 26),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          trip.passengerName,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(width: 5),
                        const Icon(Icons.verified_rounded, size: 16, color: DriverColors.primary),
                      ],
                    ),
                    Text(
                      '★ ${trip.rating} · ${trip.paymentMethod} · ${trip.distanceKm} km',
                      style: const TextStyle(fontSize: 12, color: DriverColors.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text('Pickup: ${trip.pickup}', style: const TextStyle(fontSize: 12.5)),
          Text('Dropoff: ${trip.destination}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _openPassengerChat(trip),
                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                  label: const Text('Message'),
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
                setState(() => _tripStage++);
              } else {
                setState(() {
                  _todayEarnings += trip.fareNgn;
                  _history.insert(
                    0,
                    CompletedTrip(
                      route: '${trip.pickup.split('—').first.trim()} → ${trip.destination.split(',').first.trim()}',
                      passenger: trip.passengerName,
                      fareNgn: trip.fareNgn,
                      timeLabel: 'Just now',
                      paymentMethod: trip.paymentMethod,
                    ),
                  );
                  _activeTrip = null;
                  _tripStage = 0;
                });
                _toast('Trip completed! Earned ${formatNgn(trip.fareNgn)}');
              }
            },
            child: Text(nextButtonLabels[_tripStage]),
          ),
          TextButton(
            onPressed: () {
              setState(() {
                _activeTrip = null;
                _tripStage = 0;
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
              colors: [DriverColors.primaryDark, DriverColors.primary],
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
                formatNgn(_todayEarnings),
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
        const Text(
          'Completed Trips',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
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
                      style: const TextStyle(fontSize: 12, color: DriverColors.textMuted),
                    ),
                  ],
                ),
                Text(
                  formatNgn(item.fareNgn),
                  style: const TextStyle(fontWeight: FontWeight.w900, color: DriverColors.primary),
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
        const Text(
          'Driver Profile',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
        ),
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
                backgroundColor: DriverColors.primarySoft,
                backgroundImage:
                    widget.driverSelfie != null ? MemoryImage(widget.driverSelfie!) : null,
                child: widget.driverSelfie == null
                    ? const Icon(Icons.person_rounded, size: 30, color: DriverColors.primary)
                    : null,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          _nameCtrl.text,
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(width: 6),
                        const Icon(Icons.verified_rounded, size: 17, color: DriverColors.primary),
                      ],
                    ),
                    Text(
                      '${_vehicleCtrl.text} · ${_plateCtrl.text}',
                      style: const TextStyle(fontSize: 12.5, color: DriverColors.textMuted),
                    ),
                    const Text(
                      'Face & Documents Verified',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: DriverColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (widget.vehiclePhoto != null) ...[
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Image.memory(
              widget.vehiclePhoto!,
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
              color: DriverColors.primary,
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
                onPressed: () {
                  setState(() {});
                  _toast('Driver profile saved');
                },
                child: const Text('Save Driver Details'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: widget.onReplayOnboarding,
                child: const Text('Replay Driver Onboarding'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DriverAbujaMap extends StatefulWidget {
  const _DriverAbujaMap({
    required this.isDark,
    required this.isOnline,
    required this.pickupLabel,
    required this.destLabel,
    required this.hasRoute,
  });

  final bool isDark;
  final bool isOnline;
  final String pickupLabel;
  final String destLabel;
  final bool hasRoute;

  @override
  State<_DriverAbujaMap> createState() => _DriverAbujaMapState();
}

class _DriverAbujaMapState extends State<_DriverAbujaMap>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 230,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: widget.isDark ? const Color(0xFF20372E) : DriverColors.border,
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: InteractiveViewer(
              minScale: 1.0,
              maxScale: 2.2,
              child: CustomPaint(
                painter: _DriverMapPainter(
                  repaint: _controller,
                  isDark: widget.isDark,
                  isOnline: widget.isOnline,
                  hasRoute: widget.hasRoute,
                ),
              ),
            ),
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
                widget.isOnline ? 'Abuja Live Radar · Active' : 'Radar Paused',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: widget.isDark ? Colors.white : DriverColors.textPrimary,
                ),
              ),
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
                    color: DriverColors.primaryDark,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    widget.destLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DriverMapPainter extends CustomPainter {
  _DriverMapPainter({
    required this.repaint,
    required this.isDark,
    required this.isOnline,
    required this.hasRoute,
  }) : super(repaint: repaint);

  final Animation<double> repaint;
  final bool isDark;
  final bool isOnline;
  final bool hasRoute;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final t = repaint.value * math.pi * 2;

    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = isDark ? const Color(0xFF111D18) : const Color(0xFFECEFE9),
    );

    final road = Paint()
      ..color = isDark ? const Color(0xFF21362E) : Colors.white
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(0, h * 0.32), Offset(w, h * 0.45), road);
    canvas.drawLine(Offset(w * 0.25, 0), Offset(w * 0.20, h), road);
    canvas.drawLine(Offset(w * 0.12, h * 0.88), Offset(w * 0.88, h * 0.12), road);

    final driverPos = Offset(w * 0.34, h * 0.56);
    final destPos = Offset(w * 0.72, h * 0.24);

    if (isOnline) {
      final pulse = 0.85 + 0.18 * math.sin(t * 2);
      canvas.drawCircle(driverPos, 46 * pulse, Paint()..color = const Color(0x1A0F6E4C));
    }

    if (hasRoute) {
      final route = Path()
        ..moveTo(driverPos.dx, driverPos.dy)
        ..quadraticBezierTo(w * 0.5, h * 0.28, destPos.dx, destPos.dy);
      canvas.drawPath(
        route,
        Paint()
          ..color = isDark ? const Color(0xFF22B573) : DriverColors.primary
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke,
      );
      canvas.drawCircle(destPos, 7, Paint()..color = DriverColors.primaryDark);
      canvas.drawCircle(destPos, 3.5, Paint()..color = Colors.white);
    }

    // Driver car icon on map
    canvas.save();
    canvas.translate(driverPos.dx, driverPos.dy);
    canvas.rotate(0.55);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: 18, height: 32),
        const Radius.circular(5),
      ),
      Paint()..color = DriverColors.primary,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(0, -5), width: 12, height: 7),
        const Radius.circular(2),
      ),
      Paint()..color = Colors.white,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _DriverMapPainter oldDelegate) =>
      oldDelegate.isDark != isDark ||
      oldDelegate.isOnline != isOnline ||
      oldDelegate.hasRoute != hasRoute;
}

class _PassengerCallScreen extends StatefulWidget {
  const _PassengerCallScreen({
    required this.passengerName,
    required this.pickupInfo,
    required this.onOpenMessage,
    required this.onCallEnded,
  });

  final String passengerName;
  final String pickupInfo;
  final VoidCallback onOpenMessage;
  final VoidCallback onCallEnded;

  @override
  State<_PassengerCallScreen> createState() => _PassengerCallScreenState();
}

class _PassengerCallScreenState extends State<_PassengerCallScreen> {
  Timer? _timer;
  int _seconds = 0;
  bool _muted = false;
  bool _speaker = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _seconds++);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _status() {
    if (_seconds < 2) return 'Ringing…';
    final s = _seconds - 1;
    return '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DriverColors.primaryDark,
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
                child: const Text(
                  'KONECTA Masked Driver Call',
                  style: TextStyle(fontSize: 12, color: Colors.white70, fontWeight: FontWeight.w700),
                ),
              ),
              Column(
                children: [
                  const CircleAvatar(
                    radius: 44,
                    backgroundColor: Colors.white12,
                    child: Icon(Icons.person_rounded, size: 46, color: Colors.white),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    widget.passengerName,
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Colors.white),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.pickupInfo,
                    style: const TextStyle(fontSize: 13.5, color: Colors.white70),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _status(),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF86EFAC),
                    ),
                  ),
                ],
              ),
              Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      IconButton.filled(
                        style: IconButton.styleFrom(
                          backgroundColor: _muted ? Colors.white : Colors.white12,
                          foregroundColor: _muted ? DriverColors.primaryDark : Colors.white,
                          minimumSize: const Size(56, 56),
                        ),
                        onPressed: () => setState(() => _muted = !_muted),
                        icon: Icon(_muted ? Icons.mic_off_rounded : Icons.mic_rounded),
                      ),
                      IconButton.filled(
                        style: IconButton.styleFrom(
                          backgroundColor: _speaker ? Colors.white : Colors.white12,
                          foregroundColor: _speaker ? DriverColors.primaryDark : Colors.white,
                          minimumSize: const Size(56, 56),
                        ),
                        onPressed: () => setState(() => _speaker = !_speaker),
                        icon: const Icon(Icons.volume_up_rounded),
                      ),
                      IconButton.filled(
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white12,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(56, 56),
                        ),
                        onPressed: widget.onOpenMessage,
                        icon: const Icon(Icons.chat_bubble_outline_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 26),
                  SizedBox(
                    width: 210,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: DriverColors.sos,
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
                color: DriverColors.sos,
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
