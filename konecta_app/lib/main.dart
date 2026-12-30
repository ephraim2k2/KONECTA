import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:url_launcher/url_launcher.dart';
import 'driver_experience.dart';
import 'in_app_notification.dart';
import 'konecta_backend.dart';
import 'konecta_location.dart';
import 'konecta_webrtc_call.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await KonectaBackend.instance.init();
  runApp(const KonectaApp());
}

/// Design tokens matching the clean white + vibrant Abuja emerald green system.
class KonectaColors {
  static const primary = Color(0xFF0F6E4C); // Vibrant Abuja emerald green
  static const primaryDark = Color(0xFF083D2A); // Deep forest green
  static const primarySoft = Color(0xFFE3F3EC); // Soft mint tint
  static const surface = Color(0xFFFFFFFF);
  static const background = Color(0xFFF3F6F4); // Cool neutral canvas
  static const pillNeutral = Color(0xFFEEF3F0); // Unselected chip / soft control fill
  static const border = Color(0xFFDCE5E0);
  static const textPrimary = Color(0xFF101D17);
  static const textMuted = Color(0xFF5D7268);
  static const sos = Color(0xFFD92626);
  static const sosDeep = Color(0xFF991B1B);
  static const sosSoft = Color(0xFFFEF2F2);
}

enum AccountMode { individual, family, corporate }

enum AppRole { passenger, driver }

class RideTier {
  const RideTier({
    required this.id,
    required this.label,
    required this.description,
    required this.eta,
    required this.seats,
    required this.baseFare,
    required this.perKm,
    required this.icon,
  });

  final String id;
  final String label;
  final String description;
  final String eta;
  final int seats;
  final int baseFare;
  final int perKm;
  final IconData icon;
}

class StayListing {
  const StayListing({
    required this.id,
    required this.category,
    required this.categoryLabel,
    required this.name,
    required this.district,
    required this.rating,
    required this.price,
    required this.unit,
    required this.description,
  });

  final String id;
  final String category;
  final String categoryLabel;
  final String name;
  final String district;
  final String rating;
  final int price;
  final String unit;
  final String description;
}

class ShieldPackage {
  const ShieldPackage({
    required this.id,
    required this.mode,
    required this.name,
    required this.audience,
    required this.monthlyPrice,
    required this.features,
  });

  final String id;
  final AccountMode mode;
  final String name;
  final String audience;
  final int monthlyPrice;
  final List<String> features;
}

class ActivityItem {
  const ActivityItem({
    required this.badge,
    required this.title,
    required this.meta,
  });

  final String badge;
  final String title;
  final String meta;
}

const _rideTiers = [
  RideTier(
    id: 'economy',
    label: 'Economy',
    description: 'Everyday affordable rides',
    eta: '2 mins',
    seats: 3,
    baseFare: 1400,
    perKm: 300,
    icon: Icons.directions_car_filled_rounded,
  ),
  RideTier(
    id: 'comfort',
    label: 'Premium',
    description: 'Ride in comfort & style',
    eta: '3 mins',
    seats: 4,
    baseFare: 2200,
    perKm: 450,
    icon: Icons.time_to_leave_rounded,
  ),
  RideTier(
    id: 'suv',
    label: 'Luxury SUV',
    description: 'Executive experience',
    eta: '5 mins',
    seats: 6,
    baseFare: 4200,
    perKm: 800,
    icon: Icons.airport_shuttle_rounded,
  ),
  RideTier(
    id: 'bike',
    label: 'Quick Drop',
    description: 'Fast solo Abuja trips',
    eta: '2 mins',
    seats: 1,
    baseFare: 900,
    perKm: 180,
    icon: Icons.two_wheeler_rounded,
  ),
];

const _stayListings = [
  StayListing(
    id: 'hilton-maitama',
    category: 'hotels',
    categoryLabel: 'Hotel',
    name: 'Transcorp Hilton Abuja',
    district: 'Maitama',
    rating: '4.8',
    price: 285000,
    unit: '/ night',
    description: '5-star landmark with diplomatic security, pool, and conference suites.',
  ),
  StayListing(
    id: 'fraser-cbd',
    category: 'hotels',
    categoryLabel: 'Hotel',
    name: 'Fraser Suites Abuja',
    district: 'CBD',
    rating: '4.9',
    price: 245000,
    unit: '/ night',
    description: 'Serviced luxury suites in Central Business District for corporate stays.',
  ),
  StayListing(
    id: 'wuse-loft',
    category: 'shortlets',
    categoryLabel: 'Short-let',
    name: 'Aminu Kano Executive 2-Bed Loft',
    district: 'Wuse II',
    rating: '4.8',
    price: 95000,
    unit: '/ night',
    description: '24/7 power, fiber Wi-Fi, smart access, and housekeeping.',
  ),
  StayListing(
    id: 'jabi-studio',
    category: 'shortlets',
    categoryLabel: 'Short-let',
    name: 'Jabi Lakefront Serviced Residence',
    district: 'Jabi',
    rating: '4.7',
    price: 78000,
    unit: '/ night',
    description: 'Furnished waterfront apartment 4 mins from Jabi Lake Mall.',
  ),
  StayListing(
    id: 'nkoyo-cbd',
    category: 'restaurants',
    categoryLabel: 'Restaurant',
    name: 'Nkoyo Contemporary Nigerian',
    district: 'CBD',
    rating: '4.8',
    price: 25000,
    unit: 'avg / guest',
    description: 'Refined Nigerian & West African dishes inside Ceddi Plaza.',
  ),
  StayListing(
    id: 'skyline-wuse',
    category: 'entertainment',
    categoryLabel: 'Lounge & Nightlife',
    name: 'Skyline Lounge & Terrace',
    district: 'Wuse II',
    rating: '4.6',
    price: 35000,
    unit: 'table deposit',
    description: 'Curated nightlife, live DJ sets, and Ride Abuja safe-return.',
  ),
];

const _packages = [
  ShieldPackage(
    id: 'individual',
    mode: AccountMode.individual,
    name: 'Individual Shield',
    audience: 'Personal commuters & residents',
    monthlyPrice: 4500,
    features: [
      '24/7 SOS monitoring desk & GPS escalation',
      '24h / 48h responder location link',
      'Silent SOS & 4-digit PIN cancellation',
      'Priority Ride Abuja support',
    ],
  ),
  ShieldPackage(
    id: 'family',
    mode: AccountMode.family,
    name: 'Family Shield',
    audience: 'Households (up to 5 members)',
    monthlyPrice: 12000,
    features: [
      'Covers up to 5 family members',
      'Automatic family contact live alerts',
      'Consent-based emergency audio safeguard',
      '5% savings on Stay Abuja short-lets',
    ],
  ),
  ShieldPackage(
    id: 'corporate',
    mode: AccountMode.corporate,
    name: 'Corporate & Organization',
    audience: 'Companies, NGOs & diplomatic teams',
    monthlyPrice: 45000,
    features: [
      'Staff SOS escalation & duty-of-care console',
      'Consolidated ride invoicing & cost centers',
      'ABV airport VIP transfer coordination',
      'Corporate hotel & short-let rates',
    ],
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

class KonectaApp extends StatefulWidget {
  const KonectaApp({super.key});

  @override
  State<KonectaApp> createState() => _KonectaAppState();
}

class _KonectaAppState extends State<KonectaApp> {
  bool _isDark = false;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KONECTA',
      debugShowCheckedModeBanner: false,
      themeMode: _isDark ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: KonectaColors.primary,
          primary: KonectaColors.primary,
          surface: KonectaColors.surface,
        ),
        scaffoldBackgroundColor: KonectaColors.background,
        appBarTheme: const AppBarTheme(
          backgroundColor: KonectaColors.surface,
          foregroundColor: KonectaColors.textPrimary,
          elevation: 0,
          scrolledUnderElevation: 0.5,
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: KonectaColors.primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            minimumSize: const Size.fromHeight(50),
            textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
              foregroundColor: KonectaColors.textPrimary,
              side: const BorderSide(color: KonectaColors.border, width: 1.2),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              minimumSize: const Size(0, 46),
              textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            ),
          ).style,
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          brightness: Brightness.dark,
          seedColor: KonectaColors.primary,
          primary: const Color(0xFF22B573),
          surface: const Color(0xFF111F1A),
        ),
        scaffoldBackgroundColor: const Color(0xFF09130F),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF111F1A),
          foregroundColor: Colors.white,
          elevation: 0,
          scrolledUnderElevation: 0.5,
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF189861),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            minimumSize: const Size.fromHeight(50),
            textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.white,
            side: const BorderSide(color: Color(0xFF263B47), width: 1.2),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            minimumSize: const Size(0, 46),
            textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          ),
        ),
      ),
      home: _KonectaRoot(
        isDark: _isDark,
        onToggleDark: (v) => setState(() => _isDark = v),
      ),
    );
  }
}

class _KonectaRoot extends StatefulWidget {
  const _KonectaRoot({required this.isDark, required this.onToggleDark});

  final bool isDark;
  final ValueChanged<bool> onToggleDark;

  @override
  State<_KonectaRoot> createState() => _KonectaRootState();
}

class _KonectaRootState extends State<_KonectaRoot> {
  bool _onboarded = false;
  bool _pendingEmailVerification = false;
  AppRole _role = AppRole.passenger;
  String _userName = 'Abuja Explorer';
  String _userPhone = '+234 803 000 0000';
  String _userEmail = '';
  AccountMode _initialMode = AccountMode.individual;
  DriverProfileData? _driverProfile;

