import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../utils/app_colors.dart';
import '../widgets/brand_lockup.dart';
import 'auth_screen.dart';
import 'home_screen.dart';
import 'profile_setup.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final _authService = AuthService();
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _bootstrap();
    });
  }

  bool _isProfileSetupComplete(Map<String, dynamic>? data) {
    if (data == null) return false;

    final fullName = (data['fullName'] as String?)?.trim() ?? '';
    final course = (data['course'] as String?)?.trim() ?? '';
    final academicYear = (data['academicYear'] as String?)?.trim() ?? '';
    final accommodation = (data['accommodation'] as String?)?.trim() ?? '';
    final whatsappNumber = (data['whatsappNumber'] as String?)?.trim() ?? '';

    return fullName.isNotEmpty &&
        course.isNotEmpty &&
        academicYear.isNotEmpty &&
      accommodation.isNotEmpty &&
      whatsappNumber.isNotEmpty;
  }

  void _goTo(Widget screen) {
    if (!mounted || _hasNavigated) return;
    _hasNavigated = true;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => screen),
    );
  }

  Future<void> _routeForSignedInUser(User user) async {
    try {
      final profile = await _authService.getUserProfile(uid: user.uid);
      if (_isProfileSetupComplete(profile?.toJson())) {
        _goTo(const HomeScreen());
      } else {
        if (user.emailVerified) {
          _goTo(const ProfileSetupScreen());
        } else {
          _goTo(const AuthScreen());
        }
      }
    } catch (_) {
      if (user.emailVerified) {
        _goTo(const ProfileSetupScreen());
      } else {
        _goTo(const AuthScreen());
      }
    }
  }

  Future<void> _bootstrap() async {
    try {
      final cachedUser = FirebaseAuth.instance.currentUser;
      if (cachedUser == null) {
        _goTo(const AuthScreen());
        return;
      }

      var effectiveUser = cachedUser;

      try {
        // Network failure during reload should not drop an existing session.
        await cachedUser.reload();
        final refreshedUser = FirebaseAuth.instance.currentUser;
        if (refreshedUser != null) {
          effectiveUser = refreshedUser;
        }
      } catch (_) {
        // Keep using cached user if refresh is temporarily unavailable.
      }

      await _routeForSignedInUser(effectiveUser);
    } catch (_) {
      _goTo(const AuthScreen());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFE8EDFF),
              Color(0xFFF8F9FE),
              Color(0xFFFFFFFF),
            ],
          ),
        ),
        child: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              BrandLockup(),
              SizedBox(height: 26),
              SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
