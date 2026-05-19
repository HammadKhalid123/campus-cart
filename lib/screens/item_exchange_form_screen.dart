import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/product_model.dart';
import '../models/user_model.dart';
import '../services/ai_description_service.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/storage_service.dart';
import '../utils/app_colors.dart';
import '../utils/app_constants.dart';
import '../utils/responsive.dart';
import '../widgets/media_upload_panel.dart';
import '../widgets/campus_page_app_bar.dart';
import '../widgets/section_label.dart';
import '../widgets/write_through_ai_button.dart';

class ItemExchangeFormScreen extends StatefulWidget {
  final bool embeddedInParent;
  final VoidCallback? onPosted;

  const ItemExchangeFormScreen({
    super.key,
    this.embeddedInParent = false,
    this.onPosted,
  });

  @override
  State<ItemExchangeFormScreen> createState() => _ItemExchangeFormScreenState();
}

class _ItemExchangeFormScreenState extends State<ItemExchangeFormScreen> {
  final _authService = AuthService();
  final _firestoreService = FirestoreService();
  final _storageService = StorageService();
  final _aiDescriptionService = AiDescriptionService();
  final _formKey = GlobalKey<FormState>();

  final _itemNameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _messageController = TextEditingController();
  final _imagePicker = ImagePicker();

  List<XFile> _selectedImages = [];
  XFile? _selectedVideo;
  final String _selectedCategory = 'Electronics';
  final String _selectedCondition = 'Like New';
  String _selectedWantedItem = 'Books';

  bool _isSubmitting = false;
  bool _isGeneratingAiDescription = false;

  UserModel? _userProfile;

