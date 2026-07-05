import 'package:flutter/material.dart';

import '../models/product_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../utils/app_colors.dart';
import '../utils/responsive.dart';
import '../utils/ui_metrics.dart';
import 'product_details_screen.dart';

class MyListingsScreen extends StatefulWidget {
  const MyListingsScreen({super.key});

  @override
  State<MyListingsScreen> createState() => _MyListingsScreenState();
}

class _MyListingsScreenState extends State<MyListingsScreen> {
  final _authService = AuthService();
  final _firestoreService = FirestoreService();

  List<ProductModel> _products = [];
  int _selectedTypeTabIndex = 0;
  bool _isLoading = true;
  String? _errorMessage;

  static const List<ListingType> _typeTabs = [
    ListingType.sell,
    ListingType.rent,
    ListingType.exchange,
  ];

  IconData _listingTypeIcon(ListingType type) {
    switch (type) {
      case ListingType.sell:
        return Icons.sell_outlined;
      case ListingType.rent:
        return Icons.home_work_outlined;
      case ListingType.exchange:
        return Icons.swap_horiz_outlined;
      case ListingType.buy:
        return Icons.shopping_bag_outlined;
    }
  }

  @override
  void initState() {
    super.initState();
    _loadListings();
  }

  Future<void> _loadListings() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final currentUser = _authService.currentUser;
      if (currentUser == null) {
        throw Exception('Please sign in again');
      }

      final products = await _firestoreService.getProductsBySeller(
        sellerId: currentUser.uid,
      );

