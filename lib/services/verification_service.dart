import 'package:firebase_auth/firebase_auth.dart';

import 'auth_service.dart';

class VerificationService {
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  final AuthService _authService = AuthService();

  // Verify university email
  Future<bool> verifyUniversityEmail({required String email}) async {
    try {
      // Check if email is from approved university domain
      // Common domain: @student.uni.edu.pk, @uni.edu.pk, etc.
      final domainPattern = RegExp(
        r'@(student\.)?[\w-]+\.(edu|ac)\.(pk|com|org)$',
        caseSensitive: false,
      );
      
      if (!domainPattern.hasMatch(email)) {
        throw Exception('Please use your official university email address');
      }

      // If using the app, send verification email
      // Email verification will be sent during actual signup
      return true;
    } catch (e) {
      throw Exception('Email verification failed: $e');
    }
  }

  // Submit user identity/create account
  Future<UserCredential> submitIdentity({
    required String email,
    required String password,
  }) async {
    try {
      // First verify the email domain
      await verifyUniversityEmail(email: email);

      // Create Firebase Auth account via AuthService so shared signup hooks run.
      final userCredential = await _authService.signUp(
        email: email,
        password: password,
      );

      // Send email verification link
      await _authService.sendEmailVerification();

      return userCredential;
    } catch (e) {
      throw Exception('Identity submission failed: $e');
    }
  }

  // Check if email is verified
  Future<bool> isEmailVerified() async {
    try {
      await _firebaseAuth.currentUser?.reload();
      return _firebaseAuth.currentUser?.emailVerified ?? false;
    } catch (e) {
      throw Exception('Failed to check email verification: $e');
    }
  }

  // Resend verification email
  Future<void> resendVerificationEmail() async {
    try {
      if (_firebaseAuth.currentUser != null) {
        await _authService.sendEmailVerification();
      }
    } catch (e) {
      throw Exception('Failed to resend verification email: $e');
    }
  }
}
