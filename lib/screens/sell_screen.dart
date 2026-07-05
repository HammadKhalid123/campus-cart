import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/ai_description_service.dart';
import '../services/permission_service.dart';
import '../constants/app_strings.dart';
import '../utils/app_colors.dart';
import '../utils/app_constants.dart';
import '../utils/bottom_nav_helper.dart';
import '../utils/responsive.dart';
import '../utils/ui_metrics.dart';
import '../widgets/campus_bottom_nav_bar.dart';
import '../widgets/campus_page_app_bar.dart';
import '../widgets/category_selector_field.dart';
import '../widgets/media_upload_panel.dart';
import '../widgets/section_label.dart';
import '../widgets/write_through_ai_button.dart';
import 'seller_information_screen.dart';

class SellScreen extends StatefulWidget {
  const SellScreen({super.key});

  @override
  State<SellScreen> createState() => _SellScreenState();
}

class _SellScreenState extends State<SellScreen> {
  final _formKey = GlobalKey<FormState>();
  final _scrollController = ScrollController();

  // Form controllers
  final _itemNameController = TextEditingController();
  final _originalPriceController = TextEditingController();
  final _sellingPriceController = TextEditingController();
  final _usagePeriodController = TextEditingController();
  final _descriptionController = TextEditingController();

  // Services
  final _imagePicker = ImagePicker();
  final _aiDescriptionService = AiDescriptionService();

  // Predefined categories with custom category option
  final List<String> _predefinedCategories =
      List.from(AppConstants.productCategories);

  // Form state
  final List<File> _selectedImages = [];
  File? _selectedVideo;
  String? _selectedCategory;
  String _selectedCondition = AppConstants.productConditions.first;
  final bool _isLoading = false;
  final bool _isUploadingImages = false;
  bool _isGeneratingAiDescription = false;
  final int _selectedNavIndex = 1; // Sell tab

  // Use constant from AppConstants
  static const int _maxImages = AppConstants.maxProductImages;
  static const int _maxVideos = AppConstants.maxProductVideos;

