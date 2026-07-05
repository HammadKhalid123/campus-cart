import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../constants/app_strings.dart';
import '../models/product_model.dart';
import '../models/user_model.dart';
import '../screens/payment_screen.dart';
import '../services/auth_service.dart';
import '../services/admob_interstitial_service.dart';
import '../utils/app_colors.dart';
import '../utils/responsive.dart';
import '../widgets/admob_banner_widget.dart';
import '../widgets/campus_page_app_bar.dart';
import '../services/firestore_service.dart';

class ProductDetailsScreen extends StatefulWidget {
  final ProductModel product;

  const ProductDetailsScreen({
    super.key,
    required this.product,
  });

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  static const MethodChannel _whatsappChannel =
      MethodChannel('campus_cart/whatsapp_share');

  final PageController _pageController = PageController();
  final _authService = AuthService();
  int _currentImageIndex = 0;
  UserModel? _sellerProfile;
  bool _isSellerLoading = true;
  bool _isOpeningChat = false;

  @override
  void initState() {
    super.initState();
    _loadSellerProfile();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      InterstitialAdService.showIfAvailable(context);
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadSellerProfile() async {
    try {
      final profile =
          await _authService.getUserProfile(uid: widget.product.sellerId);
      if (!mounted) return;
      setState(() {
        _sellerProfile = profile;
        _isSellerLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _sellerProfile = null;
        _isSellerLoading = false;
      });
    }
  }

  double? _parsePrice(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    final normalized = value.toString().replaceAll(RegExp(r'[^0-9.]'), '');
    if (normalized.isEmpty) return null;
    return double.tryParse(normalized);
  }

  String _valueOrNA(String? value) {
    if (value == null || value.trim().isEmpty) {
      return AppStrings.notProvided;
    }
    return value.trim();
  }

  String? _normalizeWhatsappNumber(String? rawNumber) {
    if (rawNumber == null || rawNumber.trim().isEmpty) {
      return null;
    }

    var value = rawNumber.trim();
    if (value.startsWith('+')) {
      value = value.substring(1);
    }
    if (value.startsWith('00')) {
      value = value.substring(2);
    }

    value = value.replaceAll(RegExp(r'[^0-9]'), '');
    if (value.isEmpty) return null;

    // Convert local Pakistan numbers like 03XXXXXXXXX to 923XXXXXXXXX.
    if (value.length == 11 && value.startsWith('0')) {
      value = '92${value.substring(1)}';
    }

    // Convert 10-digit local format 3XXXXXXXXX to 923XXXXXXXXX.
    if (value.length == 10 && value.startsWith('3')) {
      value = '92$value';
    }

    return value;
  }

  String _buildWhatsappMessage({
    required ProductModel product,
  }) {
    final lines = <String>[
      "Hi, I saw your item '${product.title}' on Campus Cart.",
      'Is it still available?',
      '',
      'Product: ${product.title}',
      'Price: Rs. ${(product.price ?? 0).toStringAsFixed(0)}',
      'Condition: ${product.condition}',
      '',
      'Product images are attached with this WhatsApp share.',
    ];

    return lines.join('\n');
  }

  Future<List<XFile>> _prepareWhatsappImageFiles({
    required ProductModel product,
  }) async {
    final files = <XFile>[];
    final imageUrls = product.imageUrls
        .where((url) => url.trim().isNotEmpty)
        .take(5)
        .toList(growable: false);

    for (var i = 0; i < imageUrls.length; i++) {
      final url = imageUrls[i].trim();
      try {
        final response = await http.get(Uri.parse(url));
        if (response.statusCode < 200 || response.statusCode >= 300) {
          continue;
        }

        final uri = Uri.parse(url);
        final hasExt =
            uri.pathSegments.isNotEmpty && uri.pathSegments.last.contains('.');
        final extension =
            hasExt ? '.${uri.pathSegments.last.split('.').last}' : '.jpg';

        final file = File(
          '${Directory.systemTemp.path}/campus_cart_${product.id}_${DateTime.now().millisecondsSinceEpoch}_$i$extension',
        );

        await file.writeAsBytes(response.bodyBytes, flush: true);
        files.add(XFile(file.path));
      } catch (_) {
        continue;
      }
    }

    return files;
  }

  Future<bool> _openWhatsAppWithImages({
    required String normalizedPhone,
    required String message,
    required List<String> imagePaths,
  }) async {
    if (!Platform.isAndroid) return false;

    try {
      final result = await _whatsappChannel.invokeMethod<bool>(
        'shareToWhatsApp',
        {
          'phone': normalizedPhone,
          'message': message,
          'imagePaths': imagePaths,
        },
      );
      return result == true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _launchWhatsAppTextChat({
    required String normalizedPhone,
    required String message,
  }) async {
    final chatUri = Uri(
      scheme: 'https',
      host: 'wa.me',
      path: normalizedPhone,
      queryParameters: {'text': message},
    );

    final opened = await launchUrl(
      chatUri,
      mode: LaunchMode.externalApplication,
    );

    if (!opened) {
      throw Exception(AppStrings.whatsappNotInstalled);
    }
  }

  Future<void> _showFullScreenImageViewer({
    required List<String> imageUrls,
    required int initialIndex,
  }) async {
    final controller = PageController(initialPage: initialIndex);
    var currentIndex = initialIndex;

    await showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.92),
      builder: (dialogContext) {
        return Dialog(
          insetPadding: EdgeInsets.zero,
          backgroundColor: Colors.transparent,
          child: StatefulBuilder(
            builder: (context, setDialogState) {
              return Stack(
                children: [
                  Positioned.fill(
                    child: PageView.builder(
                      controller: controller,
                      itemCount: imageUrls.length,
                      onPageChanged: (index) {
                        currentIndex = index;
                        setDialogState(() {});
                      },
                      itemBuilder: (context, index) {
                        return Center(
                          child: InteractiveViewer(
                            minScale: 1,
                            maxScale: 3,
                            child: Image.network(
                              imageUrls[index],
                              fit: BoxFit.contain,
                              errorBuilder: (context, _, __) {
                                return const Icon(
                                  Icons.image_not_supported_outlined,
                                  size: 56,
                                  color: Colors.white70,
                                );
                              },
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  Positioned(
                    top: 24,
                    right: 16,
                    child: SafeArea(
                      child: IconButton(
                        onPressed: () => Navigator.of(dialogContext).pop(),
                        icon: const Icon(
                          Icons.close,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  if (imageUrls.length > 1)
                    Positioned(
                      bottom: 18,
                      left: 0,
                      right: 0,
                      child: SafeArea(
                        top: false,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(imageUrls.length, (index) {
                            final active = index == currentIndex;
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              width: active ? 16 : 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: active ? Colors.white : Colors.white54,
                                borderRadius: BorderRadius.circular(10),
                              ),
                            );
                          }),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        );
      },
    );

    controller.dispose();
  }

  Future<void> _openWhatsAppChat({
    required ProductModel product,
    required String? sellerPhone,
    required String sellerName,
  }) async {
    if (_isOpeningChat) return;

    setState(() => _isOpeningChat = true);

    try {
      final currentUser = _authService.currentUser;
      if (currentUser == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please login to open chat')),
        );
        return;
      }

      final firestoreService = FirestoreService();

      // ✅ CRITICAL: Use createOrGetChatThread with product ID
      // This creates UNIQUE thread per product
      final threadId = await firestoreService.createOrGetChatThread(
        productId: product.id,
        buyerId: currentUser.uid,
        sellerId: widget.product.sellerId,
        productTitle: product.title,
        buyerName: currentUser.displayName ??
            'User', // Buyer ka name (Abdullah agar Abdullah hai)
        sellerName: sellerName, // Seller ka name (jis se chat ho rahi hai)
      );

      // ✅ Send auto-message ONLY to this specific seller
      final autoMessage =
          "📱 Started WhatsApp chat about '${product.title}'. Is this item available?";

      await firestoreService.sendChatMessage(
        threadId: threadId,
        senderId: currentUser.uid,
        receiverId: widget.product.sellerId, // ✅ This is correct seller
        senderName: currentUser.displayName ?? 'User',
        text: autoMessage,
        imageUrls: [],
      );

      // ✅ Open WhatsApp
      final files = await _prepareWhatsappImageFiles(product: product);
      if (files.isNotEmpty) {
        final message = _buildWhatsappMessage(product: product);
        final normalizedPhone = _normalizeWhatsappNumber(sellerPhone);

        if (normalizedPhone != null) {
          final opened = await _openWhatsAppWithImages(
            normalizedPhone: normalizedPhone,
            message: message,
            imagePaths: files.map((file) => file.path).toList(growable: false),
          );
          if (opened) return;
        }

        await Share.shareXFiles(
          files,
          text: message,
        );
        return;
      }

      final normalizedPhone = _normalizeWhatsappNumber(sellerPhone);
      if (normalizedPhone == null) {
        throw Exception(AppStrings.sellerWhatsappUnavailable);
      }

      await _launchWhatsAppTextChat(
        normalizedPhone: normalizedPhone,
        message: _buildWhatsappMessage(product: product),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isOpeningChat = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final maxWidth = Responsive.maxContentWidth(context);

    final imageUrls = product.imageUrls.isNotEmpty
        ? product.imageUrls
        : [
            'https://via.placeholder.com/900x600?text=${Uri.encodeComponent(product.title)}',
          ];

    final usageInfo = (product.sellerInfo?['usagePeriod'] as String?)?.trim();
    final sellerName =
        ((product.sellerInfo?['name'] as String?)?.trim().isNotEmpty == true)
            ? (product.sellerInfo?['name'] as String).trim()
            : _sellerProfile?.fullName;
    final sellerHostel =
        ((product.sellerInfo?['hostel'] as String?)?.trim().isNotEmpty == true)
            ? (product.sellerInfo?['hostel'] as String).trim()
            : _sellerProfile?.hostelName;
    final sellerYear =
        ((product.sellerInfo?['year'] as String?)?.trim().isNotEmpty == true)
            ? (product.sellerInfo?['year'] as String).trim()
            : _sellerProfile?.academicYear;
    final sellerCourse =
        ((product.sellerInfo?['course'] as String?)?.trim().isNotEmpty == true)
            ? (product.sellerInfo?['course'] as String).trim()
            : _sellerProfile?.course;
    final sellerPhone = ((product.sellerInfo?['whatsappNumber'] as String?)
                ?.trim()
                .isNotEmpty ==
            true)
        ? (product.sellerInfo?['whatsappNumber'] as String).trim()
        : _sellerProfile?.whatsappNumber;
    final originalPriceRaw = product.sellerInfo?['originalPrice'];
    final originalPrice = _parsePrice(originalPriceRaw);
    final currentPrice = product.price ?? 0;
    final savings = (originalPrice != null && originalPrice > currentPrice)
        ? originalPrice - currentPrice
        : null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const CampusPageAppBar(
        title: AppStrings.itemDetails,
        showNotificationAction: true,
        trailingActions: [SizedBox(width: 4)],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(14, 6, 14, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: AspectRatio(
                            aspectRatio: 1.2,
                            child: Stack(
                              alignment: Alignment.bottomCenter,
                              children: [
                                PageView.builder(
                                  controller: _pageController,
                                  itemCount: imageUrls.length,
                                  onPageChanged: (index) {
                                    setState(() => _currentImageIndex = index);
                                  },
                                  itemBuilder: (context, index) {
                                    return GestureDetector(
                                      onTap: () => _showFullScreenImageViewer(
                                        imageUrls: imageUrls,
                                        initialIndex: index,
                                      ),
                                      child: Image.network(
                                        imageUrls[index],
                                        fit: BoxFit.cover,
                                        errorBuilder: (context, _, __) {
                                          return Container(
                                            color: AppColors.infoBox,
                                            child: const Center(
                                              child: Icon(
                                                Icons
                                                    .image_not_supported_outlined,
                                                size: 34,
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    );
                                  },
                                ),
                                if (imageUrls.length > 1)
                                  Positioned(
                                    bottom: 8,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: List.generate(imageUrls.length,
                                          (index) {
                                        final active =
                                            index == _currentImageIndex;
                                        return AnimatedContainer(
                                          duration:
                                              const Duration(milliseconds: 200),
                                          margin: const EdgeInsets.symmetric(
                                              horizontal: 3),
                                          width: active ? 16 : 8,
                                          height: 8,
                                          decoration: BoxDecoration(
                                            color: active
                                                ? AppColors.primary
                                                : Colors.white70,
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                        );
                                      }),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          product.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${product.category} • ${product.condition}',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Rs. ${currentPrice.toStringAsFixed(0)}',
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            height: 1,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.inputBorder),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                AppStrings.itemDetailsTitle,
                                style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                product.description,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 14,
                                  height: 1.35,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.inputBorder),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                AppStrings.conditionAndUsage,
                                style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Used for: ${_valueOrNA(usageInfo)}',
                                style: const TextStyle(
                                  color: Color(0xFF5B8C96),
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Condition: ${product.condition}',
                                style: const TextStyle(
                                  color: Color(0xFF5B8C96),
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.inputBorder),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                AppStrings.priceComparison,
                                style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Original Price: ${originalPrice != null ? 'Rs. ${originalPrice.toStringAsFixed(0)}' : 'Not provided'}',
                                style: const TextStyle(
                                  color: Color(0xFF5B8C96),
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Current Price: Rs. ${currentPrice.toStringAsFixed(0)}',
                                style: const TextStyle(
                                  color: Color(0xFF5B8C96),
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'You Save: ${savings != null ? 'Rs. ${savings.toStringAsFixed(0)}' : 'N/A'}',
                                style: const TextStyle(
                                  color: Color(0xFF5B8C96),
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.accentSoft,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.inputBorder),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      AppStrings.sellerInfo,
                                      style: TextStyle(
                                        color: AppColors.textPrimary,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 16,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Name: ${_valueOrNA(sellerName)}',
                                      style: const TextStyle(
                                        color: AppColors.textPrimary,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Hostel: ${_valueOrNA(sellerHostel)}',
                                      style: const TextStyle(
                                        color: AppColors.textPrimary,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Year: ${_valueOrNA(sellerYear)}',
                                      style: const TextStyle(
                                        color: AppColors.textPrimary,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Course: ${_valueOrNA(sellerCourse)}',
                                      style: const TextStyle(
                                        color: AppColors.textPrimary,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Phone: ${_valueOrNA(sellerPhone)}',
                                      style: const TextStyle(
                                        color: AppColors.textPrimary,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 14,
                                      ),
                                    ),
                                    if (_isSellerLoading)
                                      const Padding(
                                        padding: EdgeInsets.only(top: 6),
                                        child: SizedBox(
                                          width: 14,
                                          height: 14,
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              const CircleAvatar(
                                radius: 26,
                                backgroundColor: AppColors.infoBox,
                                child: Icon(
                                  Icons.person,
                                  size: 34,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const AdMobBannerWidget(
                  adUnitId: 'ca-app-pub-3940256099942544/6300978111',
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.inputBorder)),
          ),
          child: Row(
            children: [
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  onPressed: _isOpeningChat
                      ? null
                      : () => _openWhatsAppChat(
                            product: product,
                            sellerPhone: sellerPhone,
                            sellerName: sellerName ?? 'Seller',
                          ),
                  child: _isOpeningChat
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Text(AppStrings.chat),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => PaymentScreen(product: product),
                      ),
                    );
                  },
                  child: const Text(AppStrings.buy),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
