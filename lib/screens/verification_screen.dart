import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:campus_cart/utils/app_colors.dart';
import 'package:campus_cart/utils/responsive.dart';
import 'package:campus_cart/utils/ui_metrics.dart';
import 'package:campus_cart/constants/app_strings.dart';
import 'package:campus_cart/widgets/campus_page_app_bar.dart';
import 'package:campus_cart/widgets/labeled_text_field.dart';
import 'package:campus_cart/widgets/primary_button.dart';
import 'package:campus_cart/widgets/brand_lockup.dart';
import '../services/auth_service.dart';
import 'home_screen.dart';
import 'profile_setup.dart';

class VerificationScreen extends StatefulWidget {
  const VerificationScreen({super.key});

  @override
  State<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _authService = AuthService();

  bool _isLoading = false;
  bool _isGoogleLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  // Strict format: 2023cs627@student.edu.pk
  bool _isUniversityEmail(String email) {
    return RegExp(
      r'^[a-zA-Z0-9]+@student\.[a-zA-Z0-9-]+\.edu\.pk$',
    ).hasMatch(email.trim());
  }

  // Validate form
  String? _validateForm() {
    if (_emailController.text.trim().isEmpty) {
      return AppStrings.emailRequired;
    }
    if (!_isUniversityEmail(_emailController.text.trim())) {
      return AppStrings.useUniversityEmail;
    }
    if (_passwordController.text.isEmpty) {
      return AppStrings.passwordRequired;
    }
    if (_passwordController.text.length < 8) {
      return AppStrings.passwordMinLength;
    }
    if (_passwordController.text != _confirmPasswordController.text) {
      return AppStrings.passwordsDoNotMatch;
    }
    return null;
  }

  String _authErrorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return AppStrings.accountAlreadyExists;
      case 'invalid-email':
        return AppStrings.invalidEmailFormat;
      case 'weak-password':
        return AppStrings.weakPassword;
      case 'operation-not-allowed':
        return AppStrings.signupNotEnabled;
      default:
        return e.message ?? AppStrings.signupFailedTryAgain;
    }
  }

  void _showError(String message) {
    setState(() => _errorMessage = message);
  }

  Future<void> _signUp() async {
    final error = _validateForm();
    if (error != null) {
      _showError(error);
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final email = _emailController.text.trim();
      final password = _passwordController.text;

      await _authService.signUp(
        email: email,
        password: password,
      );

      await _authService.sendEmailVerification();

      if (mounted) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => EmailSentScreen(email: email),
          ),
        );
      }
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        await _handleExistingAccount(email: _emailController.text.trim());
      } else {
        _showError(_authErrorMessage(e));
      }
    } catch (_) {
      _showError(AppStrings.signupFailedTryAgain);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _continueWithGoogle() async {
    setState(() {
      _isGoogleLoading = true;
      _errorMessage = null;
    });

    try {
      final credential = await _authService.signInWithGoogle();
      final user = credential?.user;

      if (user == null) {
        return;
      }

      if (!mounted) return;
      await _navigateAfterVerification(user);
    } catch (e) {
      final message = e.toString().replaceFirst('Exception: ', '').trim();
      _showError(
        message.isEmpty ? AppStrings.googleSignInFailedTryAgain : message,
      );
    } finally {
      if (mounted) {
        setState(() => _isGoogleLoading = false);
      }
    }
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

  Future<void> _navigateAfterVerification(User user) async {
    final profile = await _authService.getUserProfile(uid: user.uid);

    if (!mounted) return;

    if (_isProfileSetupComplete(profile?.toJson())) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
      return;
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const ProfileSetupScreen()),
    );
  }

  Future<void> _handleExistingAccount({required String email}) async {
    try {
      final credential = await _authService.signIn(
        email: email,
        password: _passwordController.text,
      );

      final signedInUser = credential.user;
      if (signedInUser == null) {
        _showError(AppStrings.signInFailedTryAgain);
        return;
      }

      await signedInUser.reload();
      final refreshedUser = FirebaseAuth.instance.currentUser;

      if (!mounted || refreshedUser == null) {
        return;
      }

      if (refreshedUser.emailVerified) {
        await _navigateAfterVerification(refreshedUser);
      } else {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => EmailSentScreen(email: email),
          ),
        );
      }
    } on FirebaseAuthException catch (e) {
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        _showError(AppStrings.accountExistsEnterPassword);
        return;
      }
      _showError(_authErrorMessage(e));
    } catch (_) {
      _showError(AppStrings.existingAccountLoginFailed);
    }
  }

  InputDecoration _inputDecoration({
    required String hintText,
    Widget? suffixIcon,
  }) {
    return UiMetrics.inputDecoration(
      hintText: hintText,
      suffixIcon: suffixIcon,
    );
  }

  @override
  Widget build(BuildContext context) {
    final maxWidth = Responsive.maxContentWidth(context);

    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: AppColors.background,
      appBar: const CampusPageAppBar(
        title: AppStrings.campusVerification,
        centerTitle: true,
        showBackButton: false,
        titleSpacing: 12,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
              child: Padding(
              padding: UiMetrics.pagePadding,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const SizedBox(height: 20),
                    const BrandLockup(logoSize: 76),

                    const SizedBox(height: 16),

                    // Title
                    const Text(
                      AppStrings.verifyCampusAccount,
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 12),

                    // Subtitle
                    const Text(
                      AppStrings.verificationSubtitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 14,
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Error message
                    if (_errorMessage != null)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red.shade100,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.red.shade200),
                        ),
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(
                            color: Colors.red,
                            fontSize: 12,
                          ),
                        ),
                      ),

                    if (_errorMessage != null) const SizedBox(height: 16),

                    // Email field
                    LabeledTextField(
                      label: AppStrings.universityEmail,
                      hintText: AppStrings.universityEmailHint,
                      controller: _emailController,
                      enabled: !_isLoading,
                    ),

                    const SizedBox(height: 16),

                    // Password field
                    TextField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      enabled: !_isLoading,
                      decoration: _inputDecoration(
                        hintText: AppStrings.createPassword,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_off
                                : Icons.visibility,
                            color: AppColors.textSecondary,
                          ),
                          onPressed: () {
                            setState(
                              () => _obscurePassword = !_obscurePassword,
                            );
                          },
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Confirm password field
                    TextField(
                      controller: _confirmPasswordController,
                      obscureText: _obscureConfirmPassword,
                      enabled: !_isLoading,
                      decoration: _inputDecoration(
                        hintText: AppStrings.confirmPassword,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureConfirmPassword
                                ? Icons.visibility_off
                                : Icons.visibility,
                            color: AppColors.textSecondary,
                          ),
                          onPressed: () {
                            setState(
                              () => _obscureConfirmPassword =
                                  !_obscureConfirmPassword,
                            );
                          },
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Verify button
                    PrimaryButton(
                      label: _isLoading
                          ? AppStrings.creatingAccount
                          : AppStrings.createAccount,
                      onPressed: _isLoading ? null : _signUp,
                    ),

                    const SizedBox(height: 16),

                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: OutlinedButton(
                        onPressed: (_isLoading || _isGoogleLoading)
                            ? null
                            : _continueWithGoogle,
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                            color: _isGoogleLoading
                                ? AppColors.primary
                                : AppColors.inputBorder,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          backgroundColor: _isGoogleLoading
                              ? AppColors.primary.withValues(alpha: 0.12)
                              : AppColors.surface,
                        ),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          transitionBuilder: (child, animation) {
                            return FadeTransition(opacity: animation, child: child);
                          },
                          child: Row(
                            key: ValueKey<bool>(_isGoogleLoading),
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (_isGoogleLoading)
                                const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      AppColors.primary,
                                    ),
                                  ),
                                )
                              else
                                Image.asset(
                                  'assets/branding/google.png',
                                  width: 18,
                                  height: 18,
                                ),
                              const SizedBox(width: 10),
                              Text(
                                _isGoogleLoading
                                    ? AppStrings.signingInWithGoogle
                                    : AppStrings.continueWithGoogle,
                                style: TextStyle(
                                  color: _isGoogleLoading
                                      ? AppColors.primary
                                      : AppColors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Info box
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.infoBox,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.inputBorder),
                      ),
                      child: const Text(
                        AppStrings.verificationInfoText,
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),

                    const SizedBox(height: 50),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class EmailSentScreen extends StatefulWidget {
  final String email;

  const EmailSentScreen({super.key, required this.email});

  @override
  State<EmailSentScreen> createState() => _EmailSentScreenState();
}

