import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../constants/app_strings.dart';
import '../models/product_model.dart';
import '../services/auth_service.dart';
import '../services/admob_interstitial_service.dart';
import '../services/firestore_service.dart';
import '../utils/app_colors.dart';
import '../utils/bottom_nav_helper.dart';
import '../utils/responsive.dart';
import '../utils/ui_metrics.dart';
import '../widgets/campus_bottom_nav_bar.dart';
import '../widgets/campus_page_app_bar.dart';
import 'my_orders_screen.dart';
import 'product_details_screen.dart';

class BuyScreen extends StatefulWidget {
  final String initialQuery;

  const BuyScreen({
    super.key,
    this.initialQuery = '',
  });

  @override
  State<BuyScreen> createState() => _BuyScreenState();
}

class _BuyScreenState extends State<BuyScreen> {
  final _searchController = TextEditingController();
  final _authService = AuthService();
  final _firestoreService = FirestoreService();
  final _speech = stt.SpeechToText();

  final List<String> _categories = const [
    'All',
    'Books',
    'Electronics',
    'Furniture',
    'Clothing',
    'Clothes',
    'Sports',
    'Accessories',
    'Kitchen',
    'Beauty',
    'Gadgets',
    'Other',
  ];

  final int _selectedNavIndex = 0;
  int _selectedCategoryIndex = 0;
  String _selectedSort = 'newest';
  bool _isListening = false;
  List<ProductModel> _allProducts = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    if (widget.initialQuery.trim().isNotEmpty) {
      _searchController.text = widget.initialQuery.trim();
    }
    _loadProducts();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      InterstitialAdService.showIfAvailable(context);
    });
  }

  @override
  void dispose() {
    _speech.stop();
    _searchController.dispose();
    super.dispose();
  }

  // Load products from Firestore
  Future<void> _loadProducts() async {
    try {
      setState(() => _isLoading = true);
      final products = await _firestoreService.getAllProducts();
      final currentUserId = _authService.currentUser?.uid;

      setState(() {
        _allProducts = currentUserId == null
            ? products
            : products
                .where((product) => product.sellerId != currentUserId)
                .toList();
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  // Filter products based on category and search query
  List<ProductModel> _getFilteredProducts() {
    final query = _searchController.text.trim().toLowerCase();
    final selectedCategory = _categories[_selectedCategoryIndex].toLowerCase();

    final products = _allProducts.where((product) {
      final productCategory = product.category.toLowerCase();
      final title = product.title.toLowerCase();

      final matchesCategory = selectedCategory == 'all' ||
          productCategory == selectedCategory ||
          (selectedCategory == 'clothes' && productCategory == 'clothing');
      final matchesQuery = query.isEmpty ||
          title.contains(query) ||
          product.description.toLowerCase().contains(query);

      // Buy screen shows items that are listed FOR SELL.
      return matchesCategory &&
          matchesQuery &&
          product.isAvailable &&
          product.listingType == ListingType.sell;
    }).toList();

    if (_selectedSort == 'price_low') {
      products.sort((a, b) => (a.price ?? 0).compareTo(b.price ?? 0));
    } else if (_selectedSort == 'price_high') {
      products.sort((a, b) => (b.price ?? 0).compareTo(a.price ?? 0));
    } else {
      products.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }

    return products;
  }

  Future<void> _toggleMicSearch() async {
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
          SnackBar(
            content: Text(
              '${AppStrings.voiceSearchErrorPrefix}${error.errorMsg}',
            ),
          ),
        );
      },
    );

    if (!available) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            AppStrings.microphonePermissionDeniedOrSpeechUnavailable,
          ),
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
          _searchController.text = result.recognizedWords.trim();
          _searchController.selection = TextSelection.collapsed(
            offset: _searchController.text.length,
          );
        });
      },
    );
  }

  Future<void> _openFilterSheet() async {
    String tempSort = _selectedSort;
    int tempCategoryIndex = _selectedCategoryIndex;

    final applied = await showModalBottomSheet<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Filters',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Sort by',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    RadioGroup<String>(
                      groupValue: tempSort,
                      onChanged: (value) {
                        if (value == null) return;
                        setModalState(() => tempSort = value);
                      },
                      child: const Column(
                        children: [
                          RadioListTile<String>(
                            value: 'newest',
                            title: Text('Newest'),
                          ),
                          RadioListTile<String>(
                            value: 'price_low',
                            title: Text('Price: Low to High'),
                          ),
                          RadioListTile<String>(
                            value: 'price_high',
                            title: Text('Price: High to Low'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Category',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 46,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _categories.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final selected = index == tempCategoryIndex;
                          return ChoiceChip(
                            label: Text(_categories[index]),
                            selected: selected,
                            onSelected: (_) {
                              setModalState(() => tempCategoryIndex = index);
                            },
                            showCheckmark: false,
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () => Navigator.of(context).pop(true),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.onPrimary,
                        ),
                        child: const Text('Apply Filters'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (applied == true) {
      setState(() {
        _selectedSort = tempSort;
        _selectedCategoryIndex = tempCategoryIndex;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxWidth = Responsive.maxContentWidth(context);
    final visibleItems = _getFilteredProducts();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: CampusPageAppBar(
        title: AppStrings.buy,
        showNotificationAction: true,
        trailingActions: [
          IconButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const MyOrdersScreen()),
              );
            },
            icon: const Icon(
              Icons.shopping_bag_outlined,
              color: AppColors.foreground,
            ),
            tooltip: AppStrings.myOrders,
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
              child: Padding(
              padding: UiMetrics.pageHorizontalPaddingOnly,
              child: Column(
                children: [
                  _SearchField(
                    controller: _searchController,
                    onChanged: (_) => setState(() {}),
                    onFilterTap: _openFilterSheet,
                    onMicTap: _toggleMicSearch,
                    isListening: _isListening,
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 40,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _categories.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 10),
                      itemBuilder: (context, index) {
                        final isSelected = index == _selectedCategoryIndex;
                        return ChoiceChip(
                          label: Text(_categories[index]),
                          selected: isSelected,
                          onSelected: (_) {
                            setState(() => _selectedCategoryIndex = index);
                          },
                          side: const BorderSide(color: AppColors.inputBorder),
                          labelStyle: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: isSelected
                                ? AppColors.surface
                                : AppColors.textSecondary,
                          ),
                          selectedColor: AppColors.textPrimary,
                          backgroundColor: AppColors.surface,
                          showCheckmark: false,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          visualDensity: VisualDensity.compact,
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Loading or error state
                  if (_isLoading)
                    const Expanded(
                      child: Center(
                        child: CircularProgressIndicator(),
                      ),
                    )
                  else if (_errorMessage != null)
                    Expanded(
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.error_outline,
                                size: 48, color: Colors.red),
                            const SizedBox(height: 16),
                            Text(
                              _errorMessage!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: _loadProducts,
                              child: const Text(AppStrings.retry),
                            ),
                          ],
                        ),
                      ),
                    )
                  else if (visibleItems.isEmpty)
                    Expanded(
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.shopping_bag_outlined,
                                size: 48, color: AppColors.textSecondary),
                            const SizedBox(height: 16),
                            const Text(
                              AppStrings.noItemsFound,
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              AppStrings.tryDifferentSearch,
                              style: TextStyle(
                                color: AppColors.textSecondary.withValues(
                                  alpha: 0.7,
                                ),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    Expanded(
                      child: GridView.builder(
                        itemCount: visibleItems.length,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 14,
                          crossAxisSpacing: 14,
                          childAspectRatio: 0.68,
                        ),
                        itemBuilder: (context, index) {
                          final product = visibleItems[index];
                          return _ProductCard(product: product);
                        },
                      ),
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

class _SearchField extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onFilterTap;
  final VoidCallback onMicTap;
  final bool isListening;

  const _SearchField({
    required this.controller,
    required this.onChanged,
    required this.onFilterTap,
    required this.onMicTap,
    required this.isListening,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: controller,
          onChanged: onChanged,
          decoration: InputDecoration(
            hintText: AppStrings.searchItems,
            prefixIcon:
                const Icon(Icons.search, color: AppColors.foregroundMuted),
            suffixIcon: SizedBox(
              width: 96,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: isListening
                        ? AppStrings.stopVoiceSearch
                        : AppStrings.startVoiceSearch,
                    onPressed: onMicTap,
                    icon: Icon(
                      isListening ? Icons.mic : Icons.mic_none,
                      color: isListening
                          ? AppColors.primary
                          : AppColors.foregroundMuted,
                      size: 20,
                    ),
                  ),
                  IconButton(
                    onPressed: onFilterTap,
                    icon: const Icon(Icons.tune,
                        color: AppColors.foregroundMuted, size: 20),
                  ),
                ],
              ),
            ),
            filled: true,
            fillColor: AppColors.surface,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
        if (isListening)
          const Padding(
            padding: EdgeInsets.only(top: 6, left: 8),
            child: Text(
              'Listening...',
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }
}

class _ProductCard extends StatelessWidget {
  final ProductModel product;

  const _ProductCard({required this.product});

  @override
  Widget build(BuildContext context) {
    // Get first image URL
    final imageUrl = product.imageUrls.isNotEmpty
        ? product.imageUrls.first
        : 'https://via.placeholder.com/600x600?text=${product.title}';
    final sellerName = (product.sellerInfo?['name'] as String?)?.trim();
    final displaySellerName =
        (sellerName != null && sellerName.isNotEmpty) ? sellerName : 'Seller';

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ProductDetailsScreen(product: product),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: AspectRatio(
                  aspectRatio: 1.25,
                  child: Image.network(
                    imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        color: AppColors.infoBox,
                        child: const Center(
                          child: Icon(
                            Icons.image_not_supported_outlined,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      );
                    },
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Container(
                        color: AppColors.infoBox,
                        child: const Center(
                          child: SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                product.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${product.category} • ${product.condition}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Rs. ${product.price?.toStringAsFixed(0) ?? '0'}',
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 56,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircleAvatar(
                          radius: 12,
                          backgroundColor: AppColors.infoBox,
                          child: Icon(
                            Icons.person,
                            size: 14,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          displaySellerName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
