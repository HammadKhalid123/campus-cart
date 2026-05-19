import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../constants/app_strings.dart';
import '../models/product_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/storage_service.dart';
import '../utils/app_colors.dart';
import '../utils/bottom_nav_helper.dart';
import '../utils/image_picker_util.dart';
import '../utils/responsive.dart';
import '../widgets/campus_bottom_nav_bar.dart';
import '../widgets/campus_page_app_bar.dart';
import '../widgets/section_label.dart';
import 'post_confirmation_screen.dart';

class SellDraftData {
  final String itemName;
  final String category;
  final String originalPrice;
  final String sellingPrice;
  final String condition;
  final String usagePeriod;
  final String description;
  final List<File> mediaFiles;

  const SellDraftData({
    required this.itemName,
    required this.category,
    required this.originalPrice,
    required this.sellingPrice,
    required this.condition,
    required this.usagePeriod,
    required this.description,
    required this.mediaFiles,
  });
}

class SellerInformationScreen extends StatefulWidget {
  final SellDraftData draft;

  const SellerInformationScreen({
    super.key,
    required this.draft,
  });

  @override
  State<SellerInformationScreen> createState() =>
      _SellerInformationScreenState();
}

class _SellerInformationScreenState extends State<SellerInformationScreen> {
  final _nameController = TextEditingController();
  final _hostelController = TextEditingController();
  final _whatsAppController = TextEditingController();

  final _authService = AuthService();
  final _firestoreService = FirestoreService();
  final _storageService = StorageService();

  final List<String> _courseOptions = [
    'BS Computer Science',
    'BS Software Engineering',
    'Electrical Engineering',
    'Civil Engineering',
    'Mechanical Engineering',
    'BBA',
    'Other',
  ];

  final List<String> _yearOptions = const [
    '1st Year',
    '2nd Year',
    '3rd Year',
    '4th Year',
    '5th Year',
  ];

  String? _selectedCourse;
  String? _selectedYear;
  String? _profileImageUrl;
  bool _showHostelField = true;
  bool _isPosting = false;
  bool _isUploadingAvatar = false;
  final int _selectedNavIndex = 1;

  @override
  void initState() {
    super.initState();
    _prefillFromProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _hostelController.dispose();
    _whatsAppController.dispose();
    super.dispose();
  }

  Future<void> _prefillFromProfile() async {
    final user = _authService.currentUser;
    if (user == null) return;

    if (user.displayName != null && user.displayName!.trim().isNotEmpty) {
      _nameController.text = user.displayName!.trim();
    }

    try {
      final profile = await _authService.getUserProfile(uid: user.uid);
      if (!mounted || profile == null) return;

      setState(() {
        if (_nameController.text.trim().isEmpty) {
          _nameController.text = profile.fullName;
        }
        _showHostelField = profile.accommodation != 'dayScholar';
        _hostelController.text =
            _showHostelField ? (profile.hostelName ?? '') : '';

        final profileCourse = profile.course.trim();
        if (profileCourse.isNotEmpty &&
            !_courseOptions.contains(profileCourse)) {
          _courseOptions.add(profileCourse);
        }
        _selectedCourse = profileCourse.isEmpty ? null : profileCourse;

        _selectedYear = _yearOptions.contains(profile.academicYear)
            ? profile.academicYear
            : null;
        _whatsAppController.text = profile.whatsappNumber?.trim() ?? '';
        _profileImageUrl = profile.profileImageUrl?.trim();
      });
    } catch (_) {
      // Keep fields empty when profile read fails.
    }
  }

  bool _validateSellerInfo() {
    if (_nameController.text.trim().isEmpty) {
      _showErrorSnackbar('Please enter your name');
      return false;
    }
    if (_showHostelField && _hostelController.text.trim().isEmpty) {
      _showErrorSnackbar('Please enter your hostel');
      return false;
    }
    if (_selectedCourse == null || _selectedCourse!.isEmpty) {
      _showErrorSnackbar('Please select your course');
      return false;
    }
    if (_selectedYear == null || _selectedYear!.isEmpty) {
      _showErrorSnackbar('Please select your year');
      return false;
    }
    if (_whatsAppController.text.trim().isEmpty) {
      _showErrorSnackbar('Please enter your WhatsApp number');
      return false;
    }
    if (!RegExp(r'^\+?[0-9]{10,15}$')
        .hasMatch(_whatsAppController.text.trim())) {
      _showErrorSnackbar('Please enter a valid WhatsApp number');
      return false;
    }
    return true;
  }

