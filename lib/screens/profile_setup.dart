import 'package:flutter/material.dart';
import '../utils/app_colors.dart';
import '../utils/responsive.dart';
import '../utils/ui_metrics.dart';
import '../widgets/labeled_text_field.dart';
import '../widgets/primary_button.dart';
import '../services/auth_service.dart';
import '../models/user_model.dart';
import 'home_screen.dart';

enum Accommodation {
  hostel,
  pgApartment,
  dayScholar,
}

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _fullNameController = TextEditingController();
  final _courseController = TextEditingController();
  final _hostelNameController = TextEditingController();
  final _whatsAppNumberController = TextEditingController();
  final _authService = AuthService();

  String? _selectedYear;
  Accommodation? _accommodation;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _fullNameController.dispose();
    _courseController.dispose();
    _hostelNameController.dispose();
    _whatsAppNumberController.dispose();
    super.dispose();
  }

  String? _validateForm() {
    if (_fullNameController.text.trim().isEmpty) {
      return 'Full name is required';
    }
    if (_courseController.text.trim().isEmpty) {
      return 'Course is required';
    }
    final whatsAppNumber = _whatsAppNumberController.text.trim();
    if (whatsAppNumber.isEmpty) {
      return 'WhatsApp number is required';
    }
    if (!RegExp(r'^\+?[0-9]{10,15}$').hasMatch(whatsAppNumber)) {
      return 'Enter a valid WhatsApp number';
    }
    if (_selectedYear == null) {
      return 'Please select your academic year';
    }
    if (_accommodation == null) {
      return 'Please select your accommodation type';
    }
    if (_accommodation == Accommodation.hostel &&
        _hostelNameController.text.trim().isEmpty) {
      return 'Please enter your hostel name';
    }
    return null;
  }

  Future<void> _saveProfile() async {
    final error = _validateForm();
    if (error != null) {
      setState(() => _errorMessage = error);
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final currentUser = _authService.currentUser;
      if (currentUser == null) {
        throw Exception('User not authenticated');
      }

      final userModel = UserModel(
        uid: currentUser.uid,
        email: currentUser.email ?? '',
        fullName: _fullNameController.text.trim(),
        course: _courseController.text.trim(),
        academicYear: _selectedYear ?? '',
        accommodation: _accommodation.toString().split('.').last,
        hostelName: _accommodation == Accommodation.hostel
            ? _hostelNameController.text.trim()
            : null,
        whatsappNumber: _whatsAppNumberController.text.trim(),
        profileImageUrl: null,
        createdAt: DateTime.now(),
        isVerified: false,
      );

      await _authService.saveUserProfile(user: userModel);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile saved successfully!'),
            backgroundColor: AppColors.primary,
          ),
        );

        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      }
    } catch (e) {
      setState(
          () => _errorMessage = e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  InputDecoration _inputDecoration({required String hintText}) {
    return UiMetrics.inputDecoration(hintText: hintText);
  }

  @override
  Widget build(BuildContext context) {
    final maxWidth = Responsive.maxContentWidth(context);

    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.foreground),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text(
          'Profile Setup',
          style: TextStyle(
            color: AppColors.foreground,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxWidth),
                child: SizedBox(
                  width: double.infinity,
                  height: constraints.maxHeight,
                  child: Padding(
                  padding: UiMetrics.pagePadding,
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const SizedBox(height: 4),
                          const CircleAvatar(
                            radius: 32,
                            backgroundColor: AppColors.primary,
                            child: Icon(Icons.person,
                                size: 30, color: AppColors.onPrimary),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Tell us about yourself!',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Help us personalize your experience',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 16),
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
                          LabeledTextField(
                            label: 'Full Name',
                            hintText: 'Enter your full name',
                            controller: _fullNameController,
                            enabled: !_isLoading,
                          ),
                          const SizedBox(height: 12),
                          LabeledTextField(
                            label: 'Course',
                            hintText: 'e.g., B.Des, BCS, MBA',
                            controller: _courseController,
                            enabled: !_isLoading,
                          ),
                          const SizedBox(height: 12),
                          LabeledTextField(
                            label: 'WhatsApp Number',
                            hintText: 'Enter your WhatsApp Number',
                            controller: _whatsAppNumberController,
                            keyboardType: TextInputType.phone,
                            enabled: !_isLoading,
                          ),
                          const SizedBox(height: 12),
                          const Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'Year',
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<String>(
                            initialValue: _selectedYear, // ✅ FIXED
                            icon: const Icon(Icons.keyboard_arrow_down),
                            decoration: _inputDecoration(
                              hintText: 'Select your year',
                            ),
                            items: const [
                              DropdownMenuItem(
                                  value: '1st Year', child: Text('1st Year')),
                              DropdownMenuItem(
                                  value: '2nd Year', child: Text('2nd Year')),
                              DropdownMenuItem(
                                  value: '3rd Year', child: Text('3rd Year')),
                              DropdownMenuItem(
                                  value: '4th Year', child: Text('4th Year')),
                            ],
                            onChanged: _isLoading
                                ? null
                                : (value) {
                                    setState(() {
                                      _selectedYear = value;
                                    });
                                  },
                          ),
                          const SizedBox(height: 12),
                          const Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'Accommodation',
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          AbsorbPointer(
                            absorbing: _isLoading,
                            child: RadioGroup<Accommodation>(
                              groupValue: _accommodation,
                              onChanged: (value) {
                                setState(() => _accommodation = value);
                              },
                              child: const Column(
                                children: [
                                  RadioListTile<Accommodation>(
                                    value: Accommodation.hostel,
                                    dense: true,
                                    contentPadding: EdgeInsets.zero,
                                    visualDensity: VisualDensity.compact,
                                    title: Text('Hostel'),
                                  ),
                                  RadioListTile<Accommodation>(
                                    value: Accommodation.pgApartment,
                                    dense: true,
                                    contentPadding: EdgeInsets.zero,
                                    visualDensity: VisualDensity.compact,
                                    title: Text('PG/Apartment'),
                                  ),
                                  RadioListTile<Accommodation>(
                                    value: Accommodation.dayScholar,
                                    dense: true,
                                    contentPadding: EdgeInsets.zero,
                                    visualDensity: VisualDensity.compact,
                                    title: Text('Day Scholar'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (_accommodation == Accommodation.hostel) ...[
                            const SizedBox(height: 12),
                            LabeledTextField(
                              label: 'Hostel Name',
                              hintText: 'e.g., Block A, Hostel 1',
                              controller: _hostelNameController,
                              enabled: !_isLoading,
                            ),
                          ],
                          const SizedBox(height: 24),
                          PrimaryButton(
                            label: _isLoading ? 'Saving...' : 'Save Profile',
                            onPressed: _isLoading ? null : _saveProfile,
                          ),
                          const SizedBox(height: 12),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