      if (!mounted) return;
      setState(() {
        _products = products;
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

  String _listingTypeLabel(ListingType type) {
    switch (type) {
      case ListingType.sell:
        return 'Sell';
      case ListingType.rent:
        return 'Rent';
      case ListingType.exchange:
        return 'Exchange';
      case ListingType.buy:
        return 'Buy';
    }
  }

  String _priceLabel(ProductModel product) {
    if (product.listingType == ListingType.exchange) {
      final wantedItem = (product.exchangeWantedItem ?? '').trim();
      if (wantedItem.isNotEmpty) {
        return 'Wanted: $wantedItem';
      }
      return 'Exchange listing';
    }

    if (product.listingType == ListingType.rent &&
        product.rentalPrice != null &&
        product.rentalPrice!.trim().isNotEmpty) {
      final duration = (product.rentalDuration ?? '').trim();
      if (duration.isEmpty) {
        return 'Rs. ${product.rentalPrice}';
      }
      return 'Rs. ${product.rentalPrice} / $duration';
    }

    final price = product.price;
    if (price == null) return 'Price not set';
    return 'Rs. ${price.toStringAsFixed(0)}';
  }

  List<ProductModel> get _filteredProducts {
    final selectedType = _typeTabs[_selectedTypeTabIndex];
    return _products
        .where((product) => product.listingType == selectedType)
        .toList();
  }

  Future<void> _deleteListing(ProductModel product) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: const RoundedRectangleBorder(
            borderRadius: UiMetrics.smallBorderRadius,
          ),
          backgroundColor: AppColors.surface,
          title: const Text('Delete Listing', style: TextStyle(color: AppColors.textPrimary)),
          content: Text('Delete "${product.title}" permanently?', style: const TextStyle(color: AppColors.textSecondary)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel', style: TextStyle(color: AppColors.textPrimary)),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Delete', style: TextStyle(color: AppColors.primary)),
            ),
          ],
        );
      },
    );

    if (!mounted) return;
    if (confirm != true) return;

    final removeIndex = _products.indexWhere((item) => item.id == product.id);
    if (removeIndex < 0) return;

    setState(() {
      _products.removeAt(removeIndex);
    });

    var undoRequested = false;

    ScaffoldMessenger.of(context).clearSnackBars();
    final snackBarController = ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('"${product.title}" removed'),
        backgroundColor: AppColors.primary,
        duration: const Duration(seconds: 2),
        action: SnackBarAction(
          label: 'UNDO',
          textColor: AppColors.onPrimary,
          onPressed: () {
            undoRequested = true;
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
          },
        ),
      ),
    );

    snackBarController.closed.then((closeReason) async {
      if (undoRequested || closeReason == SnackBarClosedReason.action) {
        if (mounted) {
          setState(() {
            _products.insert(removeIndex, product);
          });
        }
        return;
      }

      try {
        await _firestoreService.deleteProduct(productId: product.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Listing deleted successfully'),
              backgroundColor: AppColors.primary,
              duration: Duration(seconds: 2),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          setState(() {
            _products.insert(removeIndex, product);
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(e.toString().replaceAll('Exception: ', '')),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    });
  }

  Future<void> _editListing(ProductModel product) async {
    final titleController = TextEditingController(text: product.title);
    final descriptionController = TextEditingController(text: product.description);
    final categoryController = TextEditingController(text: product.category);
    final priceController = TextEditingController(
      text: product.price != null ? product.price!.toStringAsFixed(0) : '',
    );
    final rentalPriceController = TextEditingController(
      text: product.rentalPrice ?? '',
    );
    final rentalDurationController = TextEditingController(
      text: product.rentalDuration ?? '',
    );
    final exchangeWantedItemController = TextEditingController(
      text: product.exchangeWantedItem ?? '',
    );

    String selectedCondition = product.condition;
    bool isAvailable = product.isAvailable;
    bool isSaving = false;
    String? formError;

    final updated = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            Future<void> save() async {
              final title = titleController.text.trim();
              final description = descriptionController.text.trim();
              final category = categoryController.text.trim();

              if (title.isEmpty) {
                setSheetState(() => formError = 'Title is required');
                return;
              }
              if (description.isEmpty) {
                setSheetState(() => formError = 'Description is required');
                return;
              }
              if (category.isEmpty) {
                setSheetState(() => formError = 'Category is required');
                return;
              }

              final updates = <String, dynamic>{
                'title': title,
                'description': description,
                'category': category,
                'condition': selectedCondition,
                'isAvailable': isAvailable,
              };

              if (product.listingType == ListingType.rent) {
                final rentalPrice = rentalPriceController.text.trim();
                final rentalDuration = rentalDurationController.text.trim();

                if (rentalPrice.isEmpty) {
                  setSheetState(() => formError = 'Rental price is required');
                  return;
                }

                updates['rentalPrice'] = rentalPrice;
                updates['rentalDuration'] = rentalDuration;
              } else if (product.listingType == ListingType.exchange) {
                final wantedItem = exchangeWantedItemController.text.trim();
                if (wantedItem.isEmpty) {
                  setSheetState(() => formError = 'Wanted item is required');
                  return;
                }
                updates['exchangeWantedItem'] = wantedItem;
                updates['price'] = null;
                updates['rentalPrice'] = null;
                updates['rentalDuration'] = null;
              } else {
                final parsedPrice = double.tryParse(priceController.text.trim());
                if (parsedPrice == null) {
                  setSheetState(() => formError = 'Valid price is required');
                  return;
                }
                updates['price'] = parsedPrice;
              }

              setSheetState(() {
                isSaving = true;
                formError = null;
              });

              try {
                await _firestoreService.updateProduct(
                  productId: product.id,
                  updates: updates,
                );

                if (!context.mounted) return;
                Navigator.of(context).pop(true);
              } catch (e) {
                setSheetState(() {
                  formError = e.toString().replaceAll('Exception: ', '');
                  isSaving = false;
                });
              }
            }

            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: MediaQuery.of(context).viewInsets.bottom + 16,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Edit Listing',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (formError != null)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.red.shade100,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.red.shade200),
                        ),
                        child: Text(
                          formError!,
                          style: const TextStyle(color: Colors.red),
                        ),
                      ),
                    TextField(
                      controller: titleController,
                      enabled: !isSaving,
                      decoration: _inputDecoration('Title'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: categoryController,
                      enabled: !isSaving,
                      decoration: _inputDecoration('Category'),
                    ),
                    const SizedBox(height: 10),
                    if (product.listingType == ListingType.rent) ...[
                      TextField(
                        controller: rentalPriceController,
                        enabled: !isSaving,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: _inputDecoration('Rental Price'),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: rentalDurationController,
                        enabled: !isSaving,
                        decoration: _inputDecoration('Rental Duration'),
                      ),
                    ] else if (product.listingType == ListingType.exchange) ...[
                      TextField(
                        controller: exchangeWantedItemController,
                        enabled: !isSaving,
                        decoration: _inputDecoration('Wanted Item'),
                      ),
                    ] else ...[
                      TextField(
                        controller: priceController,
                        enabled: !isSaving,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: _inputDecoration('Price'),
                      ),
                    ],
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: selectedCondition,
                      decoration: _inputDecoration('Condition'),
                      items: const [
                        DropdownMenuItem(value: 'New', child: Text('New')),
                        DropdownMenuItem(
                          value: 'Like New',
                          child: Text('Like New'),
                        ),
                        DropdownMenuItem(value: 'Good', child: Text('Good')),
                        DropdownMenuItem(value: 'Fair', child: Text('Fair')),
                      ],
                      onChanged: isSaving
                          ? null
                          : (value) {
                              if (value != null) {
                                setSheetState(() => selectedCondition = value);
                              }
                            },
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Listing is active'),
                      value: isAvailable,
                      onChanged: isSaving
                          ? null
                          : (value) {
                              setSheetState(() => isAvailable = value);
                            },
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: descriptionController,
                      enabled: !isSaving,
                      minLines: 3,
                      maxLines: 5,
                      decoration: _inputDecoration('Description'),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: isSaving
                                ? null
                                : () => Navigator.of(context).pop(false),
                            child: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: isSaving ? null : save,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: AppColors.onPrimary,
                            ),
                            child: Text(isSaving ? 'Saving...' : 'Save Changes'),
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
      },
    );

    titleController.dispose();
    descriptionController.dispose();
    categoryController.dispose();
    priceController.dispose();
    rentalPriceController.dispose();
    rentalDurationController.dispose();
    exchangeWantedItemController.dispose();

    if (updated == true) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Listing updated successfully'),
          backgroundColor: AppColors.primary,
        ),
      );
      await _loadListings();
    }
  }

  InputDecoration _inputDecoration(String hintText) {
    return InputDecoration(
      hintText: hintText,
      filled: true,
      fillColor: AppColors.surface,
      border: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(color: AppColors.inputBorder),
      ),
      enabledBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(color: AppColors.inputBorder),
      ),
      contentPadding: UiMetrics.fieldContentPadding,
    );
  }

  @override
  Widget build(BuildContext context) {
    final maxWidth = Responsive.maxContentWidth(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.transparent,
        elevation: 0,
        title: const Text(
          'My Listings',
          style: TextStyle(
            color: AppColors.foreground,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _loadListings,
            icon: const Icon(Icons.refresh, color: AppColors.foreground),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: RefreshIndicator(
              onRefresh: _loadListings,
              child: _buildContent(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return ListView(
        padding: UiMetrics.pagePadding,
        children: [
          const Icon(Icons.error_outline, color: Colors.red, size: 48),
          const SizedBox(height: 12),
          Text(
            _errorMessage!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: _loadListings,
            child: const Text('Retry'),
          ),
        ],
      );
    }

    if (_products.isEmpty) {
      return ListView(
        padding: UiMetrics.pagePadding,
        children: const [
          Icon(Icons.inventory_2_outlined,
              color: AppColors.textSecondary, size: 48),
          SizedBox(height: 12),
          Text(
            'You have no listings yet',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      );
    }

    final filteredProducts = _filteredProducts;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            UiMetrics.pageHorizontalPadding,
            UiMetrics.itemSpacing,
            UiMetrics.pageHorizontalPadding,
            UiMetrics.labelSpacing,
          ),
          child: Row(
            children: List.generate(_typeTabs.length, (index) {
              final type = _typeTabs[index];
              final selected = _selectedTypeTabIndex == index;
              final count =
                  _products.where((p) => p.listingType == type).length;

              return Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _selectedTypeTabIndex = index),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    margin: EdgeInsets.only(left: index == 0 ? 0 : 8),
                    padding: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color:
                              selected ? AppColors.primary : Colors.transparent,
                          width: 3,
                        ),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _listingTypeIcon(type),
                          size: 18,
                          color: selected
                              ? AppColors.textPrimary
                              : AppColors.textSecondary,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_listingTypeLabel(type)} ($count)',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: selected
                                ? AppColors.textPrimary
                                : AppColors.textSecondary,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
        const Divider(
          height: 1,
          thickness: 1,
          color: AppColors.inputBorder,
        ),
        Expanded(
          child: filteredProducts.isEmpty
              ? ListView(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                  children: [
                    const Icon(
                      Icons.inventory_2_outlined,
                      color: AppColors.textSecondary,
                      size: 48,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'No ${_listingTypeLabel(_typeTabs[_selectedTypeTabIndex]).toLowerCase()} listings yet',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                )
              : ListView.separated(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  itemCount: filteredProducts.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final product = filteredProducts[index];
                    final imageUrl = product.imageUrls.isNotEmpty
                        ? product.imageUrls.first
                        : 'https://via.placeholder.com/600x600?text=${Uri.encodeComponent(product.title)}';

                    return Material(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ProductDetailsScreen(
                                product: product,
                              ),
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.inputBorder),
                          ),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: SizedBox(
                                  width: 86,
                                  height: 86,
                                  child: Image.network(
                                    imageUrl,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Container(
                                      color: AppColors.infoBox,
                                      child: const Icon(
                                        Icons.image_not_supported_outlined,
                                      ),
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
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${product.category} • ${_listingTypeLabel(product.listingType)}',
                                      style: const TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      _priceLabel(product),
                                      style: const TextStyle(
                                        color: AppColors.textPrimary,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: product.isAvailable
                                            ? const Color(0xFFE6F7ED)
                                            : const Color(0xFFFFE9E9),
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        product.isAvailable
                                            ? 'Active'
                                            : 'Not Available',
                                        style: TextStyle(
                                          color: product.isAvailable
                                              ? const Color(0xFF1E7E34)
                                              : const Color(0xFFB3261E),
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Column(
                                children: [
                                  IconButton(
                                    tooltip: 'Edit Listing',
                                    icon: const Icon(Icons.edit_outlined),
                                    onPressed: () => _editListing(product),
                                  ),
                                  IconButton(
                                    tooltip: 'Delete Listing',
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      color: Colors.red,
                                    ),
                                    onPressed: () => _deleteListing(product),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
