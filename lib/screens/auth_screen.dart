import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../constants/app_strings.dart';
import '../services/auth_service.dart';
import '../utils/app_colors.dart';
import '../utils/responsive.dart';
import '../utils/ui_metrics.dart';
import '../widgets/brand_lockup.dart';
import '../widgets/campus_page_app_bar.dart';
import '../widgets/labeled_text_field.dart';
import '../widgets/primary_button.dart';
import 'home_screen.dart';
import 'profile_setup.dart';

enum _AuthMode { signIn, signUp }

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _authService = AuthService();

  _AuthMode _mode = _AuthMode.signIn;
  bool _isLoading = false;
  bool _isGoogleLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  String? _errorMessage;

  bool get _isSignInMode => _mode == _AuthMode.signIn;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  bool _isUniversityEmail(String email) {
    return RegExp(
      r'^[a-zA-Z0-9]+@student\.[a-zA-Z0-9-]+\.edu\.pk$',
    ).hasMatch(email.trim());
  }

  void _setMode(_AuthMode mode) {
    if (_mode == mode) return;
    setState(() {
      _mode = mode;
      _errorMessage = null;
    });
  }

  void _showError(String message) {
    setState(() => _errorMessage = message);
  }

  String? _validateForm() {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty) {
      return AppStrings.emailRequired;
    }
    if (!_isUniversityEmail(email)) {
      return AppStrings.useUniversityEmail;
    }
    if (password.isEmpty) {
      return AppStrings.passwordRequired;
    }
    if (!_isSignInMode && password.length < 8) {
      return AppStrings.passwordMinLength;
    }
    if (!_isSignInMode && password != _confirmPasswordController.text) {
      return AppStrings.passwordsDoNotMatch;
    }
    return null;
  }

  String _authErrorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return AppStrings.accountAlreadyExistsSwitchToSignIn;
      case 'invalid-email':
        return AppStrings.invalidEmailFormat;
      case 'weak-password':
        return AppStrings.weakPassword;
      case 'operation-not-allowed':
        return AppStrings.signupNotEnabled;
      case 'user-not-found':
        return AppStrings.accountNotFound;
      case 'wrong-password':
      case 'invalid-credential':
        return AppStrings.accountExistsEnterPassword;
      default:
        return e.message ??
            (_isSignInMode
                ? AppStrings.signInFailedTryAgain
                : AppStrings.signupFailedTryAgain);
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

  Future<void> _signIn() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    try {
      final credential = await _authService.signIn(
        email: email,
        password: password,
      );

      final signedInUser = credential.user;
      if (signedInUser == null) {
        _showError(AppStrings.signInFailedTryAgain);
        return;
      }

      await signedInUser.reload();
      final refreshedUser = FirebaseAuth.instance.currentUser ?? signedInUser;

      if (!mounted) return;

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
      _showError(_authErrorMessage(e));
    } catch (_) {
      _showError(AppStrings.signInFailedTryAgain);
    }
  }

  Future<void> _signUp() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    try {
      await _authService.signUp(
        email: email,
        password: password,
      );

      await _authService.sendEmailVerification();

      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => EmailSentScreen(email: email),
        ),
      );
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        _setMode(_AuthMode.signIn);
        _showError(AppStrings.accountAlreadyExistsSwitchToSignIn);
        return;
      }
      _showError(_authErrorMessage(e));
    } catch (_) {
      _showError(AppStrings.signupFailedTryAgain);
    }
  }

  Future<void> _submitAuth() async {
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
      if (_isSignInMode) {
        await _signIn();
      } else {
        await _signUp();
      }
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

  Future<void> _showResetPasswordDialog() async {
    final emailController = TextEditingController(
      text: _emailController.text.trim(),
    );
    String? dialogError;
    bool isSending = false;

    Future<void> submitReset(StateSetter setDialogState) async {
      final email = emailController.text.trim();

      if (email.isEmpty) {
        setDialogState(() {
          dialogError = AppStrings.emailRequired;
        });
        return;
      }

      if (!_isUniversityEmail(email)) {
        setDialogState(() {
          dialogError = AppStrings.useUniversityEmail;
        });
        return;
      }

      setDialogState(() {
        dialogError = null;
        isSending = true;
      });

      try {
        await _authService.resetPassword(email: email);
        if (!mounted) return;
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(AppStrings.passwordResetEmailSent)),
        );
      } on FirebaseAuthException catch (e) {
        setDialogState(() {
          dialogError = _authErrorMessage(e);
          isSending = false;
        });
      } catch (_) {
        setDialogState(() {
          dialogError = AppStrings.passwordResetEmailFailed;
          isSending = false;
        });
      }
    }

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text(AppStrings.resetPasswordTitle),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(AppStrings.resetPasswordMessage),
                  const SizedBox(height: 16),
                  TextField(
                    controller: emailController,
                    keyboardType: TextInputType.emailAddress,
                    enabled: !isSending,
                    decoration: UiMetrics.inputDecoration(
                      hintText: AppStrings.universityEmailHint,
                    ),
                  ),
                  if (dialogError != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      dialogError!,
                      style: const TextStyle(color: Colors.red, fontSize: 12),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: isSending
                      ? null
                      : () => Navigator.of(dialogContext).pop(),
                  child: const Text(AppStrings.cancel),
                ),
                TextButton(
                  onPressed: isSending ? null : () => submitReset(setDialogState),
                  child: Text(
                    isSending ? AppStrings.sending : AppStrings.sendResetLink,
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    emailController.dispose();
  }

  Widget _buildSectionLabel(String text) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildModeSwitchLink() {
    final prompt = _isSignInMode
        ? "Don't have an account?"
        : 'Already have an account?';
    final action = _isSignInMode ? AppStrings.createAccount : AppStrings.signIn;
    final nextMode = _isSignInMode ? _AuthMode.signUp : _AuthMode.signIn;

    return Center(
      child: TextButton(
        onPressed: () => _setMode(nextMode),
        style: TextButton.styleFrom(
          padding: EdgeInsets.zero,
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: Text.rich(
          TextSpan(
            text: '$prompt ',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
            children: [
              TextSpan(
                text: action,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  decoration: TextDecoration.underline,
                  decorationThickness: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAuthHeader() {
    return Column(
      children: [
        const SizedBox(height: 24),
        const Center(child: BrandLockup(logoSize: 72)),
        const SizedBox(height: 18),
        Text(
          _isSignInMode ? AppStrings.welcomeBack : AppStrings.verifyCampusAccount,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          _isSignInMode ? AppStrings.signInSubtitle : AppStrings.signUpSubtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 14,
            height: 1.35,
          ),
        ),
      ],
    );
  }

  Widget _buildPasswordField({
    required TextEditingController controller,
    required String label,
    required String hintText,
    required bool obscureText,
    required VoidCallback onToggle,
    required bool enabled,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionLabel(label),
        const SizedBox(height: UiMetrics.labelSpacing),
        TextField(
          controller: controller,
          obscureText: obscureText,
          enabled: enabled,
          decoration: UiMetrics.inputDecoration(
            hintText: hintText,
            suffixIcon: IconButton(
              icon: Icon(
                obscureText ? Icons.visibility_off : Icons.visibility,
                color: AppColors.textSecondary,
              ),
              onPressed: onToggle,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildModeInfoBox() {
    final infoText = _isSignInMode
        ? AppStrings.signInInfoText
        : AppStrings.verificationInfoText;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.infoBox,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.inputBorder),
      ),
      child: Text(
        infoText,
        style: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 12,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _buildGoogleButton() {
    return SizedBox(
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
    );
  }

  Widget _buildAuthContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_errorMessage != null) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.red.shade100,
              borderRadius: BorderRadius.circular(12),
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
          const SizedBox(height: 16),
        ],
        LabeledTextField(
          label: AppStrings.universityEmail,
          hintText: AppStrings.universityEmailHint,
          controller: _emailController,
          enabled: !_isLoading,
          keyboardType: TextInputType.emailAddress,
        ),
        const SizedBox(height: 16),
        _buildPasswordField(
          controller: _passwordController,
          label: AppStrings.createPassword,
          hintText: AppStrings.createPassword,
          obscureText: _obscurePassword,
          onToggle: () {
            setState(() {
              _obscurePassword = !_obscurePassword;
            });
          },
          enabled: !_isLoading,
        ),
        if (!_isSignInMode) ...[
          const SizedBox(height: 12),
          _buildPasswordField(
            controller: _confirmPasswordController,
            label: AppStrings.confirmPassword,
            hintText: AppStrings.confirmPassword,
            obscureText: _obscureConfirmPassword,
            onToggle: () {
              setState(() {
                _obscureConfirmPassword = !_obscureConfirmPassword;
              });
            },
            enabled: !_isLoading,
          ),
        ],
        if (_isSignInMode) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _isLoading ? null : _showResetPasswordDialog,
              child: const Text(AppStrings.forgotPassword),
            ),
          ),
        ],
        const SizedBox(height: 10),
        _buildModeInfoBox(),
        const SizedBox(height: 10),
        PrimaryButton(
          label: _isLoading
              ? (_isSignInMode ? AppStrings.signingIn : AppStrings.creatingAccount)
              : (_isSignInMode ? AppStrings.signIn : AppStrings.createAccount),
          onPressed: _isLoading ? null : _submitAuth,
        ),
        const SizedBox(height: 14),
        const Row(
          children: [
            Expanded(child: Divider(color: AppColors.inputBorder, height: 1)),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                'or',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Expanded(child: Divider(color: AppColors.inputBorder, height: 1)),
          ],
        ),
        const SizedBox(height: 14),
        _buildGoogleButton(),
        const SizedBox(height: 14),
        _buildModeSwitchLink(),
        const SizedBox(height: 24),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final maxWidth = Responsive.maxContentWidth(context);

    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: AppColors.background,
      extendBodyBehindAppBar: false,
      appBar: CampusPageAppBar(
        title: _isSignInMode ? AppStrings.signIn : AppStrings.campusVerification,
        centerTitle: true,
        showBackButton: false,
        titleSpacing: 12,
        backgroundColor: AppColors.background,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Padding(
              padding: UiMetrics.pagePadding,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildAuthHeader(),
                    const SizedBox(height: 24),
                    _buildAuthContent(),
                    const SizedBox(height: 24),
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
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    AppStrings.verificationLinkSentTo.replaceFirst(
                      '{email}',
                      widget.email,
                    ),
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.infoBox,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.inputBorder),
                    ),
                    child: const Text(
                      AppStrings.verificationFooter,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        height: 1.4,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 24),
                  PrimaryButton(
                    label: _isChecking
                        ? AppStrings.checking
                        : AppStrings.iHaveVerified,
                    onPressed: _isChecking ? null : _checkVerification,
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: OutlinedButton(
                      onPressed: _isResending ? null : _resendEmail,
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.inputBorder),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        _isResending ? AppStrings.sending : AppStrings.resendEmail,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute(
                          builder: (_) => const AuthScreen(),
                        ),
                      );
                    },
                    child: const Text(AppStrings.signIn),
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
