import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../constants/app_strings.dart';
import '../models/product_model.dart';
import '../models/rental_request_model.dart';
import '../models/user_model.dart';
import '../services/ai_description_service.dart';
import '../services/auth_service.dart';
import '../services/admob_interstitial_service.dart';
import '../services/firestore_service.dart';
import '../services/storage_service.dart';
import '../utils/app_colors.dart';
import '../utils/app_constants.dart';
import '../utils/bottom_nav_helper.dart';
import '../utils/ui_metrics.dart';
import '../utils/responsive.dart';
import '../widgets/campus_bottom_nav_bar.dart';
import '../widgets/category_selector_field.dart';
import '../widgets/media_upload_panel.dart';
import '../widgets/section_label.dart';
import '../widgets/write_through_ai_button.dart';
import 'notifications_screen.dart';

class RentScreen extends StatefulWidget {
  const RentScreen({super.key});

  @override
  State<RentScreen> createState() => _RentScreenState();
}

class _RentScreenState extends State<RentScreen> {
  final _authService = AuthService();
  final _firestoreService = FirestoreService();
  final _storageService = StorageService();
  final _aiDescriptionService = AiDescriptionService();
  final _imagePicker = ImagePicker();

  final _itemNameController = TextEditingController();
  final _rentPriceController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _availableSearchController = TextEditingController();
  final _speech = stt.SpeechToText();

  final List<File> _selectedImages = [];
  File? _selectedVideo;

  UserModel? _profile;
  bool _isLoading = true;
  bool _isPosting = false;
  bool _isRequesting = false;
  bool _isGeneratingAiDescription = false;
  bool _isListening = false;
  String? _errorMessage;

  int _selectedTabIndex = 0;
  int _selectedMyRentalsIndex = 0;
  String _selectedSort = 'Newest';
  String _selectedFilterCategory = 'All';
  String? _selectedCategory;
  String? _selectedCondition = 'Good';
  String? _selectedDuration = 'Day';

  List<ProductModel> _availableRentProducts = [];
  List<RentalRequestModel> _myRentalRequests = [];
  List<RentalRequestModel> _myRentalOutRequests = [];
  Set<String> _requestedProductIds = {};
  Set<String> _currentlyRentedProductIds = {};

  static const List<String> _tabs = [
    'Rent Out',
    'Available for Rent',
    'My Rentals',
  ];

  static const List<String> _durationOptions = [
    'Day',
    'Week',
    'Month',
  ];

  static const List<String> _sortOptions = [
    'Newest',
    'Price: Low to High',
    'Price: High to Low',
    'Most Viewed',
  ];

  final List<String> _rentCategories = List.from(AppConstants.productCategories);

