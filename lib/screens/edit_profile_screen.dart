import 'package:flutter/material.dart';

import '../constants/app_strings.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../utils/app_colors.dart';
import '../utils/bottom_nav_helper.dart';
import '../utils/responsive.dart';
import '../utils/ui_metrics.dart';
import '../widgets/campus_bottom_nav_bar.dart';
import '../widgets/campus_page_app_bar.dart';
import '../widgets/section_label.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _authService = AuthService();

  final _fullNameController = TextEditingController();
  final _courseController = TextEditingController();
  final _hostelNameController = TextEditingController();
  final _whatsAppNumberController = TextEditingController();

  String? _selectedYear;
  String? _selectedAccommodation;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _errorMessage;

  static const _yearOptions = [
    '1st Year',
    '2nd Year',
    '3rd Year',
    '4th Year',
  ];

  static const _accommodationOptions = [
    'hostel',
    'pgApartment',
    'dayScholar',
  ];

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _courseController.dispose();
    _hostelNameController.dispose();
    _whatsAppNumberController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final currentUser = _authService.currentUser;
      if (currentUser == null) {
        throw Exception('Please sign in again');
      }

      final profile = await _authService.getUserProfile(uid: currentUser.uid);
      if (!mounted) return;

      if (profile == null) {
        throw Exception('Profile not found');
      }

      _bindProfile(profile);
      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  void _bindProfile(UserModel profile) {
    _fullNameController.text = profile.fullName;
    _courseController.text = profile.course;
    _whatsAppNumberController.text = profile.whatsappNumber ?? '';
    _selectedYear = profile.academicYear;
    _selectedAccommodation = profile.accommodation;
    _hostelNameController.text = profile.hostelName ?? '';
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
    if (_selectedAccommodation == null) {
      return 'Please select your accommodation type';
    }
    if (_selectedAccommodation == 'hostel' &&
        _hostelNameController.text.trim().isEmpty) {
      return 'Hostel name is required for hostel students';
    }
    return null;
  }

  Future<void> _saveProfile() async {
    final validation = _validateForm();
    if (validation != null) {
      setState(() => _errorMessage = validation);
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final currentUser = _authService.currentUser;
      if (currentUser == null) {
        throw Exception('Please sign in again');
      }

      await _authService.updateUserProfile(
        uid: currentUser.uid,
        updates: {
          'fullName': _fullNameController.text.trim(),
          'course': _courseController.text.trim(),
          'whatsappNumber': _whatsAppNumberController.text.trim(),
          'academicYear': _selectedYear,
          'accommodation': _selectedAccommodation,
          'hostelName': _selectedAccommodation == 'hostel'
              ? _hostelNameController.text.trim()
              : null,
        },
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile updated successfully'),
          backgroundColor: AppColors.primary,
        ),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceAll('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  String _accommodationLabel(String value) {
    switch (value) {
      case 'hostel':
        return 'Hostel';
      case 'pgApartment':
        return 'PG / Apartment';
      case 'dayScholar':
        return 'Day Scholar';
      default:
        return value;
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxWidth = Responsive.maxContentWidth(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const CampusPageAppBar(title: AppStrings.editProfile),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: _buildBody(),
          ),
        ),
      ),
      bottomNavigationBar: CampusBottomNavBar(
        currentIndex: 3,
        onTap: (index) => BottomNavHelper.handleTap(
          context,
          index,
          currentIndex: 3,
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return ListView(
      padding: UiMetrics.pagePadding,
      children: [
        if (_errorMessage != null)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.red.shade100,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.red.shade200),
            ),
            child: Text(
              _errorMessage!,
              style: const TextStyle(color: Colors.red),
            ),
          ),
        _label(AppStrings.fullName),
        const SizedBox(height: 8),
        TextField(
          controller: _fullNameController,
          enabled: !_isSaving,
          decoration: _inputDecoration(AppStrings.enterYourFullName),
        ),
        const SizedBox(height: UiMetrics.itemSpacing),
        _label(AppStrings.course),
        const SizedBox(height: 8),
        TextField(
          controller: _courseController,
          enabled: !_isSaving,
          decoration: _inputDecoration(AppStrings.enterCourseHint),
        ),
        const SizedBox(height: UiMetrics.itemSpacing),
        _label(AppStrings.whatsappNumber),
        const SizedBox(height: 8),
        TextField(
          controller: _whatsAppNumberController,
          enabled: !_isSaving,
          keyboardType: TextInputType.phone,
          decoration: _inputDecoration(AppStrings.enterWhatsappHint),
        ),
        const SizedBox(height: UiMetrics.itemSpacing),
        _label(AppStrings.academicYear),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: _selectedYear,
          decoration: _inputDecoration(AppStrings.selectYear),
          items: _yearOptions
              .map(
                (year) => DropdownMenuItem<String>(
                  value: year,
                  child: Text(year),
                ),
              )
              .toList(),
          onChanged: _isSaving
              ? null
              : (value) {
                  setState(() => _selectedYear = value);
                },
        ),
        const SizedBox(height: UiMetrics.itemSpacing),
        _label(AppStrings.accommodation),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: _selectedAccommodation,
          decoration: _inputDecoration(AppStrings.selectAccommodation),
          items: _accommodationOptions
              .map(
                (type) => DropdownMenuItem<String>(
                  value: type,
                  child: Text(_accommodationLabel(type)),
                ),
              )
              .toList(),
          onChanged: _isSaving
              ? null
              : (value) {
                  setState(() => _selectedAccommodation = value);
                },
        ),
        if (_selectedAccommodation == 'hostel') ...[
          const SizedBox(height: UiMetrics.itemSpacing),
          _label(AppStrings.hostelName),
          const SizedBox(height: 8),
          TextField(
            controller: _hostelNameController,
            enabled: !_isSaving,
            decoration: _inputDecoration(AppStrings.enterYourHostel),
          ),
        ],
        const SizedBox(height: 22),
        ElevatedButton(
          onPressed: _isSaving ? null : _saveProfile,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.onPrimary,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: const RoundedRectangleBorder(
              borderRadius: UiMetrics.smallBorderRadius,
            ),
          ),
          child: Text(_isSaving ? AppStrings.saving : AppStrings.saveChanges),
        ),
      ],
    );
  }

  Widget _label(String text) {
    return SectionLabel(text: text, fontWeight: FontWeight.w700);
  }

  InputDecoration _inputDecoration(String hint) {
    return UiMetrics.inputDecoration(hintText: hint);
  }
}