class _EmailSentScreenState extends State<EmailSentScreen> {
  final _authService = AuthService();
  bool _isChecking = false;
  bool _isResending = false;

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

  Future<void> _navigateAfterVerification(User user) async {
    final profile = await _authService.getUserProfile(uid: user.uid);

    if (!mounted) return;

    if (_isProfileSetupComplete(profile?.toJson())) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
      return;
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const ProfileSetupScreen()),
    );
  }

  Future<void> _checkVerification() async {
    setState(() => _isChecking = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        _showSnackBar(AppStrings.sessionExpiredLoginAgain);
        return;
      }

      await user.reload();
      final refreshedUser = FirebaseAuth.instance.currentUser;

      if (!mounted) {
        return;
      }

      if (refreshedUser?.emailVerified == true) {
        await _authService.sendWelcomeEmailForCurrentVerifiedUser(
          fallbackEmail: widget.email,
        );
        await _navigateAfterVerification(refreshedUser!);
      } else {
        _showSnackBar(AppStrings.clickEmailLinkFirst);
      }
    } catch (_) {
      _showSnackBar(AppStrings.verificationCheckFailed);
    } finally {
      if (mounted) {
        setState(() => _isChecking = false);
      }
    }
  }

  Future<void> _resendEmail() async {
    setState(() => _isResending = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        _showSnackBar(AppStrings.sessionExpiredLoginAgain);
        return;
      }

      await _authService.sendEmailVerification();
      _showSnackBar(AppStrings.emailResentSuccess);
    } catch (_) {
      _showSnackBar(AppStrings.emailResendFailed);
    } finally {
      if (mounted) {
        setState(() => _isResending = false);
      }
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.primary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final maxWidth = Responsive.maxContentWidth(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const CampusPageAppBar(title: AppStrings.checkInbox),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Padding(
              padding: UiMetrics.pagePadding,
              child: Column(
                children: [
                  const SizedBox(height: 24),
                  const BrandLockup(logoSize: 76),
                  const SizedBox(height: 20),
                  const Text(
                    AppStrings.verificationEmailSent,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    AppStrings.verificationLinkSentTo.replaceAll(
                      '{email}',
                      widget.email,
                    ),
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 28),
                  PrimaryButton(
                    label: _isChecking
                        ? AppStrings.checking
                        : AppStrings.iHaveVerified,
                    onPressed: _isChecking ? null : _checkVerification,
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton(
                      onPressed: _isResending ? null : _resendEmail,
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.inputBorder),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        _isResending
                            ? AppStrings.sending
                            : AppStrings.resendEmail,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    AppStrings.verificationFooter,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