  @override
  void dispose() {
    _itemNameController.dispose();
    _originalPriceController.dispose();
    _sellingPriceController.dispose();
    _usagePeriodController.dispose();
    _descriptionController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // Pick images from gallery
  Future<void> _pickImages() async {
    try {
      final allowed = await PermissionService.requestGalleryAccess(context);
      if (!allowed) return;

      final pickedFiles = await _imagePicker.pickMultiImage(
        limit: _maxImages - _selectedImages.length,
      );

      if (pickedFiles.isNotEmpty) {
        setState(() {
          _selectedImages.addAll(
            pickedFiles.map((file) => File(file.path)).toList(),
          );
        });
      }
    } catch (e) {
      _showErrorSnackbar('Failed to pick images: $e');
    }
  }

  // Pick single image from camera
  Future<void> _pickImageFromCamera() async {
    try {
      final allowed = await PermissionService.requestCameraAccess(context);
      if (!allowed) return;

      final pickedFile = await _imagePicker.pickImage(
        source: ImageSource.camera,
      );

      if (pickedFile != null && _selectedImages.length < _maxImages) {
        setState(() {
          _selectedImages.add(File(pickedFile.path));
        });
      } else if (_selectedImages.length >= _maxImages) {
        _showErrorSnackbar('Maximum $_maxImages images allowed');
      }
    } catch (e) {
      _showErrorSnackbar('Failed to capture image: $e');
    }
  }

  // Remove image
  void _removeImage(int index) {
    setState(() {
      _selectedImages.removeAt(index);
    });
  }

  Future<void> _pickVideoFromGallery() async {
    try {
      if (_selectedVideo != null) {
        _showErrorSnackbar('Maximum $_maxVideos video allowed');
        return;
      }

      final allowed = await PermissionService.requestGalleryAccess(context);
      if (!allowed) return;

      final pickedFile = await _imagePicker.pickVideo(
        source: ImageSource.gallery,
      );

      if (pickedFile != null) {
        setState(() {
          _selectedVideo = File(pickedFile.path);
        });
      }
    } catch (e) {
      _showErrorSnackbar('Failed to pick video: $e');
    }
  }

  Future<void> _pickVideoFromCamera() async {
    try {
      if (_selectedVideo != null) {
        _showErrorSnackbar('Maximum $_maxVideos video allowed');
        return;
      }

      final allowed = await PermissionService.requestCameraAccess(context);
      if (!allowed) return;

      final pickedFile = await _imagePicker.pickVideo(
        source: ImageSource.camera,
      );

      if (pickedFile != null) {
        setState(() {
          _selectedVideo = File(pickedFile.path);
        });
      }
    } catch (e) {
      _showErrorSnackbar('Failed to capture video: $e');
    }
  }

  Future<void> _showGalleryPickerOptions() async {
    if (!mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.image_outlined),
                title: const Text(AppStrings.pickPhotos),
                onTap: () {
                  Navigator.pop(context);
                  _pickImages();
                },
              ),
              ListTile(
                leading: const Icon(Icons.video_library_outlined),
                title: const Text(AppStrings.pickVideo),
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
    if (!mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: const Text(AppStrings.capturePhoto),
                onTap: () {
                  Navigator.pop(context);
                  _pickImageFromCamera();
                },
              ),
              ListTile(
                leading: const Icon(Icons.videocam_outlined),
                title: const Text(AppStrings.captureVideo),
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

  void _removeVideo() {
    setState(() {
      _selectedVideo = null;
    });
  }

  // Show dialog to add custom category
  void _showAddCategoryDialog() {
    final categoryController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: const RoundedRectangleBorder(
          borderRadius: UiMetrics.smallBorderRadius,
        ),
        backgroundColor: AppColors.surface,
        title: const Text(AppStrings.addCustomCategoryTitle, style: TextStyle(color: AppColors.textPrimary)),
        content: TextField(
          controller: categoryController,
          decoration: UiMetrics.inputDecoration(
            hintText: AppStrings.enterCategoryName,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(AppStrings.cancel, style: TextStyle(color: AppColors.textPrimary)),
          ),
          TextButton(
            onPressed: () {
              final category = categoryController.text.trim();
              if (category.isNotEmpty) {
                setState(() {
                  if (!_predefinedCategories.contains(category)) {
                    _predefinedCategories.add(category);
                  }
                  _selectedCategory = category;
                });
                Navigator.pop(context);
              }
            },
            child: const Text(AppStrings.add, style: TextStyle(color: AppColors.primary)),
          ),
        ],
      ),
    );
  }

  Future<void> _generateAIDescription() async {
    if (_isGeneratingAiDescription) return;

    if (_selectedImages.isEmpty) {
      _showErrorSnackbar('Please add at least one image for AI description');
      return;
    }

    setState(() => _isGeneratingAiDescription = true);

    try {
      final firstImage = _selectedImages.first;
      final imageBytes = await firstImage.readAsBytes();
      final generated = await _aiDescriptionService.generateDescription(
        imageBytes: imageBytes,
        mimeType: _aiDescriptionService.inferMimeTypeFromPath(firstImage.path),
        listingType: 'sell',
        itemName: _itemNameController.text.trim().isEmpty
            ? 'Product'
            : _itemNameController.text.trim(),
        category: _selectedCategory,
        condition: _selectedCondition,
        price: _sellingPriceController.text.trim(),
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
      _showErrorSnackbar(
        e.toString().replaceAll('Exception: ', ''),
      );
    } finally {
      if (mounted) {
        setState(() => _isGeneratingAiDescription = false);
      }
    }
  }

  // Validate form
  bool _validateForm() {
    if (_itemNameController.text.trim().isEmpty) {
      _showErrorSnackbar(AppStrings.pleaseEnterItemName);
      return false;
    }
    if (_selectedImages.isEmpty && _selectedVideo == null) {
      _showErrorSnackbar(AppStrings.pleaseAddImageOrVideo);
      return false;
    }
    if (_selectedCategory == null || _selectedCategory!.isEmpty) {
      _showErrorSnackbar(AppStrings.pleaseSelectCategory);
      return false;
    }
    if (_sellingPriceController.text.trim().isEmpty) {
      _showErrorSnackbar(AppStrings.pleaseEnterSellingPrice);
      return false;
    }
    if (_descriptionController.text.trim().isEmpty) {
      _showErrorSnackbar(AppStrings.pleaseAddDescription);
      return false;
    }
    return true;
  }

  Future<void> _goToSellerInformation() async {
    if (!_validateForm()) return;

    if (!mounted) return;

    final mediaFiles = <File>[
      ..._selectedImages,
      if (_selectedVideo != null) _selectedVideo!,
    ];

    final draft = SellDraftData(
      itemName: _itemNameController.text.trim(),
      category: _selectedCategory!,
      originalPrice: _originalPriceController.text.trim(),
      sellingPrice: _sellingPriceController.text.trim(),
      condition: _selectedCondition,
      usagePeriod: _usagePeriodController.text.trim(),
      description: _descriptionController.text.trim(),
      mediaFiles: mediaFiles,
    );

    final result = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SellerInformationScreen(draft: draft),
      ),
    );

    if (!mounted) return;

    if (result == 'edit') {
      await _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  // Show error snackbar
  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final maxWidth = Responsive.maxContentWidth(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const CampusPageAppBar(
        title: AppStrings.sell,
        showNotificationAction: true,
        trailingActions: [SizedBox(width: 4)],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: SingleChildScrollView(
              controller: _scrollController,
              padding: UiMetrics.pagePadding,
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    const SectionLabel(
                      text: AppStrings.itemDetails,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                    const SizedBox(height: UiMetrics.itemSpacing),

                    // Item Name
                    const SectionLabel(text: AppStrings.itemName),
                    const SizedBox(height: UiMetrics.labelSpacing),
                    TextFormField(
                      controller: _itemNameController,
                      decoration: UiMetrics.inputDecoration(
                        hintText: AppStrings.enterItemName,
                      ),
                    ),
                    const SizedBox(height: UiMetrics.sectionSpacing),

                    // Item Media
                    const SectionLabel(text: AppStrings.itemPhotosVideo),
                    const SizedBox(height: 8),
                    MediaUploadPanel(
                      imagePaths:
                          _selectedImages.map((file) => file.path).toList(),
                      onGalleryTap: _showGalleryPickerOptions,
                      onCameraTap: _showCameraPickerOptions,
                      onRemoveImage: _removeImage,
                      isBusy: _isUploadingImages,
                      emptyHint: 'Tap to add photos or video',
                      imageCounterText: _selectedImages.isNotEmpty
                          ? '${_selectedImages.length}/$_maxImages images selected'
                          : null,
                      hasVideo: _selectedVideo != null,
                      onRemoveVideo: _removeVideo,
                      videoInfoText: AppStrings.oneVideoSelected,
                    ),
                    if (_selectedVideo != null)
                      const Padding(
                        padding: EdgeInsets.only(top: 4),
                        child: Text(
                          AppStrings.oneOfOneVideoSelected,
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    const SizedBox(height: 20),

                    // Category
                    CategorySelectorField(
                      label: AppStrings.category,
                      hintText: AppStrings.selectCategoryHint,
                      selectedCategory: _selectedCategory,
                      categories: _predefinedCategories,
                      onCategorySelected: (value) {
                        setState(() => _selectedCategory = value);
                      },
                      onAddCustomCategory: _showAddCategoryDialog,
                      enabled: !_isLoading,
                    ),
                    const SizedBox(height: 20),
                    const SizedBox(height: UiMetrics.sectionSpacing),
                    // Prices
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                AppStrings.originalPrice,
                                style: TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: UiMetrics.labelSpacing),
                              TextFormField(
                                controller: _originalPriceController,
                                keyboardType: TextInputType.number,
                                decoration: UiMetrics.inputDecoration(
                                  hintText: AppStrings.rupeesZero,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                AppStrings.sellingPrice,
                                style: TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: UiMetrics.labelSpacing),
                              TextFormField(
                                controller: _sellingPriceController,
                                keyboardType: TextInputType.number,
                                decoration: UiMetrics.inputDecoration(
                                  hintText: AppStrings.rupeesZero,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: UiMetrics.sectionSpacing),

                    // Condition
                    const SectionLabel(text: AppStrings.condition),
                    const SizedBox(height: UiMetrics.labelSpacing),
                    Row(
                      children: AppConstants.productConditions
                          .map(
                            (condition) => Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ChoiceChip(
                                  label: Text(condition),
                                  selected: _selectedCondition == condition,
                                  onSelected: (_) {
                                    setState(
                                        () => _selectedCondition = condition);
                                  },
                                  selectedColor: AppColors.primary,
                                  labelStyle: TextStyle(
                                    color: _selectedCondition == condition
                                        ? Colors.white
                                        : AppColors.textPrimary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  side: BorderSide(
                                    color: _selectedCondition == condition
                                        ? AppColors.primary
                                        : AppColors.inputBorder,
                                  ),
                                  backgroundColor: AppColors.surface,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: UiMetrics.sectionSpacing),

                    // Usage Period
                    const SectionLabel(text: AppStrings.usagePeriod),
                    const SizedBox(height: UiMetrics.labelSpacing),
                    TextFormField(
                      controller: _usagePeriodController,
                      decoration: UiMetrics.inputDecoration(
                        hintText: AppStrings.usagePeriodHint,
                      ),
                    ),
                    const SizedBox(height: UiMetrics.sectionSpacing),

                    // Description
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const SectionLabel(text: AppStrings.description),
                        WriteThroughAiButton(
                          onPressed: _generateAIDescription,
                          isLoading: _isGeneratingAiDescription,
                        ),
                      ],
                    ),
                    const SizedBox(height: UiMetrics.labelSpacing),
                    TextFormField(
                      controller: _descriptionController,
                      maxLines: 4,
                      decoration: UiMetrics.inputDecoration(
                        hintText: AppStrings.enterProductDescription,
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Submit button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _goToSellerInformation,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: const RoundedRectangleBorder(
                            borderRadius: UiMetrics.smallBorderRadius,
                          ),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.white,
                                  ),
                                ),
                              )
                            : const Text(
                                'Sell Item',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: UiMetrics.sectionSpacing),
                  ],
                ),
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