  void _openDriverVerificationFlow() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (ctx) {
          final formKey = GlobalKey<DriverVerificationFormState>();
          return Scaffold(
            backgroundColor: KonectaColors.background,
            appBar: AppBar(
              title: const Text(
                'Become a KONECTA Driver',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
              ),
            ),
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
                child: Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        child: DriverVerificationForm(
                          key: formKey,
                          initialName: _userName == 'Abuja Explorer' ? '' : _userName,
                          initialPhone: _userPhone == '+234 803 000 0000' ? '' : _userPhone,
                          onVerified: (data) {
                            setState(() {
                              _driverProfile = data;
                              _role = AppRole.driver;
                            });
                            Navigator.pop(ctx);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => formKey.currentState?.submit(),
                      child: const Text('Submit & Switch to Driver Mode'),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_pendingEmailVerification) {
      return _EmailVerificationScreen(
        email: _userEmail,
        onVerified: () => setState(() {
          _pendingEmailVerification = false;
          _onboarded = true;
        }),
        onChangeEmail: () async {
          await KonectaBackend.instance.signOutAuth();
          if (!mounted) return;
          setState(() {
            _pendingEmailVerification = false;
            _onboarded = false;
          });
        },
      );
    }

    if (!_onboarded) {
      return _OnboardingScreen(
        onFinishPassenger: (name, phone, email, mode, {bool needsVerification = false}) => setState(() {
          if (name.trim().isNotEmpty) _userName = name.trim();
          if (phone.trim().isNotEmpty) _userPhone = phone.trim();
          if (email.trim().isNotEmpty) _userEmail = email.trim();
          _initialMode = mode;
          _role = AppRole.passenger;
          if (needsVerification) {
            _pendingEmailVerification = true;
          } else {
            _onboarded = true;
          }
        }),
        onFinishDriver: (driverData) => setState(() {
          _driverProfile = driverData;
          _userName = driverData.name;
          _userPhone = driverData.phone;
          final realEmail = KonectaBackend.instance.currentEmail ?? '';
          if (realEmail.isNotEmpty) _userEmail = realEmail;
          _role = AppRole.driver;
          if (KonectaBackend.instance.isCurrentEmailVerified) {
            _onboarded = true;
          } else {
            _pendingEmailVerification = true;
          }
        }),
      );
    }

    if (_role == AppRole.driver && _driverProfile != null) {
      return DriverShell(
        profile: _driverProfile!,
        isDark: widget.isDark,
        onToggleDark: widget.onToggleDark,
        onSwitchToPassenger: () => setState(() => _role = AppRole.passenger),
      );
    }

    return KonectaShell(
      initialName: _userName,
      initialPhone: _userPhone,
      initialEmail: _userEmail,
      initialMode: _initialMode,
      isDark: widget.isDark,
      onToggleDark: widget.onToggleDark,
      onSwitchToDriver: () {
        if (_driverProfile != null && _driverProfile!.verified) {
          setState(() => _role = AppRole.driver);
        } else {
          _openDriverVerificationFlow();
        }
      },
    );
  }
}

class _OnboardingSlide {
  const _OnboardingSlide({
    required this.tag,
    required this.title,
    required this.body,
    required this.icon,
    required this.accentColor,
  });

  final String tag;
  final String title;
  final String body;
  final IconData icon;
  final Color accentColor;
}

class _OnboardingScreen extends StatefulWidget {
  const _OnboardingScreen({
    required this.onFinishPassenger,
    required this.onFinishDriver,
  });

  final void Function(
    String fullName,
    String phone,
    String email,
    AccountMode mode, {
    bool needsVerification,
  }) onFinishPassenger;
  final ValueChanged<DriverProfileData> onFinishDriver;

  @override
  State<_OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<_OnboardingScreen> {
  final _controller = PageController();
  final _driverFormKey = GlobalKey<DriverVerificationFormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  AccountMode _selectedMode = AccountMode.individual;
  AppRole _selectedRole = AppRole.passenger;
  bool _signInMode = false;
  bool _obscurePassword = true;
  bool _submitting = false;
  String? _formError;
  int _page = 0;

  static const _slides = [
    _OnboardingSlide(
      tag: 'RIDE ABUJA',
      title: 'Move across Abuja with ease',
      body:
          'Request Economy, Comfort, Premium, or SUV rides, see real cars around you, and call or message your driver in-app.',
      icon: Icons.directions_car_rounded,
      accentColor: KonectaColors.primary,
    ),
    _OnboardingSlide(
      tag: 'EMERGENCY SOS',
      title: '24/7 safety at your fingertips',
      body:
          'Trigger instant GPS escalation, use Silent SOS when speaking is unsafe, and cancel false alarms with your 4-digit PIN.',
      icon: Icons.shield_rounded,
      accentColor: KonectaColors.sos,
    ),
    _OnboardingSlide(
      tag: 'STAY ABUJA',
      title: 'Hotels, short-lets & dining',
      body:
          'Discover vetted Abuja hotels, furnished short-lets, restaurants, and lounges—with seamless ABV airport pickup.',
      icon: Icons.hotel_rounded,
      accentColor: KonectaColors.primaryDark,
    ),
  ];

  // 3 intro slides + 1 Role Selection + 1 Sign Up / Driver Verification
  int get _totalPages => _slides.length + 2;

  @override
  void dispose() {
    _controller.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    if (_submitting) return;
    if (_page < _totalPages - 1) {
      _controller.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    } else if (_selectedRole == AppRole.driver) {
      _driverFormKey.currentState?.submit();
    } else {
      final name = _nameController.text.trim();
      final phone = _phoneController.text.trim();
      final email = _emailController.text.trim();
      final password = _passwordController.text;
      if (!_signInMode && (name.isEmpty || phone.isEmpty)) {
        setState(() => _formError = 'Please enter your name and phone number to sign up.');
        return;
      }
      if (!KonectaBackend.isValidEmail(email)) {
        setState(() => _formError = 'Please enter a valid email address (we will send a verification link).');
        return;
      }
      if (password.length < 6) {
        setState(() => _formError = 'Please enter a password of at least 6 characters.');
        return;
      }

      setState(() {
        _submitting = true;
        _formError = null;
      });
      final tierLabel = _selectedMode == AccountMode.family
          ? 'Family'
          : _selectedMode == AccountMode.corporate
              ? 'Corporate'
              : 'Personal';
      final res = await KonectaBackend.instance.registerOrSignInWithEmail(
        email: email,
        password: password,
        name: name.isEmpty ? 'KONECTA Rider' : name,
        phone: phone.isEmpty ? '+2348000000000' : phone,
        role: 'rider',
        accountTier: tierLabel,
        signInOnly: _signInMode,
      );
      if (!mounted) return;
      setState(() => _submitting = false);
      if (!res.ok) {
        setState(() => _formError = res.error ?? 'Could not sign up. Please try again.');
        return;
      }
      widget.onFinishPassenger(
        name.isEmpty ? 'KONECTA Rider' : name,
        phone.isEmpty ? '+234 800 000 0000' : phone,
        email,
        _selectedMode,
        needsVerification: !res.emailVerified,
      );
    }
  }

  Widget _roleCard({
    required AppRole role,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final selected = _selectedRole == role;
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => setState(() => _selectedRole = role),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: selected ? KonectaColors.primarySoft : KonectaColors.background,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? KonectaColors.primary : KonectaColors.border,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: selected ? KonectaColors.primary : KonectaColors.surface,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                icon,
                color: selected ? Colors.white : KonectaColors.primary,
                size: 28,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: KonectaColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 12.5, color: KonectaColors.textMuted),
                  ),
                ],
              ),
            ),
            if (selected)
              const Icon(Icons.check_circle_rounded, color: KonectaColors.primary),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _page == _totalPages - 1;
    final showSkip = _page < _slides.length;
    return Scaffold(
      backgroundColor: KonectaColors.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Image.asset(
                        'assets/icon/konecta_logo.png',
                        height: 22,
                        fit: BoxFit.contain,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'KONECTA',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.4,
                          color: KonectaColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  if (showSkip)
                    TextButton(
                      onPressed: () => _controller.animateToPage(
                        _slides.length,
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOutCubic,
                      ),
                      child: const Text(
                        'Skip',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: KonectaColors.textMuted,
                        ),
                      ),
                    ),
                ],
              ),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _totalPages,
                  onPageChanged: (index) => setState(() => _page = index),
                  itemBuilder: (_, index) {
                    if (index == _slides.length) {
                      return Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'CHOOSE YOUR MODE',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                              color: KonectaColors.primary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'How will you use KONECTA?',
                            style: TextStyle(
                              fontSize: 25,
                              fontWeight: FontWeight.w900,
                              color: KonectaColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'You can switch between Passenger and Driver modes anytime.',
                            style: TextStyle(fontSize: 13.5, color: KonectaColors.textMuted),
                          ),
                          const SizedBox(height: 24),
                          _roleCard(
                            role: AppRole.passenger,
                            icon: Icons.person_pin_circle_rounded,
                            title: 'Book Rides, SOS & Stay',
                            subtitle: 'Request rides in Abuja, activate Emergency SOS & book hotels',
                          ),
                          const SizedBox(height: 14),
                          _roleCard(
                            role: AppRole.driver,
                            icon: Icons.directions_car_filled_rounded,
                            title: 'Become a Driver Partner',
                            subtitle: 'Verify your vehicle & documents to accept rides and earn',
                          ),
                        ],
                      );
                    }

                    if (index == _slides.length + 1) {
                      if (_selectedRole == AppRole.driver) {
                        return SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: DriverVerificationForm(
                            key: _driverFormKey,
                            onVerified: widget.onFinishDriver,
                          ),
                        );
                      }
                      return SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'CREATE ACCOUNT',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8,
                                color: KonectaColors.primary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Sign up for KONECTA',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                                color: KonectaColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'One account for Abuja rides, 24/7 Emergency SOS, and hospitality.',
                              style: TextStyle(fontSize: 13.5, color: KonectaColors.textMuted),
                            ),
                            const SizedBox(height: 18),
                            TextField(
                              controller: _nameController,
                              textCapitalization: TextCapitalization.words,
                              decoration: InputDecoration(
                                labelText: 'Full name',
                                hintText: 'e.g., Ephraim Ogunlade',
                                filled: true,
                                fillColor: KonectaColors.background,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: _phoneController,
                              keyboardType: TextInputType.phone,
                              decoration: InputDecoration(
                                labelText: 'Phone number',
                                hintText: '+234 803 000 0000',
                                filled: true,
                                fillColor: KonectaColors.background,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              autocorrect: false,
                              decoration: InputDecoration(
                                labelText: 'Email address *',
                                hintText: 'you@gmail.com',
                                filled: true,
                                fillColor: KonectaColors.background,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              decoration: InputDecoration(
                                labelText: 'Password (min 6 characters) *',
                                hintText: 'Create a password',
                                filled: true,
                                fillColor: KonectaColors.background,
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                  ),
                                  onPressed: () => setState(
                                    () => _obscurePassword = !_obscurePassword,
                                  ),
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton(
                                style: TextButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                  minimumSize: Size.zero,
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                                onPressed: () => setState(() {
                                  _signInMode = !_signInMode;
                                  _formError = null;
                                }),
                                child: Text(
                                  _signInMode
                                      ? 'New to KONECTA? Create an account'
                                      : 'Already have an account? Sign in',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            const Text(
                              'Account type',
                              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 8),
                            SegmentedButton<AccountMode>(
                              segments: const [
                                ButtonSegment(value: AccountMode.individual, label: Text('Individual')),
                                ButtonSegment(value: AccountMode.family, label: Text('Family')),
                                ButtonSegment(value: AccountMode.corporate, label: Text('Corporate')),
                              ],
                              selected: {_selectedMode},
                              onSelectionChanged: (s) => setState(() => _selectedMode = s.first),
                            ),
                            if (_formError != null) ...[
                              const SizedBox(height: 10),
                              Text(
                                _formError!,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: KonectaColors.sos,
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    }

                    final slide = _slides[index];
                    return TweenAnimationBuilder<double>(
                      key: ValueKey('onboard-$index-$_page'),
                      tween: Tween(begin: 0.0, end: 1.0),
                      duration: const Duration(milliseconds: 420),
                      curve: Curves.easeOutCubic,
                      builder: (context, anim, child) => Opacity(
                        opacity: anim,
                        child: Transform.translate(
                          offset: Offset(0, (1 - anim) * 20),
                          child: Transform.scale(
                            scale: 0.94 + (0.06 * anim),
                            child: child,
                          ),
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 140,
                            height: 140,
                            decoration: BoxDecoration(
                              color: slide.accentColor.withAlpha(22),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              slide.icon,
                              size: 68,
                              color: slide.accentColor,
                            ),
                          ),
                          const SizedBox(height: 28),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                            decoration: BoxDecoration(
                              color: KonectaColors.pillNeutral,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              slide.tag,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8,
                                color: slide.accentColor,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            slide.title,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 25,
                              height: 1.2,
                              fontWeight: FontWeight.w900,
                              color: KonectaColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            slide.body,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 14.5,
                              height: 1.5,
                              color: KonectaColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_totalPages, (i) {
                  final active = i == _page;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: active ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: active ? KonectaColors.primary : KonectaColors.border,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 22),
              FilledButton(
                onPressed: _submitting ? null : _next,
                child: _submitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        isLast
                            ? (_selectedRole == AppRole.driver
                                ? 'Submit & Start Driving'
                                : (_signInMode
                                    ? 'Sign In & Continue'
                                    : 'Create Account & Verify Email'))
                            : 'Continue',
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmailVerificationScreen extends StatefulWidget {
  const _EmailVerificationScreen({
    required this.email,
    required this.onVerified,
    required this.onChangeEmail,
  });

  final String email;
  final VoidCallback onVerified;
  final VoidCallback onChangeEmail;

  @override
  State<_EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<_EmailVerificationScreen> {
  bool _checking = false;
  bool _resending = false;
  String? _status;
  bool _isError = false;

  Future<void> _checkVerified() async {
    setState(() {
      _checking = true;
      _status = null;
      _isError = false;
    });
    final ok = await KonectaBackend.instance.refreshEmailVerified();
    if (!mounted) return;
    setState(() => _checking = false);
    if (ok) {
      widget.onVerified();
    } else {
      setState(() {
        _isError = true;
        _status =
            'Email not verified yet. Open the link in your inbox (or spam folder), then tap again.';
      });
    }
  }

  Future<void> _resend() async {
    setState(() {
      _resending = true;
      _status = null;
      _isError = false;
    });
    final sent = await KonectaBackend.instance.resendVerificationEmail();
    if (!mounted) return;
    setState(() {
      _resending = false;
      _isError = !sent;
      _status = sent
          ? 'Verification link re-sent to ${widget.email}.'
          : 'Could not resend right now. Please wait a moment.';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KonectaColors.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Center(
                child: Container(
                  width: 96,
                  height: 96,
                  decoration: const BoxDecoration(
                    color: KonectaColors.primarySoft,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.mark_email_read_rounded,
                    size: 48,
                    color: KonectaColors.primary,
                  ),
                ),
              ),
              const SizedBox(height: 22),
              const Text(
                'Verify your email',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: KonectaColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'We sent a free verification link to\n${widget.email}\n\nOpen your inbox (or spam folder) and tap the link to activate your KONECTA account.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: KonectaColors.textMuted,
                ),
              ),
              if (_status != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _isError
                        ? KonectaColors.sosSoft
                        : KonectaColors.primarySoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _status!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: _isError
                          ? KonectaColors.sos
                          : KonectaColors.primaryDark,
                    ),
                  ),
                ),
              ],
              const Spacer(),
              FilledButton(
                onPressed: _checking ? null : _checkVerified,
                child: _checking
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      )
                    : const Text("I've Verified My Email"),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: _resending ? null : _resend,
                child: Text(
                  _resending ? 'Sending…' : 'Resend Verification Email',
                ),
              ),
              const SizedBox(height: 6),
              TextButton(
                onPressed: widget.onChangeEmail,
                child: const Text('Use a different email'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class KonectaShell extends StatefulWidget {
  const KonectaShell({
    super.key,
    this.initialName = 'Abuja Explorer',
    this.initialPhone = '+234 803 000 0000',
    this.initialEmail = '',
    this.initialMode = AccountMode.individual,
    this.isDark = false,
    this.onToggleDark,
    this.onSwitchToDriver,
  });

  final String initialName;
  final String initialPhone;
  final String initialEmail;
  final AccountMode initialMode;
  final bool isDark;
  final ValueChanged<bool>? onToggleDark;
  final VoidCallback? onSwitchToDriver;

  @override
  State<KonectaShell> createState() => _KonectaShellState();
}

class _KonectaShellState extends State<KonectaShell> {
  int _currentTab = 0;
  AccountMode _accountMode = AccountMode.individual;
  bool _silentSos = false;
  int _shareHours = 24;
  final String _sosPin = '1234';
  bool _yearlyBilling = false;
  String _stayCategory = 'all';

  final _pickupController = TextEditingController(text: 'Wuse II — Aminu Kano');
  final _destController = TextEditingController(text: 'Transcorp Hilton');
  late final TextEditingController _profileNameController;
  late final TextEditingController _profilePhoneController;
  late final TextEditingController _profileEmailController;
  String _rideFilter = 'recommended'; // recommended | faster | cheaper
  String _selectedTierId = 'economy';
  String _paymentMethod = 'Card';
  int _fareOffset = 0;
  bool _locatingDriver = false;
  bool _driverAccepted = false;
  String? _activeRideId;
  StreamSubscription<RideDoc?>? _rideSub;
  StreamSubscription<IncomingVoiceCall?>? _incomingCallSub;
  StreamSubscription<List<RideChatMessage>>? _rideMessageSub;
  final Set<String> _seenRideMessageIds = <String>{};
  int _unreadDriverMessages = 0;
  bool _isDriverChatOpen = false;
  String? _shownIncomingCallId;
  String _assignedDriverName = 'Musa Ibrahim';
  String _assignedDriverPhone = '+2348034821190';
  String _assignedDriverVehicle = 'White Toyota Camry · ABJ-482-KW';
  String _assignedDriverPlate = 'ABJ-482-KW';
  String? _assignedDriverId;
  String _assignedRideStatus = 'requested';
  Uint8List? _assignedDriverSelfie;
  Uint8List? _assignedDriverVehiclePhoto;
  LatLng? _userLatLng;
  AbujaPricingConfig _pricingConfig = const AbujaPricingConfig();
  StreamSubscription<AbujaPricingConfig>? _pricingSub;
  List<OnlineDriverLocation> _onlineDrivers = const [];
  StreamSubscription<List<OnlineDriverLocation>>? _onlineDriversSub;
  OnlineDriverLocation? _assignedDriverLiveLoc;
  StreamSubscription<OnlineDriverLocation?>? _assignedDriverLocSub;

  final List<ActivityItem> _activity = [];
  final List<Map<String, String>> _contacts = [
    {'name': 'Fatima Danladi', 'phone': '+234 803 412 8890', 'role': 'Spouse'},
    {'name': 'Tunde Adeyemi', 'phone': '+234 809 771 2201', 'role': 'Trusted Contact'},
  ];

  bool get _isDark => Theme.of(context).brightness == Brightness.dark;
  Color get _cardBg => Theme.of(context).colorScheme.surface;
  Color get _borderCol => _isDark ? const Color(0xFF20372E) : KonectaColors.border;
  Color get _subtleBg => _isDark ? const Color(0xFF182B24) : KonectaColors.background;
  Color get _textCol => _isDark ? const Color(0xFFF1F7F4) : KonectaColors.textPrimary;

  @override
  void initState() {
    super.initState();
    _accountMode = widget.initialMode;
    _profileNameController = TextEditingController(text: widget.initialName);
    _profilePhoneController = TextEditingController(text: widget.initialPhone);
    _profileEmailController = TextEditingController(text: widget.initialEmail);
    KonectaBackend.instance.ensureSignedIn(
      name: widget.initialName,
      phone: widget.initialPhone,
      role: 'rider',
      accountTier: _accountLabel,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _ensureLocationOn());
    _pricingSub = KonectaBackend.instance.streamPricingConfig().listen((cfg) {
      if (mounted) setState(() => _pricingConfig = cfg);
    });
    _onlineDriversSub = KonectaBackend.instance.streamOnlineDrivers().listen((drivers) {
      if (mounted) setState(() => _onlineDrivers = drivers);
    });
  }

  Future<void> _ensureLocationOn() async {
    final pos = await requireLocationAccess(context);
    if (mounted && pos != null) {
      setState(() => _userLatLng = pos);
    }
  }

  @override
  void dispose() {
    _rideSub?.cancel();
    _incomingCallSub?.cancel();
    _rideMessageSub?.cancel();
    dismissInAppChatNotification();
    _pricingSub?.cancel();
    _onlineDriversSub?.cancel();
    _assignedDriverLocSub?.cancel();
    _pickupController.dispose();
    _destController.dispose();
    _profileNameController.dispose();
    _profilePhoneController.dispose();
    _profileEmailController.dispose();
    super.dispose();
  }

  String get _accountLabel {
    switch (_accountMode) {
      case AccountMode.individual:
        return 'Individual';
      case AccountMode.family:
        return 'Family (5)';
      case AccountMode.corporate:
        return 'Corporate';
    }
  }

  LatLng _resolveDestinationPoint() {
    final lower = _destController.text.toLowerCase();
    for (final node in _abujaNodes) {
      if (lower.contains(node.name.toLowerCase().split(' ').first)) {
        return node.point;
      }
    }
    if (lower.contains('hilton')) return const LatLng(9.0846, 7.4945);
    if (lower.contains('central')) return const LatLng(9.0579, 7.4951);
    if (lower.contains('airport') || lower.contains('abv')) {
      return const LatLng(9.0068, 7.2632);
    }
    return const LatLng(9.0882, 7.4934);
  }

  double _estimateDistanceKm() {
    final pickup = _userLatLng ?? const LatLng(9.0765, 7.4892);
    final dest = _resolveDestinationPoint();
    final meters = Geolocator.distanceBetween(
      pickup.latitude,
      pickup.longitude,
      dest.latitude,
      dest.longitude,
    );
    final roadKm = (meters / 1000.0) * 1.3;
    return roadKm.clamp(1.5, 350.0);
  }

  int _recommendedFare() {
    return _pricingConfig.calculateFare(_selectedTierId, _estimateDistanceKm());
  }

  List<OnlineDriverLocation> get _visibleMapDrivers {
    final anchor = _userLatLng;
    final filtered = anchor == null
        ? List<OnlineDriverLocation>.from(_onlineDrivers)
        : _onlineDrivers
            .where(
              (d) =>
                  KonectaDispatch.haversineKm(
                    anchor.latitude,
                    anchor.longitude,
                    d.lat,
                    d.lng,
                  ) <=
                  25.0,
            )
            .take(25)
            .toList();
    final assigned = _assignedDriverLiveLoc;
    if (assigned != null) {
      filtered.removeWhere((d) => d.uid == assigned.uid);
      filtered.insert(0, assigned);
    }
    return filtered;
  }

  String _driverEtaLabel() {
    if (_assignedRideStatus == 'arriving') {
      return 'Driver has arrived at pickup';
    }
    LatLng? driverPos;
    if (_assignedDriverLiveLoc != null) {
      driverPos = LatLng(
        _assignedDriverLiveLoc!.lat,
        _assignedDriverLiveLoc!.lng,
      );
    } else {
      final driverId = _assignedDriverId;
      if (driverId != null) {
        for (final d in _onlineDrivers) {
          if (d.uid == driverId) {
            driverPos = LatLng(d.lat, d.lng);
            break;
          }
        }
      }
    }
    if (_assignedRideStatus == 'in_progress') {
      final current = driverPos ?? _userLatLng ?? const LatLng(9.0765, 7.4892);
      final dest = _resolveDestinationPoint();
      final meters = Geolocator.distanceBetween(
        current.latitude,
        current.longitude,
        dest.latitude,
        dest.longitude,
      );
      final roadKm = ((meters / 1000.0) * 1.25).clamp(0.1, 350.0);
      final etaMins = ((roadKm / 32.0) * 60).round().clamp(1, 360);
      return 'In progress · ETA ~$etaMins min${etaMins == 1 ? '' : 's'} · ${roadKm.toStringAsFixed(1)} km left';
    }
    if (driverPos != null) {
      final pickup = _userLatLng ?? const LatLng(9.0765, 7.4892);
      final meters = Geolocator.distanceBetween(
        pickup.latitude,
        pickup.longitude,
        driverPos.latitude,
        driverPos.longitude,
      );
      final roadKm = ((meters / 1000.0) * 1.25).clamp(0.1, 350.0);
      final etaMins = ((roadKm / 32.0) * 60).round().clamp(1, 360);
      return 'ETA: ~$etaMins min${etaMins == 1 ? '' : 's'} · ${roadKm.toStringAsFixed(1)} km away';
    }
    return 'Calculating driver ETA…';
  }

  int _currentOfferFare() {
    final base = _recommendedFare() + _fareOffset;
    return base < _pricingConfig.minFare ? _pricingConfig.minFare : base;
  }

  void _showToast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: KonectaColors.primaryDark,
          shape: const StadiumBorder(),
        ),
      );
  }

  Future<void> _createLiveRideRequest(int fareNgn) async {
    final pickupPt = _userLatLng ?? const LatLng(9.0765, 7.4892);
    final destPt = _resolveDestinationPoint();
    final distKm = _estimateDistanceKm();
    final estMins = _pricingConfig.fareBreakdown(_selectedTierId, distKm).minutes;
    final rideId = await KonectaBackend.instance.createRideRequest(
      riderName: _profileNameController.text.trim().isEmpty
          ? widget.initialName
          : _profileNameController.text.trim(),
      riderPhone: _profilePhoneController.text.trim().isEmpty
          ? widget.initialPhone
          : _profilePhoneController.text.trim(),
      pickup: _pickupController.text.trim(),
      destination: _destController.text.trim().isEmpty
          ? 'Transcorp Hilton'
          : _destController.text.trim(),
      tierId: _selectedTierId,
      fareNgn: fareNgn,
      recommendedFareNgn: _recommendedFare(),
      distanceKm: distKm,
      paymentMethod: _paymentMethod,
      pickupLat: pickupPt.latitude,
      pickupLng: pickupPt.longitude,
      destLat: destPt.latitude,
      destLng: destPt.longitude,
      etaMinutes: estMins,
    );
    if (!mounted) return;
    if (rideId == null) {
      setState(() => _locatingDriver = false);
      final err = KonectaBackend.instance.lastError;
      _showToast(err == null ? 'Could not send ride request. Check internet.' : 'Ride error: $err');
      return;
    }
    _activeRideId = rideId;
    await _rideSub?.cancel();
    await _incomingCallSub?.cancel();
    _incomingCallSub = KonectaVoiceCallSession.streamIncomingCall(rideId).handleError((Object _) {}).listen((call) {
      if (!mounted || call == null || call.callId == _shownIncomingCallId) return;
      _shownIncomingCallId = call.callId;
      _showIncomingDriverCallDialog(call);
    });
    _listenForDriverMessages(rideId);
    _rideSub = KonectaBackend.instance.streamRide(rideId).listen((ride) {
      if (!mounted || ride == null) return;
      if (ride.status == 'accepted' ||
          ride.status == 'arriving' ||
          ride.status == 'in_progress') {
        final justAccepted = !_driverAccepted;
        final prevDriverId = _assignedDriverId;
        setState(() {
          _driverAccepted = true;
          _assignedRideStatus = ride.status;
          _assignedDriverId = ride.driverId;
          if ((ride.driverName ?? '').isNotEmpty) {
            _assignedDriverName = ride.driverName!;
          }
          if ((ride.driverPhone ?? '').isNotEmpty) {
            _assignedDriverPhone = ride.driverPhone!;
          }
          final veh = ride.driverVehicle ?? '';
          final plate = ride.driverPlate ?? '';
          if (plate.isNotEmpty) {
            _assignedDriverPlate = plate;
          }
          if (veh.isNotEmpty || plate.isNotEmpty) {
            _assignedDriverVehicle = [veh, plate].where((s) => s.isNotEmpty).join(' · ');
          }
          _assignedDriverSelfie = (ride.driverSelfieB64 != null && ride.driverSelfieB64!.isNotEmpty)
              ? base64Decode(ride.driverSelfieB64!)
              : null;
          _assignedDriverVehiclePhoto = (ride.driverVehicleB64 != null && ride.driverVehicleB64!.isNotEmpty)
              ? base64Decode(ride.driverVehicleB64!)
              : null;
        });
        if (ride.driverId != null && ride.driverId != prevDriverId) {
          _assignedDriverLocSub?.cancel();
          _assignedDriverLocSub = KonectaBackend.instance
              .streamDriverLocation(ride.driverId!)
              .listen((loc) {
                if (mounted) setState(() => _assignedDriverLiveLoc = loc);
              });
        }
        if (justAccepted) {
          _showToast('$_assignedDriverName accepted your ride');
        }
      } else if (ride.status == 'completed') {
        _rideMessageSub?.cancel();
        _assignedDriverLocSub?.cancel();
        dismissInAppChatNotification();
        setState(() {
          _locatingDriver = false;
          _driverAccepted = false;
          _activeRideId = null;
          _assignedDriverId = null;
          _assignedDriverLiveLoc = null;
          _assignedRideStatus = 'requested';
          _unreadDriverMessages = 0;
        });
        _showToast('Trip completed! Thank you for riding with KONECTA.');
      } else if (ride.status == 'cancelled') {
        _rideMessageSub?.cancel();
        _assignedDriverLocSub?.cancel();
        dismissInAppChatNotification();
        setState(() {
          _locatingDriver = false;
          _driverAccepted = false;
          _activeRideId = null;
          _assignedDriverId = null;
          _assignedDriverLiveLoc = null;
          _assignedRideStatus = 'requested';
          _unreadDriverMessages = 0;
        });
      }
    });
  }

  void _openAccountSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: _cardBg,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Choose Account Profile',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              _accountOption(
                mode: AccountMode.individual,
                title: 'Individual',
                subtitle: 'Personal rides, Shield SOS & dining',
              ),
              _accountOption(
                mode: AccountMode.family,
                title: 'Family (up to 5 members)',
                subtitle: 'Shared family SOS alerts & short-lets',
              ),
              _accountOption(
                mode: AccountMode.corporate,
                title: 'Corporate Organization',
                subtitle: 'Consolidated billing & executive SOS',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _accountOption({
    required AccountMode mode,
    required String title,
    required String subtitle,
  }) {
    final selected = _accountMode == mode;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          setState(() => _accountMode = mode);
          Navigator.pop(context);
          _showToast('Switched to $title');
        },
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _cardBg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? KonectaColors.primary : _borderCol,
              width: selected ? 1.8 : 1,
            ),
            boxShadow: selected
                ? const [
                    BoxShadow(
                      color: Color(0x180A485E),
                      blurRadius: 12,
                      offset: Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                    const SizedBox(height: 2),
                    Text(subtitle, style: const TextStyle(fontSize: 12, color: KonectaColors.textMuted)),
                  ],
                ),
              ),
              if (selected)
                const Icon(Icons.check_circle_rounded, color: KonectaColors.primary),
            ],
          ),
        ),
      ),
    );
  }

  void _openAddContactDialog() {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final roleCtrl = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _cardBg,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            0,
            18,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Add Emergency Contact',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                  labelText: 'Full name',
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
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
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
                controller: roleCtrl,
                decoration: InputDecoration(
                  labelText: 'Relationship',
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
                  if (nameCtrl.text.trim().isEmpty || phoneCtrl.text.trim().isEmpty) return;
                  setState(() {
                    _contacts.add({
                      'name': nameCtrl.text.trim(),
                      'phone': phoneCtrl.text.trim(),
                      'role': roleCtrl.text.trim().isEmpty ? 'Contact' : roleCtrl.text.trim(),
                    });
                  });
                  Navigator.pop(ctx);
                  _showToast('Added ${nameCtrl.text.trim()}');
                },
                child: const Text('Save Contact'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openSosSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: _cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => _SosBottomSheet(
        silentMode: _silentSos,
        shareHours: _shareHours,
        pin: _sosPin,
        onCancelWithPin: () {
          Navigator.pop(context);
          _showToast('SOS alert cancelled with PIN');
        },
      ),
    );
  }

  void _openBookingSheet(StayListing listing) {
    var addAirportPickup = false;
    final guestsController = TextEditingController(text: '2');
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _cardBg,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              18,
              0,
              18,
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${listing.categoryLabel} · ${listing.district}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: KonectaColors.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  listing.name,
                  style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  '${formatNgn(listing.price)} ${listing.unit} — ${listing.description}',
                  style: const TextStyle(fontSize: 13, color: KonectaColors.textMuted),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: guestsController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Guests / Nights',
                    filled: true,
                    fillColor: _subtleBg,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: addAirportPickup,
                  title: const Text(
                    'Add ABV Airport Pickup (+₦14,000)',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  onChanged: (v) => setSheetState(() => addAirportPickup = v),
                ),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: () {
                    setState(() {
                      _activity.insert(
                        0,
                        ActivityItem(
                          badge: 'Stay · ${listing.categoryLabel}',
                          title: listing.name,
                          meta:
                              '${guestsController.text} guests/nights${addAirportPickup ? ' + ABV Pickup' : ''}',
                        ),
                      );
                    });
                    Navigator.pop(ctx);
                    _showToast('Booked ${listing.name}');
                  },
                  child: const Text('Confirm Booking'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _listenForDriverMessages(String rideId) {
    _rideMessageSub?.cancel();
    _seenRideMessageIds.clear();
    _unreadDriverMessages = 0;
    var firstSnapshot = true;
    _rideMessageSub = KonectaBackend.instance.streamRideMessages(rideId).listen((msgs) {
      if (!mounted) return;
      for (final m in msgs) {
        if (_seenRideMessageIds.add(m.id) && m.senderRole != 'rider') {
          final isFresh = !firstSnapshot ||
              DateTime.now().difference(m.createdAt).inSeconds <= 20;
          if (isFresh && !_isDriverChatOpen) {
            setState(() => _unreadDriverMessages++);
            showInAppChatNotification(
              context: context,
              senderName: _assignedDriverName,
              messageText: m.text,
              avatarBytes: _assignedDriverSelfie,
              onTapReply: _openDriverChatSheet,
            );
          }
        }
      }
      firstSnapshot = false;
    });
  }

  void _openDriverChatSheet() {
    if (_isDriverChatOpen) return;
    _isDriverChatOpen = true;
    dismissInAppChatNotification();
    if (_unreadDriverMessages > 0) {
      setState(() => _unreadDriverMessages = 0);
    }
    final msgController = TextEditingController();
    final messages = <Map<String, String>>[
      {'from': 'driver', 'text': 'Hello! I accepted your ride and I am on my way.'},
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
          void sendText(String text) {
            final trimmed = text.trim();
            if (trimmed.isEmpty) return;
            setSheetState(() {
              messages.add({'from': 'me', 'text': trimmed});
            });
            if (_activeRideId != null) {
              KonectaBackend.instance.sendRideMessage(
                rideId: _activeRideId!,
                senderRole: 'rider',
                text: trimmed,
              );
            }
            msgController.clear();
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
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: KonectaColors.primarySoft,
                        backgroundImage: _assignedDriverSelfie != null
                            ? MemoryImage(_assignedDriverSelfie!)
                            : null,
                        child: _assignedDriverSelfie == null
                            ? const Icon(Icons.person_rounded, color: KonectaColors.primary)
                            : null,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _assignedDriverName,
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                            ),
                            Text(
                              _assignedDriverVehicle,
                              style: const TextStyle(fontSize: 12, color: KonectaColors.textMuted),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _openDriverCallSheet();
                        },
                        icon: const Icon(Icons.call_rounded, color: KonectaColors.primary),
                        tooltip: 'Call driver',
                      ),
                    ],
                  ),
                  const Divider(height: 20),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 220),
                    child: _activeRideId != null
                        ? StreamBuilder<List<RideChatMessage>>(
                            stream: KonectaBackend.instance.streamRideMessages(_activeRideId!),
                            builder: (context, snapshot) {
                              final liveMsgs = snapshot.data ?? const <RideChatMessage>[];
                              if (liveMsgs.isEmpty) {
                                return const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 20),
                                  child: Text(
                                    'Connected to your driver. Say hello!',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(fontSize: 13, color: KonectaColors.textMuted),
                                  ),
                                );
                              }
                              return ListView.builder(
                                shrinkWrap: true,
                                itemCount: liveMsgs.length,
                                itemBuilder: (_, i) {
                                  final m = liveMsgs[i];
                                  final isMe = m.senderRole == 'rider';
                                  return Align(
                                    alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                                    child: Container(
                                      margin: const EdgeInsets.only(bottom: 8),
                                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                      decoration: BoxDecoration(
                                        color: isMe ? KonectaColors.primary : _subtleBg,
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      child: Text(
                                        m.text,
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          color: isMe ? Colors.white : _textCol,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              );
                            },
                          )
                        : ListView.builder(
                            shrinkWrap: true,
                            itemCount: messages.length,
                            itemBuilder: (_, i) {
                              final isMe = messages[i]['from'] == 'me';
                              return Align(
                                alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                                child: Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: isMe ? KonectaColors.primary : _subtleBg,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Text(
                                    messages[i]['text'] ?? '',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      color: isMe ? Colors.white : _textCol,
                                    ),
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
                        for (final quick in [
                          "I'm at the gate",
                          'Call me when outside',
                          'On my way out',
                        ])
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: _pillChip(quick, false, () => sendText(quick)),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: msgController,
                          textInputAction: TextInputAction.send,
                          onSubmitted: sendText,
                          decoration: InputDecoration(
                            hintText: 'Message Musa...',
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
                        style: IconButton.styleFrom(backgroundColor: KonectaColors.primary),
                        onPressed: () => sendText(msgController.text),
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
      _isDriverChatOpen = false;
    });
  }

  void _showIncomingDriverCallDialog(IncomingVoiceCall call) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text('Incoming Call from $_assignedDriverName'),
        content: Text('$_assignedDriverVehicle is calling you via KONECTA Voice.'),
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
                  builder: (_) => _DriverCallScreen(
                    driverName: _assignedDriverName,
                    vehicleInfo: _assignedDriverVehicle,
                    driverPhoto: _assignedDriverSelfie,
                    rideId: call.rideId,
                    incomingCallId: call.callId,
                    onOpenMessage: () {
                      Navigator.pop(context);
                      _openDriverChatSheet();
                    },
                    onCallEnded: () => _showToast('Call ended'),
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
  }

  void _openDriverCallSheet() {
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
                'Call $_assignedDriverName',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                _assignedDriverVehicle,
                style: const TextStyle(fontSize: 12.5, color: KonectaColors.textMuted),
              ),
              const SizedBox(height: 14),
              ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                tileColor: KonectaColors.primarySoft,
                leading: const CircleAvatar(
                  backgroundColor: KonectaColors.primary,
                  child: Icon(Icons.headset_mic_rounded, color: Colors.white),
                ),
                title: const Text('In-App Call', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('Voice screen inside KONECTA'),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      fullscreenDialog: true,
                      builder: (_) => _DriverCallScreen(
                        driverName: _assignedDriverName,
                        vehicleInfo: _assignedDriverVehicle,
                        driverPhoto: _assignedDriverSelfie,
                        rideId: _activeRideId,
                        onOpenMessage: () {
                          Navigator.pop(context);
                          _openDriverChatSheet();
                        },
                        onCallEnded: () => _showToast('Call ended'),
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
                  child: Icon(Icons.phone_forwarded_rounded, color: KonectaColors.primary),
                ),
                title: const Text('Call Phone Number', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(_assignedDriverPhone),
                onTap: () async {
                  Navigator.pop(ctx);
                  final cleaned = _assignedDriverPhone.replaceAll(RegExp(r'\s+'), '');
                  final uri = Uri(scheme: 'tel', path: cleaned);
                  if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
                    _showToast('Unable to open phone dialer on this device');
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = Theme.of(context).colorScheme.surface;
    final screens = [
      _buildHomeScreen(),
      _buildRideScreen(),
      _buildStayScreen(),
      _buildProfileScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            Image.asset(
              'assets/icon/konecta_logo.png',
              height: 24,
              fit: BoxFit.contain,
            ),
            const SizedBox(width: 8),
            Text(
              'KONECTA',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.4,
                color: isDark ? Colors.white : KonectaColors.textPrimary,
              ),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.circle, size: 7, color: KonectaColors.primary),
            const SizedBox(width: 6),
            Text(
              'Abuja',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white70 : KonectaColors.textMuted,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: _openAccountSheet,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1D303A) : KonectaColors.pillNeutral,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: isDark ? const Color(0xFF2B424F) : KonectaColors.border,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _accountLabel,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : KonectaColors.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(Icons.keyboard_arrow_down_rounded, size: 16),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: IndexedStack(index: _currentTab, children: screens),
      floatingActionButton: FloatingActionButton(
        onPressed: _openSosSheet,
        backgroundColor: KonectaColors.sos,
        foregroundColor: Colors.white,
        elevation: 6,
        shape: const CircleBorder(side: BorderSide(color: Colors.white, width: 3.5)),
        child: const Text(
          'SOS',
          style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 0.6),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomAppBar(
        shape: const CircularNotchedRectangle(),
        notchMargin: 7,
        color: cardBg,
        elevation: 8,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _navItem(icon: Icons.home_rounded, label: 'Home', index: 0),
            _navItem(icon: Icons.directions_car_rounded, label: 'Ride', index: 1),
            const SizedBox(width: 48),
            _navItem(icon: Icons.hotel_rounded, label: 'Stay', index: 2),
            _navItem(icon: Icons.person_rounded, label: 'Profile', index: 3),
          ],
        ),
      ),
    );
  }

  Widget _navItem({required IconData icon, required String label, required int index}) {
    final active = _currentTab == index;
    final color = active ? KonectaColors.primary : KonectaColors.textMuted;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => setState(() => _currentTab = index),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 1),
            Text(
              label,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color),
            ),
          ],
        ),
      ),
    );
  }

  // -------------------- HOME SCREEN --------------------
  Widget _buildHomeScreen() {
    final firstName = (_profileNameController.text.trim().isEmpty
            ? widget.initialName
            : _profileNameController.text.trim())
        .split(' ')
        .first;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 98),
      children: [
        // Emerald Hero Banner
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
              colors: [KonectaColors.primaryDark, KonectaColors.primary],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x220A485E),
                blurRadius: 20,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white12,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'Abuja FCT',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white12,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$_accountLabel Shield',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Welcome, $firstName',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFFD6F3E5),
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'Your city. Your safety.\nYour convenience.',
                style: TextStyle(
                  fontSize: 22,
                  height: 1.2,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Direct Destination Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _cardBg,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _borderCol),
            boxShadow: const [
              BoxShadow(color: Color(0x0A102837), blurRadius: 16, offset: Offset(0, 4)),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Where would you like to go?',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _destController,
                decoration: InputDecoration(
                  hintText: 'Enter destination in Abuja',
                  prefixIcon: const Icon(Icons.search_rounded, color: KonectaColors.primary),
                  filled: true,
                  fillColor: _subtleBg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                ),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _pillChip('Airport (ABV)', false, () {
                      setState(() => _destController.text = 'Nnamdi Azikiwe Airport (ABV)');
                    }),
                    const SizedBox(width: 6),
                    _pillChip('Hilton Maitama', false, () {
                      setState(() => _destController.text = 'Transcorp Hilton, Maitama');
                    }),
                    const SizedBox(width: 6),
                    _pillChip('Jabi Mall', false, () {
                      setState(() => _destController.text = 'Jabi Lake Mall');
                    }),
                    const SizedBox(width: 6),
                    _pillChip('CBD', false, () {
                      setState(() => _destController.text = 'Central Business District');
                    }),
                    const SizedBox(width: 6),
                    _pillChip('Kaduna', false, () {
                      setState(() => _destController.text = 'Kaduna City');
                    }),
                    const SizedBox(width: 6),
                    _pillChip('Keffi (Nasarawa)', false, () {
                      setState(() => _destController.text = 'Keffi, Nasarawa');
                    }),
                    const SizedBox(width: 6),
                    _pillChip('Lafia (Nasarawa)', false, () {
                      setState(() => _destController.text = 'Lafia, Nasarawa');
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => setState(() => _currentTab = 1),
                child: const Text('Find Ride'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Live Abuja Map right on the Home screen
        _AbujaMapView(
          pickupLabel: _pickupController.text,
          destinationLabel: _destController.text.isEmpty
              ? 'Abuja Destination'
              : _destController.text,
          locating: _locatingDriver,
          driverAccepted: _driverAccepted,
          etaLabel: _driverAccepted ? _driverEtaLabel() : null,
          userPoint: _userLatLng,
          onlineDrivers: _visibleMapDrivers,
          onSelectDestination: (district) {
            setState(() => _destController.text = district);
            _showToast('Destination set to $district');
          },
          onCenterTap: () {
            _ensureLocationOn();
            _showToast('Centered on your live GPS location');
          },
        ),
        const SizedBox(height: 14),

        // Clean, understated Safety & SOS Card
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _borderCol),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'EMERGENCY SOS',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: KonectaColors.sosDeep,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      '24/7 GPS escalation for subscribed members.',
                      style: TextStyle(fontSize: 12, color: KonectaColors.textMuted),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Switch(
                          value: _silentSos,
                          activeTrackColor: KonectaColors.sos,
                          onChanged: (v) => setState(() => _silentSos = v),
                        ),
                        const SizedBox(width: 4),
                        const Text(
                          'Silent SOS',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              InkWell(
                onTap: _openSosSheet,
                customBorder: const CircleBorder(),
                child: Container(
                  width: 76,
                  height: 76,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: KonectaColors.sos,
                    boxShadow: [
                      BoxShadow(color: Color(0x40D92626), blurRadius: 16, offset: Offset(0, 6)),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: const Text(
                    'SOS',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Explore hospitality',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            TextButton(
              onPressed: () => setState(() => _currentTab = 2),
              child: const Text('See all', style: TextStyle(color: KonectaColors.primary)),
            ),
          ],
        ),
        GridView.count(
          crossAxisCount: 2,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 1.5,
          children: [
            _hospTile(Icons.hotel_rounded, 'Hotels', 'Maitama · CBD', 'hotels'),
            _hospTile(Icons.apartment_rounded, 'Shortlets', '1–4 Bed Homes', 'shortlets'),
            _hospTile(Icons.restaurant_rounded, 'Restaurants', 'Reserve tables', 'restaurants'),
            _hospTile(Icons.nightlife_rounded, 'Entertainment', 'Lounges & Events', 'entertainment'),
          ],
        ),
        const SizedBox(height: 16),
        const Text(
          'Your activity',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        if (_activity.isEmpty)
          const Text(
            'No trips or reservations yet.',
            style: TextStyle(fontSize: 13, color: KonectaColors.textMuted),
          )
        else
          ..._activity.take(3).map(
                (item) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _cardBg,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: _borderCol),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text(
                        '${item.badge} · ${item.meta}',
                        style: const TextStyle(fontSize: 12, color: KonectaColors.textMuted),
                      ),
                    ],
                  ),
                ),
              ),
      ],
    );
  }

  Widget _pillChip(String label, bool active, VoidCallback onTap, {IconData? icon}) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: active ? KonectaColors.primary : _subtleBg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: active ? KonectaColors.primary : _borderCol,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 14,
                color: active ? Colors.white : _textCol,
              ),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: active ? Colors.white : _textCol,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _hospTile(IconData icon, String title, String subtitle, String category) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () {
        setState(() {
          _stayCategory = category;
          _currentTab = 2;
        });
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _cardBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _borderCol),
          boxShadow: const [
            BoxShadow(color: Color(0x06102837), blurRadius: 10, offset: Offset(0, 3)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: KonectaColors.primary),
            const SizedBox(height: 6),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
            Text(subtitle, style: const TextStyle(fontSize: 11, color: KonectaColors.textMuted)),
          ],
        ),
      ),
    );
  }

  // -------------------- RIDE ABUJA SCREEN (Reference Style) --------------------
  Widget _buildRideScreen() {
    final offerFare = _currentOfferFare();
    final recFare = _recommendedFare();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 98),
      children: [
        // Live Ride Request / Assigned Driver Card (real Firestore state)
        if (_locatingDriver && !_driverAccepted) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _cardBg,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: KonectaColors.primary, width: 1.4),
              boxShadow: const [
                BoxShadow(color: Color(0x14102837), blurRadius: 20, offset: Offset(0, 8)),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.6,
                        color: KonectaColors.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Finding an available driver…',
                            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                          ),
                          Text(
                            '${_destController.text.isEmpty ? "Abuja Destination" : _destController.text} · ${formatNgn(offerFare)}',
                            style: const TextStyle(fontSize: 12.5, color: KonectaColors.textMuted),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () {
                    if (_activeRideId != null) {
                      KonectaBackend.instance.updateRideStatus(_activeRideId!, 'cancelled');
                    }
                    _rideSub?.cancel();
                    _incomingCallSub?.cancel();
                    _rideMessageSub?.cancel();
                    dismissInAppChatNotification();
                    setState(() {
                      _locatingDriver = false;
                      _driverAccepted = false;
                      _activeRideId = null;
                      _unreadDriverMessages = 0;
                    });
                    _showToast('Ride request cancelled');
                  },
                  child: const Text('Cancel Request'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ] else if (_locatingDriver && _driverAccepted) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _cardBg,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: _borderCol),
              boxShadow: const [
                BoxShadow(color: Color(0x14102837), blurRadius: 20, offset: Offset(0, 8)),
              ],
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: KonectaColors.primarySoft,
                      backgroundImage: _assignedDriverSelfie != null
                          ? MemoryImage(_assignedDriverSelfie!)
                          : null,
                      child: _assignedDriverSelfie == null
                          ? const Icon(Icons.person_rounded, color: KonectaColors.primary, size: 28)
                          : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  _assignedDriverName,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(
                                Icons.verified_rounded,
                                size: 16,
                                color: KonectaColors.primary,
                              ),
                            ],
                          ),
                          Text(
                            _assignedDriverVehicle,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12, color: KonectaColors.textMuted),
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: KonectaColors.primarySoft,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'Plate: $_assignedDriverPlate',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: KonectaColors.primaryDark,
                                  ),
                                ),
                              ),
                              Text(
                                _driverEtaLabel(),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: KonectaColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: KonectaColors.primary,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        formatNgn(offerFare),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                if (_assignedDriverVehiclePhoto != null) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.memory(
                      _assignedDriverVehiclePhoto!,
                      height: 120,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _openDriverChatSheet,
                        icon: Badge.count(
                          count: _unreadDriverMessages,
                          isLabelVisible: _unreadDriverMessages > 0,
                          child: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                        ),
                        label: Text(
                          _unreadDriverMessages > 0
                              ? 'Message ($_unreadDriverMessages)'
                              : 'Message',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _openDriverCallSheet,
                        icon: const Icon(Icons.call_rounded, size: 18),
                        label: const Text('Call Driver'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Verified KONECTA Partner · Trip Active',
                      style: TextStyle(fontSize: 11.5, color: KonectaColors.textMuted),
                    ),
                    TextButton(
                      onPressed: () {
                        if (_activeRideId != null) {
                          KonectaBackend.instance.updateRideStatus(_activeRideId!, 'cancelled');
                        }
                        _rideSub?.cancel();
                        _incomingCallSub?.cancel();
                        _rideMessageSub?.cancel();
                        _assignedDriverLocSub?.cancel();
                        dismissInAppChatNotification();
                        setState(() {
                          _locatingDriver = false;
                          _driverAccepted = false;
                          _activeRideId = null;
                          _assignedDriverId = null;
                          _assignedDriverLiveLoc = null;
                          _unreadDriverMessages = 0;
                        });
                      },
                      child: const Text('Cancel Ride'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],

        // Live Abuja Map View with real online drivers & interactive route
        _AbujaMapView(
          pickupLabel: _pickupController.text,
          destinationLabel: _destController.text.isEmpty
              ? 'Abuja Destination'
              : _destController.text,
          locating: _locatingDriver,
          driverAccepted: _driverAccepted,
          etaLabel: _driverAccepted ? _driverEtaLabel() : null,
          userPoint: _userLatLng,
          onlineDrivers: _visibleMapDrivers,
          onSelectDestination: (district) {
            setState(() => _destController.text = district);
            _showToast('Destination set to $district');
          },
          onCenterTap: () {
            _ensureLocationOn();
            _showToast('Centered on your live GPS location');
          },
        ),
        const SizedBox(height: 16),

        // Main Choose a Ride Sheet Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _cardBg,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: _borderCol),
            boxShadow: const [
              BoxShadow(color: Color(0x0A102837), blurRadius: 18, offset: Offset(0, 6)),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Choose a ride:',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),

              // Filter Chips: Recommended / Faster / Cheaper
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _pillChip(
                      'Recommended',
                      _rideFilter == 'recommended',
                      () => setState(() => _rideFilter = 'recommended'),
                      icon: Icons.star_rounded,
                    ),
                    const SizedBox(width: 8),
                    _pillChip(
                      'Faster',
                      _rideFilter == 'faster',
                      () => setState(() => _rideFilter = 'faster'),
                      icon: Icons.bolt_rounded,
                    ),
                    const SizedBox(width: 8),
                    _pillChip(
                      'Cheaper',
                      _rideFilter == 'cheaper',
                      () => setState(() => _rideFilter = 'cheaper'),
                      icon: Icons.payments_outlined,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Clean Ride Option List (Selected has crisp petrol-teal border!)
              ..._rideTiers.map((tier) {
                final selected = _selectedTierId == tier.id;
                final fare = _pricingConfig.calculateFare(tier.id, _estimateDistanceKm());
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () {
                      setState(() {
                        _selectedTierId = tier.id;
                        _fareOffset = 0;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                      decoration: BoxDecoration(
                        color: _cardBg,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: selected ? KonectaColors.primary : Colors.transparent,
                          width: selected ? 1.6 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 68,
                            height: 44,
                            decoration: BoxDecoration(
                              color: selected
                                  ? KonectaColors.primarySoft
                                  : _subtleBg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.all(6),
                            child: _VehicleIllustration(tierId: tier.id),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  tier.label,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  tier.description,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: KonectaColors.textMuted,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${tier.eta}  •  ${tier.seats} Seats',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: KonectaColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            formatNgn(fare),
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: _textCol,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),

              Divider(height: 18, color: _borderCol),

              // Payment Method | Add Promo Row
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () {
                        setState(() {
                          _paymentMethod = _paymentMethod == 'Card'
                              ? 'Transfer'
                              : _paymentMethod == 'Transfer'
                                  ? 'Cash'
                                  : 'Card';
                        });
                      },
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.account_balance_wallet_outlined, size: 18),
                          const SizedBox(width: 6),
                          Text(
                            _paymentMethod,
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Container(width: 1, height: 20, color: _borderCol),
                  Expanded(
                    child: InkWell(
                      onTap: () => _showToast('Promo code applied (Demo)'),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.local_offer_outlined, size: 18),
                          SizedBox(width: 6),
                          Text(
                            'Add Promo',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Signature Fare Stepper (- ₦3,500 +)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _stepperCircle(
                    icon: Icons.remove_rounded,
                    onTap: () => setState(() => _fareOffset -= 200),
                  ),
                  Column(
                    children: [
                      Text(
                        formatNgn(offerFare),
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                          color: _textCol,
                        ),
                      ),
                      Text(
                        'Recommended fare: ${formatNgn(recFare)}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: KonectaColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Builder(
                        builder: (_) {
                          final distKm = _estimateDistanceKm();
                          final bd = _pricingConfig.fareBreakdown(
                            _selectedTierId,
                            distKm,
                          );
                          return Text(
                            '${distKm.toStringAsFixed(1)} km · ~${bd.minutes} min · Base ${formatNgn(bd.baseFare)} + ${formatNgn(bd.serviceFee)} fee',
                            style: const TextStyle(
                              fontSize: 10.8,
                              color: KonectaColors.textMuted,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  _stepperCircle(
                    icon: Icons.add_rounded,
                    onTap: () => setState(() => _fareOffset += 200),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              FilledButton(
                onPressed: () {
                  setState(() {
                    _locatingDriver = true;
                    _driverAccepted = false;
                    _activity.insert(
                      0,
                      ActivityItem(
                        badge: 'Ride Abuja',
                        title: _destController.text,
                        meta: '${formatNgn(offerFare)} · $_paymentMethod',
                      ),
                    );
                  });
                  _showToast('Offer sent to nearby Abuja drivers');
                  _createLiveRideRequest(offerFare);
                },
                child: const Text('Find Driver'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _stepperCircle({required IconData icon, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: _cardBg,
          border: Border.all(color: _borderCol, width: 1.2),
        ),
        child: Icon(icon, color: _textCol),
      ),
    );
  }

  // -------------------- STAY ABUJA SCREEN --------------------
  Widget _buildStayScreen() {
    final filtered = _stayCategory == 'all'
        ? _stayListings
        : _stayListings.where((item) => item.category == _stayCategory).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 98),
      children: [
        const Text(
          'Stay Abuja',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final cat in [
                ['all', 'All'],
                ['hotels', 'Hotels'],
                ['shortlets', 'Shortlets'],
                ['restaurants', 'Restaurants'],
                ['entertainment', 'Lounges'],
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _pillChip(
                    cat[1],
                    _stayCategory == cat[0],
                    () => setState(() => _stayCategory = cat[0]),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ...filtered.map(
          (item) => Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _cardBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _borderCol),
              boxShadow: const [
                BoxShadow(color: Color(0x06102837), blurRadius: 12, offset: Offset(0, 4)),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${item.categoryLabel} · ${item.district}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: KonectaColors.primary,
                      ),
                    ),
                    Text('★ ${item.rating}', style: const TextStyle(fontWeight: FontWeight.w700)),
                  ],
                ),
                const SizedBox(height: 4),
                Text(item.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(
                  item.description,
                  style: const TextStyle(fontSize: 13, color: KonectaColors.textMuted),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${formatNgn(item.price)} ${item.unit}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        color: KonectaColors.primary,
                      ),
                    ),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(100, 40),
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                      ),
                      onPressed: () => _openBookingSheet(item),
                      child: Text(item.category == 'restaurants' ? 'Reserve' : 'Book'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // -------------------- PROFILE, DARK MODE & PLANS SCREEN --------------------
  Widget _buildProfileScreen() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = Theme.of(context).colorScheme.surface;
    final borderColor = isDark ? const Color(0xFF233844) : KonectaColors.border;
    final fieldFill = isDark ? const Color(0xFF1A2B35) : KonectaColors.background;
    final displayName = _profileNameController.text.trim().isEmpty
        ? 'Abuja Explorer'
        : _profileNameController.text.trim();
    final initials = displayName
        .split(' ')
        .where((s) => s.isNotEmpty)
        .take(2)
        .map((s) => s[0].toUpperCase())
        .join();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 98),
      children: [
        const Text(
          'Profile & Settings',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 12),

        // User Profile Summary Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: KonectaColors.primary,
                child: Text(
                  initials.isEmpty ? 'K' : initials,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      _profilePhoneController.text.trim().isEmpty
                          ? '+234 803 000 0000'
                          : _profilePhoneController.text.trim(),
                      style: const TextStyle(fontSize: 12.5, color: KonectaColors.textMuted),
                    ),
                    if (_profileEmailController.text.trim().isNotEmpty)
                      Text(
                        _profileEmailController.text.trim(),
                        style: const TextStyle(fontSize: 12, color: KonectaColors.textMuted),
                      ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: KonectaColors.primarySoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  _accountLabel,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: KonectaColors.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Dark Mode Toggle Card
        Container(
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: borderColor),
          ),
          child: SwitchListTile(
            secondary: Icon(
              widget.isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
              color: KonectaColors.primary,
            ),
            title: const Text('Dark Mode', style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(
              widget.isDark ? 'Dark theme enabled' : 'Light theme enabled',
              style: const TextStyle(fontSize: 12, color: KonectaColors.textMuted),
            ),
            value: widget.isDark,
            onChanged: (v) => widget.onToggleDark?.call(v),
          ),
        ),
        const SizedBox(height: 12),

        // Edit Profile Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Edit Profile',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _profileNameController,
                decoration: InputDecoration(
                  labelText: 'Full name',
                  filled: true,
                  fillColor: fieldFill,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _profilePhoneController,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: 'Phone number',
                  filled: true,
                  fillColor: fieldFill,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _profileEmailController,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: 'Email',
                  filled: true,
                  fillColor: fieldFill,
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
                  _showToast('Profile updated');
                },
                child: const Text('Save Profile'),
              ),
              if (widget.onSwitchToDriver != null) ...[
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: widget.onSwitchToDriver,
                  icon: const Icon(Icons.directions_car_filled_rounded),
                  label: const Text('Switch to Driver Mode'),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),

        const Text(
          'Shield Plans & Safety',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: false, label: Text('Monthly')),
            ButtonSegment(value: true, label: Text('Yearly (-20%)')),
          ],
          selected: {_yearlyBilling},
          onSelectionChanged: (set) => setState(() => _yearlyBilling = set.first),
        ),
        const SizedBox(height: 12),
        ..._packages.map((pkg) {
          final selected = _accountMode == pkg.mode;
          final price = _yearlyBilling
              ? (pkg.monthlyPrice * 12 * 0.8).round()
              : pkg.monthlyPrice;
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: selected ? KonectaColors.primary : borderColor,
                width: selected ? 1.8 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(pkg.name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                Text(pkg.audience, style: const TextStyle(color: KonectaColors.textMuted)),
                const SizedBox(height: 6),
                Text(
                  '${formatNgn(price)} / ${_yearlyBilling ? 'yr' : 'mo'}',
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    color: KonectaColors.primary,
                  ),
                ),
                const SizedBox(height: 6),
                ...pkg.features.map(
                  (f) => Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Text('• $f', style: const TextStyle(fontSize: 13)),
                  ),
                ),
                const SizedBox(height: 10),
                if (selected)
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(46)),
                    onPressed: null,
                    child: const Text('Active Package'),
                  )
                else
                  FilledButton(
                    onPressed: () {
                      setState(() => _accountMode = pkg.mode);
                      _showToast('Activated ${pkg.name}');
                    },
                    child: Text('Activate ${pkg.name}'),
                  ),
              ],
            ),
          );
        }),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'SOS Location Sharing Window',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 24, label: Text('24 hours')),
                  ButtonSegment(value: 48, label: Text('48 hours')),
                ],
                selected: {_shareHours},
                onSelectionChanged: (s) => setState(() => _shareHours = s.first),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Emergency Contacts',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  TextButton(
                    onPressed: _openAddContactDialog,
                    child: const Text('+ Add'),
                  ),
                ],
              ),
              ..._contacts.asMap().entries.map((entry) {
                final idx = entry.key;
                final c = entry.value;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(c['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(
                    '${c['role']} · ${c['phone']}',
                    style: const TextStyle(fontSize: 12, color: KonectaColors.textMuted),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline_rounded, size: 20),
                    onPressed: () {
                      setState(() => _contacts.removeAt(idx));
                      _showToast('Removed emergency contact');
                    },
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }
}

class _SosBottomSheet extends StatefulWidget {
  const _SosBottomSheet({
    required this.silentMode,
    required this.shareHours,
    required this.pin,
    required this.onCancelWithPin,
  });

  final bool silentMode;
  final int shareHours;
  final String pin;
  final VoidCallback onCancelWithPin;

  @override
  State<_SosBottomSheet> createState() => _SosBottomSheetState();
}

class _SosBottomSheetState extends State<_SosBottomSheet> {
  final _pinController = TextEditingController();
  Timer? _timer;
  int _countdown = 5;
  bool _partnerAcknowledged = false;
  String? _pinError;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_countdown <= 1) {
        timer.cancel();
        if (mounted) setState(() => _countdown = 0);
      } else {
        if (mounted) setState(() => _countdown--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dispatched = _countdown == 0;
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
                color: KonectaColors.sos,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.silentMode
                        ? 'SILENT SOS MODE · DEMO'
                        : 'EMERGENCY PROTOCOL · DEMO',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Emergency SOS Activated',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    'GPS Locked: Wuse II · ${widget.shareHours}h share window',
                    style: const TextStyle(fontSize: 12, color: Colors.white),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              dispatched
                  ? 'Contacts & KONECTA 24/7 Desk notified.'
                  : 'Alerting contacts & 24/7 Desk in ${_countdown}s...',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              _partnerAcknowledged
                  ? 'Security / Police Partner: Acknowledged'
                  : 'Security / Police Partner: Not yet acknowledged',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: _partnerAcknowledged ? KonectaColors.primary : Colors.orange.shade800,
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => setState(() => _partnerAcknowledged = true),
              child: const Text('Simulate Partner Acknowledgment'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _pinController,
              keyboardType: TextInputType.number,
              maxLength: 4,
              decoration: InputDecoration(
                labelText: 'Cancel false alarm with PIN (Demo: ${widget.pin})',
                errorText: _pinError,
                filled: true,
                fillColor: KonectaColors.background,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 6),
            FilledButton(
              onPressed: () {
                if (_pinController.text.trim() != widget.pin) {
                  setState(() => _pinError = 'Incorrect PIN. Demo PIN is ${widget.pin}.');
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


class _AbujaDistrictNode {
  const _AbujaDistrictNode(this.name, this.point);
  final String name;
  final LatLng point;
}

const _abujaNodes = [
  // Abuja (FCT)
  _AbujaDistrictNode('Wuse II', LatLng(9.0765, 7.4892)),
  _AbujaDistrictNode('Maitama', LatLng(9.0882, 7.4934)),
  _AbujaDistrictNode('CBD', LatLng(9.0579, 7.4951)),
  _AbujaDistrictNode('Asokoro', LatLng(9.0430, 7.5240)),
  _AbujaDistrictNode('Jabi', LatLng(9.0643, 7.4244)),
  _AbujaDistrictNode('Garki', LatLng(9.0355, 7.4934)),
  _AbujaDistrictNode('Gwarinpa', LatLng(9.1080, 7.4050)),
  _AbujaDistrictNode('Abuja Airport (ABV)', LatLng(9.0068, 7.2632)),
  // Kaduna State
  _AbujaDistrictNode('Kaduna City', LatLng(10.5105, 7.4165)),
  _AbujaDistrictNode('Barnawa, Kaduna', LatLng(10.4765, 7.4295)),
  _AbujaDistrictNode('Zaria, Kaduna', LatLng(11.0855, 7.7199)),
  _AbujaDistrictNode('Kafanchan, Kaduna', LatLng(9.5813, 8.2926)),
  // Nasarawa State
  _AbujaDistrictNode('Mararaba, Nasarawa', LatLng(9.0303, 7.6042)),
  _AbujaDistrictNode('Karu, Nasarawa', LatLng(9.0167, 7.6167)),
  _AbujaDistrictNode('Keffi, Nasarawa', LatLng(8.8465, 7.8735)),
  _AbujaDistrictNode('Akwanga, Nasarawa', LatLng(8.9069, 8.4066)),
  _AbujaDistrictNode('Lafia, Nasarawa', LatLng(8.4939, 8.5153)),
];

class _AbujaMapView extends StatefulWidget {
  const _AbujaMapView({
    required this.pickupLabel,
    required this.destinationLabel,
    required this.locating,
    required this.driverAccepted,
    this.etaLabel,
    this.userPoint,
    this.onlineDrivers = const [],
    required this.onSelectDestination,
    required this.onCenterTap,
  });

  final String pickupLabel;
  final String destinationLabel;
  final bool locating;
  final bool driverAccepted;
  final String? etaLabel;
  final LatLng? userPoint;
  final List<OnlineDriverLocation> onlineDrivers;
  final ValueChanged<String> onSelectDestination;
  final VoidCallback onCenterTap;

  @override
  State<_AbujaMapView> createState() => _AbujaMapViewState();
}

class _AbujaMapViewState extends State<_AbujaMapView> {
  static const _defaultPickup = LatLng(9.0765, 7.4892); // Wuse II, Abuja
  LatLng get _pickupPoint => widget.userPoint ?? _defaultPickup;

  final MapController _mapController = MapController();
  double _currentZoom = 13.0;

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  LatLng _destPoint() {
    final lower = widget.destinationLabel.toLowerCase();
    for (final node in _abujaNodes) {
      if (lower.contains(node.name.toLowerCase().split(' ').first)) {
        return node.point;
      }
    }
    return const LatLng(9.0882, 7.4934); // Default Maitama
  }

  void _zoomBy(double delta) {
    final nextZoom = (_currentZoom + delta).clamp(6.0, 17.5);
    _currentZoom = nextZoom;
    _mapController.move(_mapController.camera.center, nextZoom);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final destPoint = _destPoint();
    final statusText = widget.driverAccepted
        ? (widget.etaLabel ?? 'Driver assigned · On the way')
        : widget.locating
            ? 'Searching for online drivers…'
            : widget.onlineDrivers.isEmpty
                ? 'Tap a district on map'
                : '${widget.onlineDrivers.length} online driver${widget.onlineDrivers.length == 1 ? '' : 's'}';

    final tileLayer = TileLayer(
      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      userAgentPackageName: 'com.konecta.app',
    );

    return Container(
      height: 300,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: isDark ? const Color(0xFF233844) : KonectaColors.border),
        boxShadow: const [
          BoxShadow(color: Color(0x12102837), blurRadius: 18, offset: Offset(0, 6)),
        ],
      ),
      child: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: const LatLng(9.0765, 7.4892),
              initialZoom: _currentZoom,
              minZoom: 6.0,
              maxZoom: 18.0,
              onPositionChanged: (camera, _) {
                _currentZoom = camera.zoom;
              },
            ),
            children: [
              if (isDark)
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
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: [
                      _pickupPoint,
                      LatLng(
                        (_pickupPoint.latitude + destPoint.latitude) / 2 + 0.004,
                        (_pickupPoint.longitude + destPoint.longitude) / 2,
                      ),
                      destPoint,
                    ],
                    strokeWidth: 4.5,
                    color: KonectaColors.primary,
                  ),
                ],
              ),
              MarkerLayer(
                markers: [
                      // Tappable Abuja district markers
                      for (final node in _abujaNodes)
                        Marker(
                          point: node.point,
                          width: 96,
                          height: 30,
                          child: GestureDetector(
                            onTap: () {
                              widget.onSelectDestination(node.name);
                              _mapController.move(node.point, 13.5);
                            },
                            child: Center(
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? const Color(0xE0132028)
                                      : const Color(0xEAFFFFFF),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: isDark ? const Color(0xFF2B4A3E) : KonectaColors.border,
                                  ),
                                ),
                                child: Text(
                                  node.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                    color: isDark ? Colors.white : KonectaColors.textPrimary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),

                      // Pickup marker
                      Marker(
                        point: _pickupPoint,
                        width: 28,
                        height: 28,
                        child: Container(
                          decoration: BoxDecoration(
                            color: KonectaColors.primary,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                            boxShadow: const [
                              BoxShadow(color: Color(0x400F6E4C), blurRadius: 10),
                            ],
                          ),
                        ),
                      ),

                      // Destination marker
                      Marker(
                        point: destPoint,
                        width: 34,
                        height: 34,
                        child: const Icon(
                          Icons.location_on_rounded,
                          color: KonectaColors.primaryDark,
                          size: 32,
                        ),
                      ),

                      // Real online drivers from Firestore
                      for (final d in widget.onlineDrivers)
                        Marker(
                          point: LatLng(d.lat, d.lng),
                          width: 30,
                          height: 30,
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              border: Border.all(color: KonectaColors.primary, width: 1.8),
                              boxShadow: const [
                                BoxShadow(color: Color(0x28000000), blurRadius: 4),
                              ],
                            ),
                            child: const Icon(
                              Icons.directions_car_rounded,
                              size: 16,
                              color: KonectaColors.primaryDark,
                            ),
                          ),
                        ),
                    ],
                  ),
            ],
          ),

          // Destination pin & dark callout chip (top right)
          Positioned(
            top: 14,
            right: 14,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 175),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: KonectaColors.primaryDark,
                borderRadius: BorderRadius.circular(14),
                boxShadow: const [
                  BoxShadow(color: Color(0x30000000), blurRadius: 10, offset: Offset(0, 4)),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Destination',
                    style: TextStyle(fontSize: 9.5, color: Colors.white70),
                  ),
                  Text(
                    widget.destinationLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Live status pill (top left)
          Positioned(
            top: 14,
            left: 14,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xEB132028)
                    : const Color(0xF2FFFFFF),
                borderRadius: BorderRadius.circular(999),
                boxShadow: const [
                  BoxShadow(color: Color(0x1A000000), blurRadius: 8, offset: Offset(0, 2)),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: widget.locating ? Colors.orange : const Color(0xFF16A34A),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    statusText,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : KonectaColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Pick up point callout
          Positioned(
            left: 14,
            bottom: 14,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 195),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF132028) : Colors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: const [
                  BoxShadow(color: Color(0x20000000), blurRadius: 10, offset: Offset(0, 4)),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Pick up point',
                    style: TextStyle(fontSize: 9.5, color: KonectaColors.textMuted),
                  ),
                  Text(
                    widget.pickupLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : KonectaColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Zoom + / - and Recenter controls (bottom right)
          Positioned(
            right: 14,
            bottom: 14,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _mapCircleButton(
                  isDark: isDark,
                  icon: Icons.add_rounded,
                  onTap: () => _zoomBy(1.0),
                ),
                const SizedBox(height: 6),
                _mapCircleButton(
                  isDark: isDark,
                  icon: Icons.remove_rounded,
                  onTap: () => _zoomBy(-1.0),
                ),
                const SizedBox(height: 6),
                _mapCircleButton(
                  isDark: isDark,
                  icon: Icons.my_location_rounded,
                  onTap: () {
                    _currentZoom = 13.0;
                    _mapController.move(_pickupPoint, 13.0);
                    widget.onCenterTap();
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _mapCircleButton({
    required bool isDark,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF132028) : Colors.white,
          shape: BoxShape.circle,
          boxShadow: const [
            BoxShadow(color: Color(0x22000000), blurRadius: 8, offset: Offset(0, 2)),
          ],
        ),
        child: Icon(
          icon,
          color: isDark ? const Color(0xFF6EE7B7) : KonectaColors.primary,
          size: 18,
        ),
      ),
    );
  }
}


class _DriverCallScreen extends StatefulWidget {
  const _DriverCallScreen({
    required this.driverName,
    required this.vehicleInfo,
    this.driverPhoto,
    this.rideId,
    this.incomingCallId,
    required this.onOpenMessage,
    required this.onCallEnded,
  });

  final String driverName;
  final String vehicleInfo;
  final Uint8List? driverPhoto;
  final String? rideId;
  final String? incomingCallId;
  final VoidCallback onOpenMessage;
  final VoidCallback onCallEnded;

  @override
  State<_DriverCallScreen> createState() => _DriverCallScreenState();
}

class _DriverCallScreenState extends State<_DriverCallScreen> {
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
          callerRole: 'rider',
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

  String _statusText() {
    if (_callState == 'Connected' || widget.rideId == null) {
      if (widget.rideId == null && _seconds < 2) return 'Ringing…';
      final mins = (_seconds ~/ 60).toString().padLeft(2, '0');
      final secs = (_seconds % 60).toString().padLeft(2, '0');
      return '$mins:$secs';
    }
    return _callState;
  }

  Widget _callControl({
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: active ? Colors.white : Colors.white12,
              ),
              child: Icon(
                icon,
                color: active ? KonectaColors.primaryDark : Colors.white,
                size: 26,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KonectaColors.primaryDark,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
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
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                children: [
                  Container(
                    width: 98,
                    height: 98,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white12,
                      border: Border.all(color: Colors.white24, width: 2),
                      image: widget.driverPhoto != null
                          ? DecorationImage(
                              image: MemoryImage(widget.driverPhoto!),
                              fit: BoxFit.cover,
                            )
                          : null,
                    ),
                    child: widget.driverPhoto == null
                        ? const Icon(Icons.person_rounded, color: Colors.white, size: 46)
                        : null,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    widget.driverName,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.vehicleInfo,
                    style: const TextStyle(fontSize: 14, color: Colors.white70),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _statusText(),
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
                      _callControl(
                        icon: _muted ? Icons.mic_off_rounded : Icons.mic_rounded,
                        label: 'Mute',
                        active: _muted,
                        onTap: () {
                          setState(() => _muted = !_muted);
                          _callSession.setMuted(_muted);
                        },
                      ),
                      _callControl(
                        icon: Icons.volume_up_rounded,
                        label: 'Speaker',
                        active: _speaker,
                        onTap: () {
                          setState(() => _speaker = !_speaker);
                          _callSession.setSpeaker(_speaker);
                        },
                      ),
                      _callControl(
                        icon: Icons.chat_bubble_outline_rounded,
                        label: 'Message',
                        active: false,
                        onTap: widget.onOpenMessage,
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: 220,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: KonectaColors.sos,
                        minimumSize: const Size.fromHeight(54),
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


class _VehicleIllustration extends StatelessWidget {
  const _VehicleIllustration({required this.tierId});

  final String tierId;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _SideVehiclePainter(tierId: tierId),
      size: const Size(56, 32),
    );
  }
}

class _SideVehiclePainter extends CustomPainter {
  const _SideVehiclePainter({required this.tierId});

  final String tierId;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    if (tierId == 'bike') {
      // Quick Drop Motorbike silhouette
      final wheelPaint = Paint()..color = const Color(0xFF1A252C);
      canvas.drawCircle(Offset(w * 0.24, h * 0.72), h * 0.19, wheelPaint);
      canvas.drawCircle(Offset(w * 0.76, h * 0.72), h * 0.19, wheelPaint);
      canvas.drawCircle(Offset(w * 0.24, h * 0.72), h * 0.09, Paint()..color = Colors.white70);
      canvas.drawCircle(Offset(w * 0.76, h * 0.72), h * 0.09, Paint()..color = Colors.white70);

      final frame = Path()
        ..moveTo(w * 0.24, h * 0.70)
        ..lineTo(w * 0.44, h * 0.44)
        ..lineTo(w * 0.64, h * 0.44)
        ..lineTo(w * 0.76, h * 0.70);
      canvas.drawPath(
        frame,
        Paint()
          ..color = KonectaColors.primary
          ..strokeWidth = 3.2
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.34, h * 0.36, w * 0.24, h * 0.12),
          const Radius.circular(4),
        ),
        Paint()..color = KonectaColors.primaryDark,
      );
      return;
    }

    final isSuv = tierId == 'suv';
    final isPremium = tierId == 'comfort';
    final bodyColor = isSuv
        ? const Color(0xFF1E2D36)
        : isPremium
            ? const Color(0xFFFFFFFF)
            : const Color(0xFFDDE5EA);

    // Soft ground shadow
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.5, h * 0.84), width: w * 0.82, height: h * 0.16),
      Paint()..color = const Color(0x22000000),
    );

    // Car body path
    final body = Path()
      ..moveTo(w * 0.08, h * 0.72)
      ..lineTo(w * 0.10, h * 0.48)
      ..quadraticBezierTo(w * 0.16, h * 0.44, w * 0.26, h * 0.44)
      ..lineTo(w * 0.36, isSuv ? h * 0.20 : h * 0.23)
      ..lineTo(isSuv ? w * 0.76 : w * 0.67, isSuv ? h * 0.20 : h * 0.23)
      ..lineTo(isSuv ? w * 0.86 : w * 0.78, h * 0.44)
      ..quadraticBezierTo(w * 0.92, h * 0.46, w * 0.93, h * 0.60)
      ..lineTo(w * 0.91, h * 0.72)
      ..close();

    canvas.drawPath(body, Paint()..color = bodyColor);
    canvas.drawPath(
      body,
      Paint()
        ..color = KonectaColors.primaryDark.withAlpha(70)
        ..strokeWidth = 1.1
        ..style = PaintingStyle.stroke,
    );

    // Tinted cabin windows
    final glass = Path()
      ..moveTo(w * 0.30, h * 0.44)
      ..lineTo(w * 0.38, isSuv ? h * 0.25 : h * 0.28)
      ..lineTo(isSuv ? w * 0.72 : w * 0.64, isSuv ? h * 0.25 : h * 0.28)
      ..lineTo(isSuv ? w * 0.79 : w * 0.73, h * 0.44)
      ..close();
    canvas.drawPath(glass, Paint()..color = const Color(0xFF284658));

    // Headlight & taillight
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.86, h * 0.50, w * 0.06, h * 0.09),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFFFEF08A),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.08, h * 0.50, w * 0.05, h * 0.09),
        const Radius.circular(2),
      ),
      Paint()..color = KonectaColors.sos,
    );

    // Wheels + alloy rims
    final tirePaint = Paint()..color = const Color(0xFF162026);
    final rimPaint = Paint()..color = const Color(0xFFD0D8DE);
    for (final cx in [w * 0.27, w * 0.75]) {
      canvas.drawCircle(Offset(cx, h * 0.73), h * 0.16, tirePaint);
      canvas.drawCircle(Offset(cx, h * 0.73), h * 0.08, rimPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _SideVehiclePainter oldDelegate) => oldDelegate.tierId != tierId;
}