  @override
  void initState() {
    super.initState();
    _loadData();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      InterstitialAdService.showIfAvailable(context);
    });
  }

  @override
  void dispose() {
    _speech.stop();
    _itemNameController.dispose();
    _rentPriceController.dispose();
    _descriptionController.dispose();
    _availableSearchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final currentUser = _authService.currentUser;
      if (currentUser == null) {
        throw Exception('Please sign in again');
      }

      final results = await Future.wait([
        _authService.getUserProfile(uid: currentUser.uid),
        _firestoreService.getAllProducts(),
        _firestoreService.getRentalRequestsByRenter(renterId: currentUser.uid),
        _firestoreService.getRentalRequestsByOwner(ownerId: currentUser.uid),
      ]);

      final profile = results[0] as UserModel?;
      final allProducts = results[1] as List<ProductModel>;
      final renterRequests = results[2] as List<RentalRequestModel>;
      final ownerRequests = results[3] as List<RentalRequestModel>;

      final rentProductIds = allProducts
          .where((product) => product.listingType == ListingType.rent)
          .map((product) => product.id)
          .where((id) => id.trim().isNotEmpty)
          .toList();

      final currentlyRentedProductIds =
          await _firestoreService.getCurrentlyRentedProductIds(
        productIds: rentProductIds,
      );

      final availableRentals = allProducts
          .where((product) =>
              product.listingType == ListingType.rent &&
              product.isAvailable &&
              !currentlyRentedProductIds.contains(product.id) &&
              product.sellerId != currentUser.uid)
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

      final activeRequestIds = renterRequests
          .where((request) =>
            _normalizedRentalStatus(request.status) == RentalRequestStatus.pending.name ||
            _normalizedRentalStatus(request.status) == RentalRequestStatus.accepted.name ||
            _normalizedRentalStatus(request.status) == RentalRequestStatus.active.name)
          .map((request) => request.productId)
          .toSet();

      if (!mounted) return;
      setState(() {
        _profile = profile;
        _availableRentProducts = availableRentals;
        _myRentalRequests = renterRequests;
        _myRentalOutRequests = ownerRequests;
        _requestedProductIds = activeRequestIds;
        _currentlyRentedProductIds = currentlyRentedProductIds;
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

  Future<void> _pickImages() async {
    try {
      final remaining = AppConstants.maxProductImages - _selectedImages.length;
      if (remaining <= 0) return;

      final pickedFiles = await _imagePicker.pickMultiImage(limit: remaining);
      if (pickedFiles.isEmpty) return;

      if (!mounted) return;
      setState(() {
        _selectedImages.addAll(pickedFiles.map((file) => File(file.path)));
      });
    } catch (e) {
      _showSnackBar('Failed to pick photos: $e', isError: true);
    }
  }

  Future<void> _pickImageFromCamera() async {
    try {
      if (_selectedImages.length >= AppConstants.maxProductImages) {
        _showSnackBar('Maximum ${AppConstants.maxProductImages} photos allowed', isError: true);
        return;
      }

      final picked = await _imagePicker.pickImage(source: ImageSource.camera);
      if (picked == null) return;

      if (!mounted) return;
      setState(() {
        _selectedImages.add(File(picked.path));
      });
    } catch (e) {
      _showSnackBar('Failed to capture photo: $e', isError: true);
    }
  }

  Future<void> _pickVideoFromGallery() async {
    try {
      if (_selectedVideo != null) {
        _showSnackBar('Maximum ${AppConstants.maxProductVideos} video allowed', isError: true);
        return;
      }

      final pickedFile = await _imagePicker.pickVideo(
        source: ImageSource.gallery,
      );

      if (pickedFile == null) return;

      if (!mounted) return;
      setState(() {
        _selectedVideo = File(pickedFile.path);
      });
    } catch (e) {
      _showSnackBar('Failed to pick video: $e', isError: true);
    }
  }

  Future<void> _pickVideoFromCamera() async {
    try {
      if (_selectedVideo != null) {
        _showSnackBar('Maximum ${AppConstants.maxProductVideos} video allowed', isError: true);
        return;
      }

      final pickedFile = await _imagePicker.pickVideo(
        source: ImageSource.camera,
      );

      if (pickedFile == null) return;

      if (!mounted) return;
      setState(() {
        _selectedVideo = File(pickedFile.path);
      });
    } catch (e) {
      _showSnackBar('Failed to capture video: $e', isError: true);
    }
  }

  void _removeImage(int index) {
    setState(() {
      _selectedImages.removeAt(index);
    });
  }

  void _removeVideo() {
    setState(() {
      _selectedVideo = null;
    });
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

  double? _parsePrice(String value) {
    final normalized = value.trim().replaceAll(RegExp(r'[^0-9.]'), '');
    if (normalized.isEmpty) return null;
    return double.tryParse(normalized);
  }

  String _displayPrice(ProductModel product) {
    final rawPrice = product.rentalPrice?.trim().isNotEmpty == true
        ? product.rentalPrice!.trim()
        : (product.price != null ? product.price!.toStringAsFixed(0) : '0');
    final duration = (product.rentalDuration ?? '').trim();
    if (duration.isEmpty) {
      return 'Rs. $rawPrice';
    }
    return 'Rs. $rawPrice / $duration';
  }

  String _displayNameFor(ProductModel product) {
    final name = (product.sellerInfo?['name'] as String?)?.trim();
    if (name != null && name.isNotEmpty) return name;
    return 'Seller';
  }

  String _displayPhoneForSeller(ProductModel product) {
    final phone = (product.sellerInfo?['whatsappNumber'] as String?)?.trim();
    if (phone != null && phone.isNotEmpty) return phone;
    return 'Not provided';
  }

  String _displayPhoneForRequest(RentalRequestModel request, bool isOwnerView) {
    final phone = isOwnerView ? request.renterPhone : request.ownerPhone;
    return phone.trim().isNotEmpty ? phone.trim() : 'Not provided';
  }
  String _normalizedRentalStatus(String status) {
    return status.trim().toLowerCase();
  }

  bool _isRentedStatus(String? status) {
    final normalized = _normalizedRentalStatus(status ?? '');
    return normalized == RentalRequestStatus.accepted.name ||
        normalized == RentalRequestStatus.active.name;
  }

  bool _validateRentForm() {
    if (_itemNameController.text.trim().isEmpty) {
      _showSnackBar('Please enter item name', isError: true);
      return false;
    }
    if (_selectedImages.isEmpty && _selectedVideo == null) {
      _showSnackBar('Please add at least one photo or video', isError: true);
      return false;
    }
    if (_selectedCategory == null || _selectedCategory!.trim().isEmpty) {
      _showSnackBar('Please select a category', isError: true);
      return false;
    }
    if (_selectedCondition == null || _selectedCondition!.trim().isEmpty) {
      _showSnackBar('Please select a condition', isError: true);
      return false;
    }
    if (_rentPriceController.text.trim().isEmpty) {
      _showSnackBar('Please enter rent price', isError: true);
      return false;
    }
    if (_parsePrice(_rentPriceController.text.trim()) == null) {
      _showSnackBar('Please enter a valid rent price', isError: true);
      return false;
    }
    if (_selectedDuration == null || _selectedDuration!.trim().isEmpty) {
      _showSnackBar('Please select rental duration', isError: true);
      return false;
    }
    if (_descriptionController.text.trim().length < AppConstants.minDescriptionLength) {
      _showSnackBar(
        'Description should be at least ${AppConstants.minDescriptionLength} characters',
        isError: true,
      );
      return false;
    }
    return true;
  }

  Future<void> _submitRentListing() async {
    if (!_validateRentForm()) return;

    final currentUser = _authService.currentUser;
    if (currentUser == null) {
      _showSnackBar('Please sign in again', isError: true);
      return;
    }

    final profile = _profile;
    if (profile == null || (profile.whatsappNumber ?? '').trim().isEmpty) {
      _showSnackBar('Please add your WhatsApp number in Edit Profile first', isError: true);
      return;
    }

    setState(() => _isPosting = true);

    try {
      final mediaFiles = <File>[
        ..._selectedImages,
        if (_selectedVideo != null) _selectedVideo!,
      ];

      final mediaUrls = await _storageService.uploadMediaFiles(
        mediaFiles: mediaFiles,
        folder: AppConstants.productImagesPath,
        baseFileName: 'rent_${currentUser.uid}',
      );

      final rentPrice = _rentPriceController.text.trim();
      final rentPriceValue = _parsePrice(rentPrice) ?? 0;

      final product = ProductModel(
        id: '',
        sellerId: currentUser.uid,
        title: _itemNameController.text.trim(),
        description: _descriptionController.text.trim(),
        category: _selectedCategory!,
        listingType: ListingType.rent,
        price: rentPriceValue,
        rentalPrice: rentPrice,
        rentalDuration: _selectedDuration,
        condition: _selectedCondition!,
        imageUrls: mediaUrls,
        createdAt: DateTime.now(),
        isAvailable: true,
        sellerInfo: {
          'userId': currentUser.uid,
          'name': profile.fullName,
          'hostel': profile.hostelName,
          'course': profile.course,
          'year': profile.academicYear,
          'whatsappNumber': profile.whatsappNumber,
        },
      );

      await _firestoreService.addProduct(product: product);

      if (!mounted) return;

      setState(() {
        _itemNameController.clear();
        _rentPriceController.clear();
        _descriptionController.clear();
        _selectedImages.clear();
        _selectedVideo = null;
        _selectedCategory = null;
        _selectedCondition = 'Good';
        _selectedDuration = 'Day';
      });

      await _loadData();
      if (!mounted) return;
      _showSnackBar('Rental listing posted successfully');
      setState(() => _selectedTabIndex = 1);
    } catch (e) {
      _showSnackBar('Failed to post rent listing: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isPosting = false);
      }
    }
  }

  Future<void> _requestRental(ProductModel product) async {
    if (_requestedProductIds.contains(product.id)) {
      return;
    }

    if (product.id.trim().isEmpty) {
      _showSnackBar('This listing is no longer available for rent', isError: true);
      await _loadData();
      return;
    }

    final currentUser = _authService.currentUser;
    if (currentUser == null) {
      _showSnackBar('Please sign in again', isError: true);
      return;
    }

    final profile = _profile;
    if (profile == null || (profile.whatsappNumber ?? '').trim().isEmpty) {
      _showSnackBar('Please add your WhatsApp number in Edit Profile first', isError: true);
      return;
    }

    final ownerName = _displayNameFor(product);
    final ownerPhone = _displayPhoneForSeller(product);
    final renterName = profile.fullName.trim().isNotEmpty
        ? profile.fullName.trim()
        : currentUser.email ?? 'Renter';
    final renterPhone = profile.whatsappNumber!.trim();

    setState(() => _isRequesting = true);

    try {
      final latestProduct = await _firestoreService.getProduct(
        productId: product.id,
      );
      if (latestProduct == null || !latestProduct.isAvailable) {
        _showSnackBar('This item is already rented', isError: true);
        await _loadData();
        return;
      }

      final rentedIds = await _firestoreService.getCurrentlyRentedProductIds(
        productIds: [product.id],
      );
      if (rentedIds.contains(product.id)) {
        _showSnackBar('This item is already rented', isError: true);
        await _loadData();
        return;
      }

      await _firestoreService.createRentalRequest(
        request: RentalRequestModel(
          id: '',
          productId: product.id,
          productTitle: product.title,
          productImageUrl: product.imageUrls.isNotEmpty ? product.imageUrls.first : '',
          category: product.category,
          ownerId: product.sellerId,
          ownerName: ownerName,
          ownerPhone: ownerPhone,
          renterId: currentUser.uid,
          renterName: renterName,
          renterPhone: renterPhone,
          rentalPrice: product.rentalPrice ?? (product.price?.toStringAsFixed(0) ?? ''),
          rentalDuration: product.rentalDuration ?? 'Day',
          status: RentalRequestStatus.pending.name,
          createdAt: DateTime.now(),
        ),
      );

      await _firestoreService.createNotification(
        userId: product.sellerId,
        title: 'New Rental Request',
        body: '$renterName requested to rent ${product.title}.',
        type: 'rental_request',
        referenceId: product.id,
      );

      await _firestoreService.createNotification(
        userId: currentUser.uid,
        title: 'Rental Request Sent',
        body: 'Your request for ${product.title} has been sent to $ownerName.',
        type: 'rental_request',
        referenceId: product.id,
      );

      if (!mounted) return;

      setState(() {
        _requestedProductIds.add(product.id);
      });
      await _loadData();
      if (!mounted) return;
      _showSnackBar('Rental request sent successfully');
    } catch (e) {
      _showSnackBar('Failed to send request: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isRequesting = false);
      }
    }
  }

  Future<void> _updateRequestStatus({
    required RentalRequestModel request,
    required RentalRequestStatus status,
  }) async {
    try {
      await _firestoreService.updateRentalRequestStatus(
        requestId: request.id,
        status: status,
      );

      final statusText = status.name.toUpperCase();
      await _firestoreService.createNotification(
        userId: request.renterId,
        title: 'Rental Request Updated',
        body: '${request.productTitle} request is now $statusText.',
        type: 'rental_request',
        referenceId: request.id,
      );

      await _firestoreService.createNotification(
        userId: request.ownerId,
        title: 'Rental Status Changed',
        body: '${request.productTitle} request marked as $statusText.',
        type: 'rental_request',
        referenceId: request.id,
      );

      await _loadData();
      if (!mounted) return;
      _showSnackBar('Request updated successfully');
    } catch (e) {
      _showSnackBar('Failed to update request: $e', isError: true);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : AppColors.primary,
      ),
    );
  }

  Future<void> _generateAIDescription() async {
    if (_isGeneratingAiDescription) return;

    if (_selectedImages.isEmpty) {
      _showSnackBar('Please add at least one image for AI description',
          isError: true);
      return;
    }

    setState(() => _isGeneratingAiDescription = true);

    try {
      final firstImage = _selectedImages.first;
      final imageBytes = await firstImage.readAsBytes();

      final generated = await _aiDescriptionService.generateDescription(
        imageBytes: imageBytes,
        mimeType: _aiDescriptionService.inferMimeTypeFromPath(firstImage.path),
        listingType: 'rent',
        itemName: _itemNameController.text.trim().isEmpty
            ? 'Rental item'
            : _itemNameController.text.trim(),
        category: _selectedCategory,
        condition: _selectedCondition,
        price: _rentPriceController.text.trim(),
        rentalDuration: _selectedDuration,
        userNotes: _descriptionController.text.trim(),
      );

      if (!mounted) return;
      setState(() {
        _descriptionController.text = generated;
        _descriptionController.selection = TextSelection.collapsed(
          offset: generated.length,
        );
      });

      _showSnackBar('AI description generated successfully');
    } catch (e) {
      _showSnackBar(
        e.toString().replaceAll('Exception: ', ''),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isGeneratingAiDescription = false);
      }
    }
  }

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
          decoration: const InputDecoration(
            hintText: AppStrings.enterCategoryName,
            border: OutlineInputBorder(),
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
                  if (!_rentCategories.contains(category)) {
                    _rentCategories.add(category);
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

  Future<void> _openFilterSheet() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      builder: (context) {
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Filter by Category',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              _filterTile(context, 'All'),
              ...AppConstants.productCategories.map(
                (category) => _filterTile(context, category),
              ),
            ],
          ),
        );
      },
    );

    if (selected != null) {
      setState(() => _selectedFilterCategory = selected);
    }
  }

  Widget _filterTile(BuildContext context, String value) {
    return ListTile(
      title: Text(value),
      trailing: value == _selectedFilterCategory
          ? const Icon(Icons.check, color: AppColors.primary)
          : null,
      onTap: () => Navigator.of(context).pop(value),
    );
  }

  Future<void> _openSortSheet() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      builder: (context) {
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Sort By',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              ..._sortOptions.map(
                (value) => ListTile(
                  title: Text(value),
                  trailing: value == _selectedSort
                      ? const Icon(Icons.check, color: AppColors.primary)
                      : null,
                  onTap: () => Navigator.of(context).pop(value),
                ),
              ),
            ],
          ),
        );
      },
    );

    if (selected != null) {
      setState(() => _selectedSort = selected);
    }
  }

  List<ProductModel> get _visibleAvailableProducts {
    final query = _availableSearchController.text.trim().toLowerCase();

    final products = _availableRentProducts.where((product) {
      final categoryMatches = _selectedFilterCategory == 'All' ||
          product.category.toLowerCase() == _selectedFilterCategory.toLowerCase();
      final matchesQuery = query.isEmpty ||
          product.title.toLowerCase().contains(query) ||
          product.description.toLowerCase().contains(query) ||
          product.category.toLowerCase().contains(query);

      return categoryMatches && matchesQuery;
    }).toList();

    switch (_selectedSort) {
      case 'Price: Low to High':
        products.sort((a, b) => _rentPriceValue(a).compareTo(_rentPriceValue(b)));
        break;
      case 'Price: High to Low':
        products.sort((a, b) => _rentPriceValue(b).compareTo(_rentPriceValue(a)));
        break;
      case 'Most Viewed':
        products.sort((a, b) => b.viewCount.compareTo(a.viewCount));
        break;
      case 'Newest':
      default:
        products.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
    }

    return products;
  }

  Future<void> _toggleVoiceSearch() async {
    if (_isListening) {
      await _speech.stop();
      if (!mounted) return;
      setState(() => _isListening = false);
      return;
    }

    final available = await _speech.initialize(
      onStatus: (status) {
        if (!mounted) return;
        if (status == 'notListening' || status == 'done') {
          setState(() => _isListening = false);
        }
      },
      onError: (error) {
        if (!mounted) return;
        setState(() => _isListening = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Voice search error: ${error.errorMsg}')),
        );
      },
    );

    if (!available) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Microphone permission denied or speech unavailable'),
        ),
      );
      return;
    }

    if (!mounted) return;
    setState(() => _isListening = true);

    await _speech.listen(
      listenOptions: stt.SpeechListenOptions(
        listenMode: stt.ListenMode.search,
        partialResults: true,
        cancelOnError: true,
      ),
      onResult: (result) {
        if (!mounted) return;
        setState(() {
          _availableSearchController.text = result.recognizedWords.trim();
          _availableSearchController.selection = TextSelection.collapsed(
            offset: _availableSearchController.text.length,
          );
        });
      },
    );
  }

  double _rentPriceValue(ProductModel product) {
    final priceText = product.rentalPrice?.trim().isNotEmpty == true
        ? product.rentalPrice!
        : (product.price?.toStringAsFixed(0) ?? '0');
    return _parsePrice(priceText) ?? 0;
  }

  String? _latestRequestStatusForProduct(String productId) {
    RentalRequestModel? latestRequest;

    for (final request in _myRentalRequests) {
      if (request.productId != productId) continue;
      if (latestRequest == null || request.createdAt.isAfter(latestRequest.createdAt)) {
        latestRequest = request;
      }
    }

    return latestRequest?.status;
  }

  Widget _buildTopTabs() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        children: List.generate(_tabs.length, (index) {
          final selected = index == _selectedTabIndex;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _selectedTabIndex = index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                margin: EdgeInsets.only(left: index == 0 ? 0 : 8),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.transparent,
                  border: Border(
                    bottom: BorderSide(
                      color: selected ? AppColors.primary : Colors.transparent,
                      width: 3,
                    ),
                  ),
                ),
                child: Text(
                  _tabs[index],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: selected ? AppColors.textPrimary : AppColors.textSecondary,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildRentOutTab() {
    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
        children: [
          const Text(
            'Item Details',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          _buildLabel('Item Name'),
          const SizedBox(height: 8),
          TextField(
            controller: _itemNameController,
            enabled: !_isPosting,
            decoration: _outlinedDecoration('Enter item name'),
          ),
          const SizedBox(height: 14),
          _buildLabel('Item Photos'),
          const SizedBox(height: 8),
          MediaUploadPanel(
            imagePaths: _selectedImages.map((file) => file.path).toList(),
            onGalleryTap: _showMediaPickerOptions,
            onCameraTap: _showCameraPickerOptions,
            onRemoveImage: _removeImage,
            isBusy: _isPosting,
            imageCounterText: _selectedImages.isNotEmpty
                ? '${_selectedImages.length}/${AppConstants.maxProductImages} images selected'
                : null,
            hasVideo: _selectedVideo != null,
            onRemoveVideo: _selectedVideo != null ? _removeVideo : null,
            videoInfoText: AppStrings.oneVideoSelected,
          ),
          const SizedBox(height: 14),
          CategorySelectorField(
            label: 'Category',
            hintText: 'Select category',
            selectedCategory: _selectedCategory,
            categories: _rentCategories,
            onCategorySelected: (value) {
              setState(() => _selectedCategory = value);
            },
            onAddCustomCategory: _showAddCategoryDialog,
            enabled: !_isPosting,
          ),
          const SizedBox(height: 14),
          _buildLabel('Condition'),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _rentPriceController,
                  enabled: !_isPosting,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: _outlinedDecoration('Rent price'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedCondition,
                  decoration: _outlinedDecoration('Condition'),
                  items: const [
                    DropdownMenuItem(value: 'New', child: Text('New')),
                    DropdownMenuItem(value: 'Like New', child: Text('Like New')),
                    DropdownMenuItem(value: 'Good', child: Text('Good')),
                    DropdownMenuItem(value: 'Fair', child: Text('Fair')),
                  ],
                  onChanged: _isPosting
                      ? null
                      : (value) => setState(() => _selectedCondition = value),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _buildLabel('Duration'),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: _selectedDuration,
            decoration: _outlinedDecoration('Select duration'),
            items: _durationOptions
                .map(
                  (duration) => DropdownMenuItem<String>(
                    value: duration,
                    child: Text(duration),
                  ),
                )
                .toList(),
            onChanged: _isPosting
                ? null
                : (value) => setState(() => _selectedDuration = value),
          ),
          const SizedBox(height: 20),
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
          TextField(
            controller: _descriptionController,
            enabled: !_isPosting,
            minLines: 4,
            maxLines: 6,
            decoration: _outlinedDecoration('Describe your item...'),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _isPosting ? null : _submitRentListing,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.onPrimary,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            child: Text(_isPosting ? 'Posting...' : 'Next'),
          ),
        ],
      ),
    );
  }

  Widget _buildAvailableTab() {
    final products = _visibleAvailableProducts;

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
        children: [
          TextField(
            controller: _availableSearchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Search rent listings',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                tooltip:
                    _isListening ? 'Stop voice search' : 'Start voice search',
                onPressed: _toggleVoiceSearch,
                icon: Icon(
                  _isListening ? Icons.mic : Icons.mic_none,
                  color: _isListening
                      ? AppColors.primary
                      : AppColors.textSecondary,
                ),
              ),
              filled: true,
              fillColor: AppColors.surface,
              border: const OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(14)),
                borderSide: BorderSide(color: AppColors.inputBorder),
              ),
              enabledBorder: const OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(14)),
                borderSide: BorderSide(color: AppColors.inputBorder),
              ),
            ),
          ),
          if (_isListening)
            const Padding(
              padding: EdgeInsets.only(top: 6, left: 8, bottom: 8),
              child: Text(
                'Listening...',
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          const SizedBox(height: 10),
          Row(
            children: [
              ElevatedButton.icon(
                onPressed: _openFilterSheet,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.onPrimary,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                ),
                icon: const Icon(Icons.filter_alt_outlined, size: 18),
                label: Text('Filter${_selectedFilterCategory == 'All' ? '' : ': $_selectedFilterCategory'}'),
              ),
              const SizedBox(width: 10),
              ElevatedButton.icon(
                onPressed: _openSortSheet,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.onPrimary,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                ),
                icon: const Icon(Icons.sort, size: 18),
                label: Text(_selectedSort),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (products.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 60),
              child: Center(
                child: Text(
                  'No rent items available',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            )
          else
            ...products.map((product) {
              final ownerName = _displayNameFor(product);
              final ownerPhone = _displayPhoneForSeller(product);
              final alreadyRequested = _requestedProductIds.contains(product.id);
              final latestRequestStatus = _latestRequestStatusForProduct(product.id);
              final isRented =
                  _currentlyRentedProductIds.contains(product.id) ||
                  !product.isAvailable ||
                  _isRentedStatus(latestRequestStatus);
              final buttonText = isRented
                ? 'Rented'
                : (alreadyRequested ? 'Requested' : 'Request to Rent');

              return Container(
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.inputBorder),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: SizedBox(
                              width: 110,
                              height: 120,
                              child: Image.network(
                                product.imageUrls.isNotEmpty
                                    ? product.imageUrls.first
                                    : 'https://via.placeholder.com/600x600?text=${Uri.encodeComponent(product.title)}',
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Container(
                                  color: AppColors.infoBox,
                                  child: const Icon(Icons.image_not_supported_outlined),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  product.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  product.category,
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _displayPrice(product),
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    const Icon(Icons.person_outline,
                                        size: 18, color: AppColors.textSecondary),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        ownerName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: AppColors.textSecondary,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Phone: $ownerPhone',
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton(
                                    onPressed: (_isRequesting || alreadyRequested || isRented)
                                        ? null
                                        : () => _requestRental(product),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.primary,
                                      foregroundColor: AppColors.onPrimary,
                                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(18),
                                      ),
                                    ),
                                    child: Text(
                                      buttonText,
                                      style: const TextStyle(fontWeight: FontWeight.w600,  fontSize: 13),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.infoBox,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.info_outline,
                                size: 18, color: AppColors.textSecondary),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Tap request to send a rent request to $ownerName.',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildMyRentalsTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () => setState(() => _selectedMyRentalsIndex = 0),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _selectedMyRentalsIndex == 0
                        ? AppColors.primary
                        : AppColors.infoBox,
                    foregroundColor: _selectedMyRentalsIndex == 0
                        ? AppColors.onPrimary
                        : AppColors.textPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: Text(
                    'Rented by Me',
                    style: TextStyle(
                      color: _selectedMyRentalsIndex == 0
                          ? AppColors.onPrimary
                          : AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => setState(() => _selectedMyRentalsIndex = 1),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _selectedMyRentalsIndex == 1
                        ? AppColors.primary
                        : AppColors.infoBox,
                    foregroundColor: _selectedMyRentalsIndex == 1
                        ? AppColors.onPrimary
                        : AppColors.textPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: Text(
                    'Rented out',
                    style: TextStyle(
                      color: _selectedMyRentalsIndex == 1
                          ? AppColors.onPrimary
                          : AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadData,
            child: _selectedMyRentalsIndex == 0
                ? _buildRequesterList()
                : _buildOwnerList(),
          ),
        ),
      ],
    );
  }

  Widget _buildRequesterList() {
    final requests = _myRentalRequests;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      children: [
        if (requests.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 60),
            child: Center(
              child: Text(
                'No rental requests yet',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          )
        else
          ...requests.map(
            (request) => _buildRentalRequestCard(
              request: request,
              isOwnerView: false,
            ),
          ),
      ],
    );
  }

  Widget _buildOwnerList() {
    final requests = _myRentalOutRequests;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      children: [
        if (requests.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 60),
            child: Center(
              child: Text(
                'No rental requests for your items yet',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          )
        else
          ...requests.map(
            (request) => _buildRentalRequestCard(
              request: request,
              isOwnerView: true,
            ),
          ),
      ],
    );
  }

  Widget _buildRentalRequestCard({
    required RentalRequestModel request,
    required bool isOwnerView,
  }) {
    final status = _normalizedRentalStatus(request.status);
    final isPending = status == RentalRequestStatus.pending.name;
    final isAccepted = _isRentedStatus(status);
    final imageUrl = request.productImageUrl.isNotEmpty
        ? request.productImageUrl
        : 'https://via.placeholder.com/600x600?text=${Uri.encodeComponent(request.productTitle)}';
    final personName = isOwnerView ? request.renterName : request.ownerName;
    final personPhone = _displayPhoneForRequest(request, isOwnerView);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.inputBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 110,
                    height: 120,
                    child: Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: AppColors.infoBox,
                        child: const Icon(Icons.image_not_supported_outlined),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        request.productTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        request.category,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Rs. ${request.rentalPrice}/${request.rentalDuration}',
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.person_outline,
                              size: 18, color: AppColors.textSecondary),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              personName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Phone: $personPhone',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _StatusChip(status: status),
                const Spacer(),
                Text(
                  'Requested on ${_formatDate(request.createdAt)}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            if (isOwnerView) ...[
              const SizedBox(height: 10),
              if (isPending)
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _updateRequestStatus(
                          request: request,
                          status: RentalRequestStatus.declined,
                        ),
                        child: const Text('Decline'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => _updateRequestStatus(
                          request: request,
                          status: RentalRequestStatus.accepted,
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.onPrimary,
                        ),
                        child: const Text('Accept'),
                      ),
                    ),
                  ],
                )
              else if (isAccepted)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => _updateRequestStatus(
                      request: request,
                      status: RentalRequestStatus.returned,
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.onPrimary,
                    ),
                    child: const Text('Mark Returned'),
                  ),
                ),
            ] else if (isPending) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => _updateRequestStatus(
                    request: request,
                    status: RentalRequestStatus.cancelled,
                  ),
                  child: const Text('Cancel Request'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime dateTime) {
    final day = dateTime.day.toString().padLeft(2, '0');
    final month = dateTime.month.toString().padLeft(2, '0');
    return '$day/$month/${dateTime.year}';
  }

  InputDecoration _outlinedDecoration(String hintText) {
    return InputDecoration(
      hintText: hintText,
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(color: AppColors.inputBorder),
      ),
      enabledBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(color: AppColors.inputBorder),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.textPrimary,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final maxWidth = Responsive.maxContentWidth(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.onPrimary),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text(
          'Rent',
          style: TextStyle(
            color: AppColors.onPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          if (_selectedTabIndex == 1)
            IconButton(
              onPressed: _openFilterSheet,
              icon: const Icon(Icons.tune, color: AppColors.onPrimary),
            ),
          StreamBuilder<int>(
            stream: _authService.currentUser == null
                ? null
                : _firestoreService.getUnreadNotificationsCountStream(
                    userId: _authService.currentUser!.uid,
                  ),
            builder: (context, snapshot) {
              final unread = snapshot.data ?? 0;
              return IconButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => const NotificationsScreen()),
                  );
                },
                icon: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    const Icon(Icons.notifications_none,
                      color: AppColors.onPrimary),
                    if (unread > 0)
                      Positioned(
                        right: -8,
                        top: -6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(
                            color: const Color(0xFFD92D20),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          constraints: const BoxConstraints(minWidth: 16),
                          child: Text(
                            unread > 99 ? '99+' : unread.toString(),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Column(
              children: [
                _buildTopTabs(),
                Expanded(
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : _errorMessage != null
                          ? _buildErrorState()
                          : IndexedStack(
                              index: _selectedTabIndex,
                              children: [
                                _buildRentOutTab(),
                                _buildAvailableTab(),
                                _buildMyRentalsTab(),
                              ],
                            ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: CampusBottomNavBar(
        currentIndex: 0,
        onTap: (index) => BottomNavHelper.handleTap(
          context,
          index,
          currentIndex: 0,
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const SizedBox(height: 80),
        const Icon(Icons.error_outline, size: 52, color: Colors.red),
        const SizedBox(height: 12),
        Text(
          _errorMessage!,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 16),
        ElevatedButton(
          onPressed: _loadData,
          child: const Text('Retry'),
        ),
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String status;

  const _StatusChip({required this.status});

  Color _backgroundColor() {
    switch (status) {
      case 'accepted':
      case 'active':
        return const Color(0xFFE6F7ED);
      case 'declined':
      case 'cancelled':
        return const Color(0xFFFFE9E9);
      case 'returned':
        return const Color(0xFFE7F0FF);
      default:
        return const Color(0xFFFFF3D6);
    }
  }

  Color _foregroundColor() {
    switch (status) {
      case 'accepted':
      case 'active':
        return const Color(0xFF1E7E34);
      case 'declined':
      case 'cancelled':
        return const Color(0xFFB3261E);
      case 'returned':
        return const Color(0xFF1847A6);
      default:
        return const Color(0xFF8A5B00);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: _backgroundColor(),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          color: _foregroundColor(),
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
