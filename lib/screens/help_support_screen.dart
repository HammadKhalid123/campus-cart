import 'package:flutter/material.dart';

import '../constants/app_strings.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../utils/app_colors.dart';
import '../utils/responsive.dart';
import '../utils/ui_metrics.dart';
import '../widgets/campus_page_app_bar.dart';
import '../widgets/section_label.dart';

class HelpSupportScreen extends StatefulWidget {
  const HelpSupportScreen({super.key});

  @override
  State<HelpSupportScreen> createState() => _HelpSupportScreenState();
}

class _HelpSupportScreenState extends State<HelpSupportScreen> {
  final _subjectController = TextEditingController();
  final _messageController = TextEditingController();

  final _authService = AuthService();
  final _firestoreService = FirestoreService();

  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _subjectController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  String? _validate() {
    final subject = _subjectController.text.trim();
    final message = _messageController.text.trim();

    if (subject.isEmpty) {
      return 'Subject is required';
    }
    if (subject.length < 4) {
      return 'Subject must be at least 4 characters';
    }
    if (message.isEmpty) {
      return 'Please describe your issue';
    }
    if (message.length < 10) {
      return 'Message should be at least 10 characters';
    }

    return null;
  }

  Future<void> _submit() async {
    final validation = _validate();
    if (validation != null) {
      setState(() => _errorMessage = validation);
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final currentUser = _authService.currentUser;
      if (currentUser == null) {
        throw Exception('Please sign in again to submit support request');
      }

      await _firestoreService.submitSupportRequest(
        userId: currentUser.uid,
        userEmail: currentUser.email ?? '',
        subject: _subjectController.text.trim(),
        message: _messageController.text.trim(),
      );

      if (!mounted) return;

      _subjectController.clear();
      _messageController.clear();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Support request submitted successfully'),
          backgroundColor: AppColors.primary,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceAll('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxWidth = Responsive.maxContentWidth(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const CampusPageAppBar(title: AppStrings.helpAndSupport),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: ListView(
              padding: UiMetrics.pagePadding,
              children: [
                _faqCard(
                  title: 'How do I post an item?',
                  subtitle:
                      'Go to Sell tab, fill item details, add images, and publish.',
                ),
                _faqCard(
                  title: 'How can I edit my profile?',
                  subtitle:
                      'Open side drawer from Home and select Edit Profile.',
                ),
                _faqCard(
                  title: 'Why is my item not visible?',
                  subtitle:
                      'Only available listings are shown publicly. Check listing status.',
                ),
                const SizedBox(height: 14),
                const SectionLabel(
                  text: AppStrings.contactSupport,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
                const SizedBox(height: 10),
                if (_errorMessage != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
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
                TextField(
                  controller: _subjectController,
                  enabled: !_isSubmitting,
                  decoration: _inputDecoration(AppStrings.subject),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _messageController,
                  enabled: !_isSubmitting,
                  minLines: 5,
                  maxLines: 7,
                  decoration: _inputDecoration(AppStrings.issueDetailHint),
                ),
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: _isSubmitting ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.onPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: const RoundedRectangleBorder(
                      borderRadius: UiMetrics.smallBorderRadius,
                    ),
                  ),
                  child: Text(
                    _isSubmitting
                        ? AppStrings.submitting
                        : AppStrings.submitRequest,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _faqCard({required String title, required String subtitle}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: UiMetrics.smallBorderRadius,
        border: Border.all(color: AppColors.inputBorder),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        leading: const Icon(Icons.help_outline, color: AppColors.textSecondary),
        title: Text(
          title,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return UiMetrics.inputDecoration(hintText: hint);
  }
}
