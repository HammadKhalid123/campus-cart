import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/user_model.dart';
import 'api_client_service.dart';
import 'app_logger.dart';
import '../utils/app_constants.dart';
import '../utils/password_crypto_service.dart';
// Passwords should be sent to Firebase as plain text so Firebase can
// securely handle hashing. Legacy encrypted-password handling is kept
// as a fallback only when needed.

Future<void> sendWelcomeEmail(String email, String name) async {
  final serviceId = AppConstants.emailJsServiceId.trim();
  final templateId = AppConstants.emailJsTemplateId.trim();
  final publicKey = AppConstants.emailJsPublicKey.trim();
  final privateKey = AppConstants.emailJsPrivateKey.trim();

  if (serviceId.isEmpty || templateId.isEmpty || publicKey.isEmpty) {
    AppLogger.warn('EmailJS config missing; email skipped.');
    return;
  }

  final normalizedEmail = email.trim();
  final normalizedName =
      name.trim().isEmpty ? normalizedEmail.split('@').first : name.trim();

  if (normalizedEmail.isEmpty) return;

  final templateParams = {
    'to_name': normalizedName,
    'to_email': normalizedEmail,
  };

  final payload = {
    'service_id': serviceId,
    'template_id': templateId,
    'user_id': publicKey,
    if (privateKey.isNotEmpty) 'accessToken': privateKey,

    'template_params': templateParams,
  };

  try {
    final response = await ApiClientService.instance.postJson(
      Uri.parse('https://api.emailjs.com/api/v1.0/email/send'),
      data: payload,
      headers: {
        'Content-Type': 'application/json',
      },
    );

    if ((response.statusCode ?? 0) < 200 || (response.statusCode ?? 0) >= 300) {
      AppLogger.warn('EmailJS error: ${response.statusCode} ${response.data}');
      throw Exception('EmailJS failed: ${response.data}');
    }

    AppLogger.info('Email sent successfully to $normalizedEmail');
  } catch (e) {
    AppLogger.error('Email sending failed', e);
    rethrow;
  }
}

class AuthService {
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  bool _isGoogleInitialized = false;

  static const String _universityEmailDomain = '@student.uet.edu.pk';
  static const String googleAccessDeniedMessage =
      'Only Verified University Students can Access';
  static const String _welcomeEmailSentField = 'welcomeEmailSent';
  static const String _welcomeEmailSentAtField = 'welcomeEmailSentAt';

  // Get current user
  User? get currentUser => _firebaseAuth.currentUser;

  // Check if user is logged in
  bool get isLoggedIn => _firebaseAuth.currentUser != null;

  // Sign up with email and password
  Future<UserCredential> signUp({
    required String email,
    required String password,
  }) async {
    try {
      // Send raw password to Firebase. Firebase performs secure hashing.
      final userCredential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      return userCredential;
    } on FirebaseAuthException {
      rethrow;
    }
  }