  Future<void> _changeProfileImage() async {
    if (_isUploadingAvatar) return;

    final user = _authService.currentUser;
    if (user == null) {
      _showErrorSnackbar('Please sign in again');
      return;
    }

    try {
      setState(() => _isUploadingAvatar = true);

      final picked = await ImagePickerUtil.pickImageFromGallery();
      if (picked == null) return;

      final isValid = await ImagePickerUtil.isValidImage(picked, maxSizeMB: 8);
      if (!isValid) {
        _showErrorSnackbar('Please select a valid image under 8MB');
        return;
      }

      final uploadedUrl = await _storageService.uploadImage(
        imageFile: picked,
        folder: 'campuscart/profiles',
        fileName: 'avatar_${user.uid}',
      );

      await _authService.updateUserProfile(
        uid: user.uid,
        updates: {'profileImageUrl': uploadedUrl},
      );

      await user.updatePhotoURL(uploadedUrl);

      if (!mounted) return;
      setState(() => _profileImageUrl = uploadedUrl);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile picture updated'),
          backgroundColor: AppColors.primary,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      _showErrorSnackbar('Failed to update profile picture: $e');
    } finally {
      if (mounted) {
        setState(() => _isUploadingAvatar = false);
      }
    }
  }

  Future<void> _postItem() async {
    if (!_validateSellerInfo()) return;

    setState(() => _isPosting = true);

    try {
      final uploadedUrls = await _storageService.uploadMediaFiles(
        mediaFiles: widget.draft.mediaFiles,
        folder: 'campuscart/products',
        baseFileName: 'product',
      );

      final currentUserId =
          FirebaseAuth.instance.currentUser?.uid ?? 'anonymous';

      if (currentUserId != 'anonymous') {
        await _authService.updateUserProfile(
          uid: currentUserId,
          updates: {
            'fullName': _nameController.text.trim(),
            'course': _selectedCourse,
            'academicYear': _selectedYear,
            'hostelName': _showHostelField ? _hostelController.text.trim() : null,
            'whatsappNumber': _whatsAppController.text.trim(),
          },
        );
        await FirebaseAuth.instance.currentUser
            ?.updateDisplayName(_nameController.text.trim());
      }

      final product = ProductModel(
        id: '',
        sellerId: currentUserId,
        title: widget.draft.itemName,
        description: widget.draft.description,
        category: widget.draft.category,
        listingType: ListingType.sell,
        price: double.tryParse(widget.draft.sellingPrice) ?? 0,
        condition: widget.draft.condition,
        imageUrls: uploadedUrls,
        createdAt: DateTime.now(),
        isAvailable: true,
        sellerInfo: {
          'userId': currentUserId,
          'name': _nameController.text.trim(),
          'hostel': _showHostelField ? _hostelController.text.trim() : null,
          'course': _selectedCourse,
          'year': _selectedYear,
          'whatsappNumber': _whatsAppController.text.trim(),
          'originalPrice': widget.draft.originalPrice,
          'usagePeriod': widget.draft.usagePeriod,
        },
      );

      await _firestoreService.addProduct(product: product);

      if (!mounted) return;

      final postedProduct = product.copyWith(
        createdAt: DateTime.now(),
      );

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PostConfirmationScreen(product: postedProduct),
        ),
      );
    } catch (e) {
      _showErrorSnackbar('Failed to post item: $e');
    } finally {
      if (mounted) {
        setState(() => _isPosting = false);
      }
    }
  }

  void _previewListing() {
    if (!_validateSellerInfo()) return;

    final screenContext = context;
    final sellerName = _nameController.text.trim();
    final sellerHostel = _hostelController.text.trim();
    final sellerCourse = _selectedCourse ?? '';
    final sellerYear = _selectedYear ?? '';
    final sellerPhone = _whatsAppController.text.trim();
    final usageText = widget.draft.usagePeriod.isEmpty
        ? AppStrings.notProvided
        : widget.draft.usagePeriod;
    final hasOriginalPrice = widget.draft.originalPrice.isNotEmpty;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Center(
                  child: SizedBox(
                    width: 44,
                    child: Divider(
                      thickness: 4,
                      color: AppColors.inputBorder,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Preview Listing',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.inputBorder),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (widget.draft.mediaFiles.isNotEmpty)
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Stack(
                              children: [
                                SizedBox(
                                  height: 180,
                                  width: double.infinity,
                                  child: Image.file(
                                    widget.draft.mediaFiles.first,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                if (_isVideoFile(widget.draft.mediaFiles.first))
                                  Positioned.fill(
                                    child: Container(
                                      color: Colors.black26,
                                      child: const Center(
                                        child: Icon(
                                          Icons.play_circle_fill,
                                          color: Colors.white,
                                          size: 48,
                                        ),
                                      ),
                                    ),
                                  ),
                                Positioned(
                                  top: 10,
                                  right: 10,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.surface,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      '${widget.draft.mediaFiles.length} media',
                                      style: const TextStyle(
                                        color: AppColors.textPrimary,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (widget.draft.mediaFiles.length > 1)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: SizedBox(
                              height: 56,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: widget.draft.mediaFiles.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(width: 8),
                                itemBuilder: (context, index) {
                                  final file = widget.draft.mediaFiles[index];
                                  return ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Stack(
                                      children: [
                                        SizedBox(
                                          width: 56,
                                          height: 56,
                                          child: Image.file(file,
                                              fit: BoxFit.cover),
                                        ),
                                        if (_isVideoFile(file))
                                          Positioned.fill(
                                            child: Container(
                                              color: Colors.black38,
                                              child: const Icon(
                                                Icons.play_arrow,
                                                color: Colors.white,
                                                size: 18,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        const SizedBox(height: 12),
                        Text(
                          widget.draft.itemName,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            _PreviewBadge(label: widget.draft.category),
                            _PreviewBadge(label: widget.draft.condition),
                            _PreviewBadge(label: usageText),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Text(
                              'Rs. ${widget.draft.sellingPrice}',
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (hasOriginalPrice)
                              Padding(
                                padding: const EdgeInsets.only(left: 10),
                                child: Text(
                                  'Rs. ${widget.draft.originalPrice}',
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    decoration: TextDecoration.lineThrough,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Description',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.draft.description,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Divider(height: 1, color: AppColors.inputBorder),
                        const SizedBox(height: 12),
                        const Text(
                          'Seller Information',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        _SellerInfoLine(label: 'Name', value: sellerName),
                        if (_showHostelField)
                          _SellerInfoLine(label: 'Hostel', value: sellerHostel),
                        _SellerInfoLine(label: 'Course', value: sellerCourse),
                        _SellerInfoLine(label: 'Year', value: sellerYear),
                        _SellerInfoLine(label: 'Phone', value: sellerPhone),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                          Navigator.of(screenContext).pop('edit');
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(color: AppColors.primary),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            AppStrings.editProduct,
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Looks Good',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  bool _isVideoFile(File file) {
    final path = file.path.toLowerCase();
    return path.endsWith('.mp4') ||
        path.endsWith('.mov') ||
        path.endsWith('.m4v') ||
        path.endsWith('.avi') ||
        path.endsWith('.mkv') ||
        path.endsWith('.webm');
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final maxWidth = Responsive.maxContentWidth(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const CampusPageAppBar(title: AppStrings.sell),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionLabel(
                    text: AppStrings.sellerInformation,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: Stack(
                      children: [
                        CircleAvatar(
                          radius: 32,
                          backgroundColor: AppColors.infoBox,
                          backgroundImage: (_profileImageUrl ?? '').isNotEmpty
                              ? NetworkImage(_profileImageUrl!)
                              : null,
                          child: (_profileImageUrl ?? '').isNotEmpty
                              ? null
                              : const Icon(
                                  Icons.person,
                                  size: 36,
                                  color: AppColors.textPrimary,
                                ),
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: InkWell(
                            onTap: _isUploadingAvatar ? null : _changeProfileImage,
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: _isUploadingAvatar
                                  ? const SizedBox(
                                      width: 12,
                                      height: 12,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 1.8,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                          Colors.white,
                                        ),
                                      ),
                                    )
                                  : const Icon(
                                      Icons.edit,
                                      size: 12,
                                      color: Colors.white,
                                    ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  const SectionLabel(text: 'Name'),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      hintText: AppStrings.enterYourName,
                      filled: true,
                      fillColor: AppColors.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(12)),
                        borderSide: BorderSide(color: AppColors.inputBorder),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(12)),
                        borderSide: BorderSide(color: AppColors.inputBorder),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (_showHostelField) ...[
                    const SectionLabel(text: 'Hostel'),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _hostelController,
                      decoration: const InputDecoration(
                        hintText: AppStrings.enterYourHostel,
                        filled: true,
                        fillColor: AppColors.surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(12)),
                          borderSide: BorderSide(color: AppColors.inputBorder),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(12)),
                          borderSide: BorderSide(color: AppColors.inputBorder),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final isNarrow = constraints.maxWidth < 360;

                      final courseField = Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SectionLabel(text: AppStrings.course),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            initialValue: _selectedCourse,
                            decoration: const InputDecoration(
                              hintText: AppStrings.selectCourse,
                              filled: true,
                              fillColor: AppColors.surface,
                              border: OutlineInputBorder(
                                borderRadius:
                                    BorderRadius.all(Radius.circular(12)),
                                borderSide:
                                    BorderSide(color: AppColors.inputBorder),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius:
                                    BorderRadius.all(Radius.circular(12)),
                                borderSide:
                                    BorderSide(color: AppColors.inputBorder),
                              ),
                            ),
                            items: _courseOptions
                                .map((course) => DropdownMenuItem<String>(
                                      value: course,
                                      child: Text(
                                        course,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ))
                                .toList(),
                            onChanged: (value) {
                              setState(() => _selectedCourse = value);
                            },
                          ),
                        ],
                      );

                      final yearField = Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SectionLabel(text: AppStrings.academicYear),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            initialValue: _selectedYear,
                            decoration: const InputDecoration(
                              hintText: AppStrings.selectYear,
                              filled: true,
                              fillColor: AppColors.surface,
                              border: OutlineInputBorder(
                                borderRadius:
                                    BorderRadius.all(Radius.circular(12)),
                                borderSide:
                                    BorderSide(color: AppColors.inputBorder),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius:
                                    BorderRadius.all(Radius.circular(12)),
                                borderSide:
                                    BorderSide(color: AppColors.inputBorder),
                              ),
                            ),
                            items: _yearOptions
                                .map((year) => DropdownMenuItem<String>(
                                      value: year,
                                      child: Text(year),
                                    ))
                                .toList(),
                            onChanged: (value) {
                              setState(() => _selectedYear = value);
                            },
                          ),
                        ],
                      );

                      if (isNarrow) {
                        return Column(
                          children: [
                            courseField,
                            const SizedBox(height: 12),
                            yearField,
                          ],
                        );
                      }

                      return Row(
                        children: [
                          Expanded(child: courseField),
                          const SizedBox(width: 12),
                          Expanded(child: yearField),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 14),
                  const SectionLabel(text: AppStrings.whatsappNumber),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _whatsAppController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      hintText: AppStrings.enterWhatsappHint,
                      filled: true,
                      fillColor: AppColors.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(12)),
                        borderSide: BorderSide(color: AppColors.inputBorder),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(12)),
                        borderSide: BorderSide(color: AppColors.inputBorder),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.infoBox,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.inputBorder),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.info_outline,
                            size: 18, color: AppColors.textSecondary),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Your information helps buyers connect with you easily. Details are visible only within your campus.',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _isPosting ? null : _postItem,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                          child: _isPosting
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white,
                                    ),
                                  ),
                                )
                              : const FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    AppStrings.postItem,
                                    style:
                                        TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _isPosting ? null : _previewListing,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                          child: const FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              AppStrings.previewListing,
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: CampusBottomNavBar(
        currentIndex: _selectedNavIndex,
        onTap: (index) => BottomNavHelper.handleTap(
          context,
          index,
          currentIndex: _selectedNavIndex,
        ),
      ),
    );
  }
}

class _PreviewBadge extends StatelessWidget {
  final String label;

  const _PreviewBadge({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.infoBox,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.inputBorder),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _SellerInfoLine extends StatelessWidget {
  final String label;
  final String value;

  const _SellerInfoLine({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          SizedBox(
            width: 68,
            child: Text(
              '$label:',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