  static const _wantedItems = [
    'Books',
    'Electronics',
    'Furniture',
    'Clothing',
    'Sports',
    'Accessories',
    'Kitchen',
    'Other'
  ];

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  @override
  void dispose() {
    _itemNameController.dispose();
    _descriptionController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _loadUserProfile() async {
    final uid = _authService.currentUser?.uid;
    if (uid == null) return;

    try {
      final profile = await _authService.getUserProfile(uid: uid);
      if (!mounted) return;
      setState(() => _userProfile = profile);
    } catch (_) {
      if (!mounted) return;
    }
  }

  Future<void> _pickImages() async {
    try {
      final remaining = AppConstants.maxProductImages - _selectedImages.length;
      if (remaining <= 0) return;

      final images = await _imagePicker.pickMultiImage(
        imageQuality: 85,
        limit: remaining,
      );

      if (images.isNotEmpty && mounted) {
        setState(() => _selectedImages.addAll(images));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error picking images: $e')),
      );
    }
  }

  Future<void> _pickImageFromCamera() async {
    try {
      if (_selectedImages.length >= AppConstants.maxProductImages) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Maximum ${AppConstants.maxProductImages} photos allowed',
            ),
          ),
        );
        return;
      }

      final image = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );

      if (image != null && mounted) {
        setState(() => _selectedImages.add(image));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error capturing image: $e')),
      );
    }
  }

  Future<void> _pickVideoFromGallery() async {
    try {
      if (_selectedVideo != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Maximum ${AppConstants.maxProductVideos} video allowed',
            ),
          ),
        );
        return;
      }

      final pickedVideo = await _imagePicker.pickVideo(
        source: ImageSource.gallery,
      );

      if (pickedVideo != null && mounted) {
        setState(() => _selectedVideo = pickedVideo);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error picking video: $e')),
      );
    }
  }

  Future<void> _pickVideoFromCamera() async {
    try {
      if (_selectedVideo != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Maximum ${AppConstants.maxProductVideos} video allowed',
            ),
          ),
        );
        return;
      }

      final pickedVideo = await _imagePicker.pickVideo(
        source: ImageSource.camera,
      );

      if (pickedVideo != null && mounted) {
        setState(() => _selectedVideo = pickedVideo);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error capturing video: $e')),
      );
    }
  }

  void _removeVideo() {
    setState(() => _selectedVideo = null);
  }

  Future<void> _showMediaPickerOptions() async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Pick Photos'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImages();
                },
              ),
              ListTile(
                leading: const Icon(Icons.video_library_outlined),
                title: const Text('Pick Video'),
                onTap: () {
                  Navigator.pop(context);
                  _pickVideoFromGallery();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showCameraPickerOptions() async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: const Text('Capture Photo'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImageFromCamera();
                },
              ),
              ListTile(
                leading: const Icon(Icons.videocam_outlined),
                title: const Text('Capture Video'),
                onTap: () {
                  Navigator.pop(context);
                  _pickVideoFromCamera();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _removeImage(int index) {
    setState(() => _selectedImages.removeAt(index));
  }

  Future<void> _generateAIDescription() async {
    if (_isGeneratingAiDescription) return;

    if (_selectedImages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add at least one image for AI description')),
      );
      return;
    }

    setState(() => _isGeneratingAiDescription = true);

    try {
      final firstImage = _selectedImages.first;
      final imageBytes = await firstImage.readAsBytes();
      final generated = await _aiDescriptionService.generateDescription(
        imageBytes: imageBytes,
        mimeType: _aiDescriptionService.inferMimeTypeFromPath(firstImage.path),
        listingType: 'exchange',
        itemName: _itemNameController.text.trim().isEmpty
            ? 'Exchange item'
            : _itemNameController.text.trim(),
        category: _selectedCategory,
        condition: _selectedCondition,
        exchangeWantedItem: _selectedWantedItem,
        userNotes: _descriptionController.text.trim(),
      );

      if (!mounted) return;
      setState(() {
        _descriptionController.text = generated;
        _descriptionController.selection = TextSelection.collapsed(
          offset: generated.length,
        );
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('AI description generated successfully'),
          backgroundColor: AppColors.primary,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceAll('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isGeneratingAiDescription = false);
      }
    }
  }

  Future<void> _submitForm() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (_selectedImages.isEmpty && _selectedVideo == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add at least one photo or video')),
      );
      return;
    }

    final userId = _authService.currentUser?.uid;
    if (userId == null || _userProfile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please login to create an exchange offer')),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final mediaFiles = <File>[
        ..._selectedImages.map((file) => File(file.path)),
        if (_selectedVideo != null) File(_selectedVideo!.path),
      ];

      final imageUrls = await _storageService.uploadMediaFiles(
        mediaFiles: mediaFiles,
        folder: AppConstants.productImagesPath,
        baseFileName: 'exchange_$userId',
      );

      final product = ProductModel(
        id: '', // Will be set by Firestore
        sellerId: userId,
        title: _itemNameController.text.trim(),
        description: _descriptionController.text.trim(),
        category: _selectedCategory,
        listingType: ListingType.exchange,
        condition: _selectedCondition,
        imageUrls: imageUrls,
        createdAt: DateTime.now(),
        isAvailable: true,
        sellerInfo: {
          'name': _userProfile!.fullName,
          'hostel': _userProfile!.hostelName,
          'year': _userProfile!.academicYear,
        },
        exchangeWantedItem: _selectedWantedItem,
      );

      await _firestoreService.addProduct(product: product);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Exchange offer posted successfully!')),
      );

      if (widget.onPosted != null) {
        widget.onPosted!();
      }

      if (!widget.embeddedInParent) {
        await Future.delayed(const Duration(seconds: 1));
        if (!mounted) return;
        Navigator.of(context).pop(true);
      } else {
        setState(() {
          _isSubmitting = false;
          _itemNameController.clear();
          _descriptionController.clear();
          _messageController.clear();
          _selectedImages = [];
          _selectedVideo = null;
          _selectedWantedItem = _wantedItems.first;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content:
                Text('Error: ${e.toString().replaceAll('Exception: ', '')}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxWidth = Responsive.maxContentWidth(context);
    final content = _buildFormContent();

    if (widget.embeddedInParent) {
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
        child: Form(
          key: _formKey,
          child: content,
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const CampusPageAppBar(
        title: 'Exchange',
        showNotificationAction: true,
        trailingActions: [SizedBox(width: 4)],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
              child: Form(
                key: _formKey,
                child: content,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFormContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'What you Offer',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Item Name',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: _itemNameController,
          decoration: _inputDecoration('Enter item name'),
          validator: (value) {
            if ((value ?? '').trim().isEmpty) {
              return 'Item name is required';
            }
            return null;
          },
        ),
        const SizedBox(height: 14),
        const Text(
          'Item Photos',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        MediaUploadPanel(
          imagePaths: _selectedImages.map((file) => file.path).toList(),
          onGalleryTap: _showMediaPickerOptions,
          onCameraTap: _showCameraPickerOptions,
          onRemoveImage: _removeImage,
          isBusy: _isSubmitting,
          imageCounterText: _selectedImages.isNotEmpty
              ? '${_selectedImages.length}/${AppConstants.maxProductImages} images selected'
              : null,
          hasVideo: _selectedVideo != null,
          onRemoveVideo: _selectedVideo != null ? _removeVideo : null,
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const SectionLabel(text: 'Description'),
            WriteThroughAiButton(
              onPressed: _generateAIDescription,
              isLoading: _isGeneratingAiDescription,
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _descriptionController,
          decoration: _inputDecoration('Describe your item...'),
          maxLines: 4,
          validator: (value) {
            if ((value ?? '').trim().isEmpty) {
              return 'Description is required';
            }
            return null;
          },
        ),
        const SizedBox(height: 18),
        const Text(
          'What you Need',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _selectedWantedItem,
          decoration: _inputDecoration('Select what you\'re looking for'),
          items: _wantedItems
              .map((item) => DropdownMenuItem(value: item, child: Text(item)))
              .toList(),
          onChanged: (value) {
            if (value != null) {
              setState(() => _selectedWantedItem = value);
            }
          },
        ),
        const SizedBox(height: 14),
        const Text(
          'Message (Optional)',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: _messageController,
          decoration: _inputDecoration('Add a personal message...'),
          maxLines: 3,
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _isSubmitting ? null : _submitForm,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.onPrimary,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: _isSubmitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text(
                    'Submit Offer',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
          ),
        ),
      ],
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.inputBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.inputBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFF8CC3CF), width: 1.4),
      ),
    );
  }
}