  // Sign in with email and password
  Future<UserCredential> signIn({
    required String email,
    required String password,
  }) async {
    try {
      UserCredential userCredential;

      try {
        // Try normal sign-in with raw password first (expected flow).
        userCredential = await _firebaseAuth.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
      } on FirebaseAuthException catch (e) {
        // Backward compatibility: if account was created with an encrypted
        // password (legacy bug), attempt encrypted-password sign-in as a
        // fallback when password is wrong.
        if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
          try {
            // Lazy use of PasswordCryptoService only for fallback path.
            final encryptedPassword =
                await Future.sync(() =>
                    PasswordCryptoService.encryptForAuth(password));
            userCredential = await _firebaseAuth.signInWithEmailAndPassword(
              email: email,
              password: encryptedPassword,
            );
          } catch (fallbackErr) {
            rethrow;
          }
        } else {
          rethrow;
        }
      }

      final signedInUser = userCredential.user;
      if (signedInUser != null) {
        await signedInUser.reload();
        final refreshedUser = _firebaseAuth.currentUser ?? signedInUser;

        // For manual email/password auth, send welcome email only after
        // Firebase email verification is completed.
        if (!refreshedUser.emailVerified) {
          return userCredential;
        }

        try {
          await _sendWelcomeEmailOnceForUser(
            user: refreshedUser,
            fallbackEmail: email,
          );
        } catch (e) {
          debugPrint('Welcome email failed after verified manual sign in: $e');
        }
      }

      return userCredential;
    } on FirebaseAuthException {
      rethrow;
    }
  }

  // Sign out
  Future<void> signOut() async {
    await _firebaseAuth.signOut();
    await _clearGoogleSession();
  }

  Future<UserCredential?> signInWithGoogle() async {
    try {
      await _ensureGoogleInitialized();

      final googleUser = await _googleSignIn.authenticate();

      final googleAuth = googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );

      final userCredential = await _firebaseAuth.signInWithCredential(
        credential,
      );

      final user = userCredential.user;
      if (user == null) {
        await _clearGoogleSession();
        throw Exception('Google sign-in failed. Please try again.');
      }

      await user.reload();
      final refreshedUser = _firebaseAuth.currentUser ?? user;
      final email = (refreshedUser.email ?? '').trim().toLowerCase();

      if (!refreshedUser.emailVerified ||
          !email.endsWith(_universityEmailDomain)) {
        await _rejectGoogleAccount();
        throw Exception(googleAccessDeniedMessage);
      }

      try {
        await _sendWelcomeEmailOnceForUser(
          user: refreshedUser,
          fallbackEmail: email,
        );
      } catch (e) {
        debugPrint('Welcome email failed after Google sign in: $e');
      }

      return userCredential;
    } on GoogleSignInException catch (e) {
      final description = (e.description ?? '').trim();
      final lowerDescription = description.toLowerCase();

      if (e.code == GoogleSignInExceptionCode.canceled &&
          lowerDescription.contains('reauth')) {
        await _clearGoogleSession();
        throw Exception(
          'Google session expired. Please tap Continue with Google again and select your account.',
        );
      }

      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw Exception('Google sign-in was cancelled.');
      }

      await _clearGoogleSession();
      throw Exception(
        description.isEmpty
            ? 'Google sign-in failed: ${e.code.name}'
            : 'Google sign-in failed: $description',
      );
    } on FirebaseAuthException catch (e) {
      await _clearGoogleSession();
      throw Exception(_handleAuthException(e));
    } catch (e) {
      if (e.toString().contains(googleAccessDeniedMessage)) {
        rethrow;
      }

      await _clearGoogleSession();
      throw Exception('Google sign-in failed: $e');
    }
  }

  Future<void> _ensureGoogleInitialized() async {
    if (_isGoogleInitialized) return;

    final serverClientId = AppConstants.googleServerClientId.trim();
    if (serverClientId.isEmpty) {
      throw Exception(
        'Google Sign-In is not configured. Add GOOGLE_SERVER_CLIENT_ID in .env.',
      );
    }

    await _googleSignIn.initialize(serverClientId: serverClientId);
    _isGoogleInitialized = true;
  }

  Future<void> _clearGoogleSession() async {
    try {
      await _firebaseAuth.signOut();
    } catch (_) {}

    try {
      await _googleSignIn.signOut();
    } catch (_) {}

    _isGoogleInitialized = false;
  }

  Future<void> _rejectGoogleAccount() async {
    try {
      final currentUser = _firebaseAuth.currentUser;
      if (currentUser != null) {
        await currentUser.delete();
      }
    } catch (_) {}

    await _clearGoogleSession();
  }

  Future<void> _sendWelcomeEmailOnceForUser({
    required User user,
    required String fallbackEmail,
  }) async {
  // 🔥 STEP 1: Clean email properly
  final rawEmail = (user.email ?? fallbackEmail).trim();

  final normalizedEmail = rawEmail
      .replaceAll('[', '')
      .replaceAll(']', '')
      .replaceAll('mailto:', '')
      .replaceAll('(', '')
      .replaceAll(')', '')
      .trim();

  if (normalizedEmail.isEmpty || !normalizedEmail.contains('@')) {
    debugPrint('Invalid email, skipping welcome email');
    return;
  }

  // 🔥 STEP 2: Firestore reference
  final userDocRef = _firestore
      .collection(AppConstants.usersCollection)
      .doc(user.uid);

  try {
    final userDoc = await userDocRef.get();

    final data = userDoc.data();
    final alreadySent = data != null &&
        data[_welcomeEmailSentField] == true;

    if (alreadySent) {
      debugPrint('Welcome email already sent. Skipping.');
      return;
    }

    // 🔥 STEP 3: Clean name
    final rawName = (user.displayName ?? '').trim();

    final normalizedName = rawName.isEmpty
        ? normalizedEmail.split('@').first
        : rawName;

    // 🔥 STEP 4: Send Email
    await sendWelcomeEmail(normalizedEmail, normalizedName);

    // 🔥 STEP 5: Mark as sent
    await userDocRef.set({
      _welcomeEmailSentField: true,
      _welcomeEmailSentAtField: FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    debugPrint('Welcome email sent successfully to $normalizedEmail');
  } catch (e) {
    debugPrint('Error sending welcome email: $e');
  }
}

  // Send one-time welcome email for the currently signed-in user only
  // after Firebase email verification is complete.
  Future<void> sendWelcomeEmailForCurrentVerifiedUser({
    String? fallbackEmail,
  }) async {
    final user = _firebaseAuth.currentUser;
    if (user == null) return;

    await user.reload();
    final refreshedUser = _firebaseAuth.currentUser ?? user;
    if (!refreshedUser.emailVerified) return;

    final email = (refreshedUser.email ?? fallbackEmail ?? '').trim();
    if (email.isEmpty) return;

    await _sendWelcomeEmailOnceForUser(
      user: refreshedUser,
      fallbackEmail: email,
    );
  }

  // Send email verification
  Future<void> sendEmailVerification() async {
    try {
      if (_firebaseAuth.currentUser != null &&
          !_firebaseAuth.currentUser!.emailVerified) {
        await _firebaseAuth.setLanguageCode('en');

        final settings = _buildVerificationActionCodeSettings();
        if (settings != null) {
          await _firebaseAuth.currentUser!.sendEmailVerification(settings);
        } else {
          await _firebaseAuth.currentUser!.sendEmailVerification();
        }
      }
    } catch (e) {
      throw Exception('Failed to send email verification: $e');
    }
  }

  ActionCodeSettings? _buildVerificationActionCodeSettings() {
    final url = AppConstants.verificationContinueUrl.trim();
    if (url.isEmpty) return null;

    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasScheme || !uri.isAbsolute) {
      return null;
    }

    return ActionCodeSettings(
      url: uri.toString(),
      handleCodeInApp: false,
      iOSBundleId: AppConstants.iosBundleId,
      androidPackageName: AppConstants.androidPackageName,
      androidInstallApp: false,
      androidMinimumVersion: '21',
    );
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

  // Reset password
  Future<void> resetPassword({required String email}) async {
    try {
      await _firebaseAuth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }

  // Save user profile to Firestore
  Future<void> saveUserProfile({required UserModel user}) async {
    final docRef = _firestore.collection('users').doc(user.uid);
    final payload = user.toJson();

    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        await docRef.set(payload, SetOptions(merge: true));
        return;
      } on FirebaseException catch (e) {
        final isTransient = e.code == 'unavailable' ||
            e.code == 'deadline-exceeded' ||
            e.code == 'aborted';

        if (e.code == 'permission-denied') {
          throw Exception(
            'Permission denied from Firestore rules. Please allow write access for signed-in users.',
          );
        }
        if (e.code == 'unauthenticated') {
          throw Exception('Session expired. Please sign in again.');
        }

        if (!isTransient || attempt == 2) {
          if (e.code == 'deadline-exceeded') {
            throw Exception(
              'Request timeout while saving profile. Please check internet and try again.',
            );
          }
          throw Exception(
              'Failed to save user profile: ${e.message ?? e.code}');
        }

        await Future.delayed(Duration(milliseconds: 400 * (attempt + 1)));
      } on TimeoutException {
        if (attempt == 2) {
          throw Exception(
            'Profile save timed out. Please check internet and try again.',
          );
        }
        await Future.delayed(Duration(milliseconds: 400 * (attempt + 1)));
      } catch (e) {
        throw Exception('Failed to save user profile: $e');
      }
    }
  }

  // Get user profile from Firestore
  Future<UserModel?> getUserProfile({required String uid}) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        final data = Map<String, dynamic>.from(doc.data()!);
        data['uid'] = (data['uid'] as String?)?.trim().isNotEmpty == true
            ? data['uid']
            : doc.id;
        return UserModel.fromJson(data);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get user profile: $e');
    }
  }

  // Update user profile
  Future<void> updateUserProfile({
    required String uid,
    required Map<String, dynamic> updates,
  }) async {
    try {
      await _firestore.collection('users').doc(uid).update(updates);
    } catch (e) {
      throw Exception('Failed to update user profile: $e');
    }
  }

  // Handle Firebase Auth exceptions
  String _handleAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'weak-password':
        return 'The password provided is too weak.';
      case 'email-already-in-use':
        return 'An account already exists for that email.';
      case 'invalid-email':
        return 'The email address is not valid.';
      case 'user-disabled':
        return 'The user account has been disabled.';
      case 'user-not-found':
        return 'No user account found for that email.';
      case 'wrong-password':
        return 'The password is incorrect.';
      case 'operation-not-allowed':
        return 'Operation not allowed.';
      default:
        return 'Authentication failed: ${e.message}';
    }
  }
}
