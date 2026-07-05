import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../constants/app_strings.dart';
import '../models/product_model.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../utils/app_colors.dart';
import '../utils/bottom_nav_helper.dart';
import '../utils/ui_metrics.dart';
import '../utils/responsive.dart';
import '../services/admob_interstitial_service.dart';
import 'available_for_exchange_screen.dart';
import 'buy_screen.dart';
import 'help_support_screen.dart';
import 'my_exchange_screen.dart';
import 'my_listings_screen.dart';
import 'notifications_screen.dart';
import 'my_orders_screen.dart';
import 'rent_screen.dart';
import '../screens/sell_screen.dart';
import 'splash_screen.dart';
import '../widgets/campus_bottom_nav_bar.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  final _searchController = TextEditingController();
  final _authService = AuthService();
  final _firestoreService = FirestoreService();
  final _speech = stt.SpeechToText();
  final _rentedItemsController = PageController(viewportFraction: 0.62);

  final int _selectedNavIndex = 0;
  UserModel? _user;
  List<ProductModel> _topRentedItems = [];
  Map<String, int> _rentalCountsByProduct = {};
  bool _isListening = false;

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
    _rentedItemsController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openBuyWithSearch() async {
    final query = _searchController.text.trim();
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BuyScreen(initialQuery: query),
      ),
    );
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
          content: Text(AppStrings.voiceSearchUnavailable),
        ),
      );
      return;
    }

    setState(() => _isListening = true);

    await _speech.listen(
      listenOptions: stt.SpeechListenOptions(
        listenMode: stt.ListenMode.search,
        partialResults: true,
        cancelOnError: true,
      ),
      onResult: (result) {
        final text = result.recognizedWords.trim();
        if (!mounted || text.isEmpty) return;
        setState(() {
          _searchController.text = text;
        });
      },
      onSoundLevelChange: (_) {},
    );

    Future<void>.delayed(const Duration(seconds: 5), () async {
      if (!_isListening) return;
      await _speech.stop();
      if (!mounted) return;
      setState(() => _isListening = false);
    });
  }

  Future<void> _loadData() async {
    final currentUser = _authService.currentUser;
    if (currentUser == null) {
      return;
    }

    try {
      final profile = await _authService.getUserProfile(uid: currentUser.uid);
      if (!mounted) return;

      setState(() {
        _user = profile;
      });
    } catch (_) {
      // Keep fallback header values when profile read fails.
    }

    try {
      final products = await _firestoreService.getAllProducts();

      final rentProducts = products
          .where((product) => product.listingType == ListingType.rent)
          .toList();

      final rentalCounts =
          await _firestoreService.getAcceptedRentalCountsByProduct(
        productIds: rentProducts.map((product) => product.id).toList(),
      );

      final rentedItems = rentProducts
          .where((product) => (rentalCounts[product.id] ?? 0) > 0)
          .toList()
        ..sort(
          (a, b) =>
              (rentalCounts[b.id] ?? 0).compareTo(rentalCounts[a.id] ?? 0),
        );

      if (!mounted) return;

      setState(() {
        _rentalCountsByProduct = rentalCounts;
        _topRentedItems = rentedItems.take(4).toList();
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _rentalCountsByProduct = {};
        _topRentedItems = [];
      });
    }
  }

  void _handleActionTap(String action) {
    if (action == AppStrings.buy) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const BuyScreen()),
      );
      return;
    }

    if (action == AppStrings.sell) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const SellScreen()),
      );
      return;
    }

    if (action == AppStrings.rent) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const RentScreen()),
      );
      return;
    }

    if (action == AppStrings.exchange) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const AvailableForExchangeScreen()),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$action screen coming soon'),
        backgroundColor: AppColors.primary,
      ),
    );
  }

  Future<void> _openMyListings() async {
    Navigator.of(context).pop();
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const MyListingsScreen()),
    );
  }

  Future<void> _openMyExchange() async {
    Navigator.of(context).pop();
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const MyExchangeScreen()),
    );
  }

  Future<void> _openMyOrders() async {
    Navigator.of(context).pop();
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const MyOrdersScreen()),
    );
  }

  Future<void> _openHelpSupport() async {
    Navigator.of(context).pop();
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const HelpSupportScreen()),
    );
  }

  Future<void> _logout() async {
    Navigator.of(context).pop();

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: const RoundedRectangleBorder(
            borderRadius: UiMetrics.smallBorderRadius,
          ),
          backgroundColor: AppColors.surface,
          title: const Text(AppStrings.logout,
              style: TextStyle(color: AppColors.textPrimary)),
          content: const Text(AppStrings.logoutConfirmation,
              style: TextStyle(color: AppColors.textSecondary)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text(AppStrings.cancel,
                  style: TextStyle(color: AppColors.textPrimary)),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text(AppStrings.logout,
                  style: TextStyle(color: AppColors.primary)),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    try {
      await _authService.signOut();
      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const SplashScreen()),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceAll('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxWidth = Responsive.maxContentWidth(context);
    final displayName = _user?.fullName ?? 'User Name';
    final displayPhone = (_user?.whatsappNumber ?? '').trim();
    const universityName = 'University of Engineering and Technology';

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.background,
      drawer: _HomeDrawer(
        user: _user,
        userEmail: _authService.currentUser?.email,
        userPhone: _user?.whatsappNumber,
        onMyListingsTap: _openMyListings,
        onMyOrdersTap: _openMyOrders,
        onMyExchangeTap: _openMyExchange,
        onHelpSupportTap: _openHelpSupport,
        onLogoutTap: _logout,
      ),
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        toolbarHeight: 84,
        automaticallyImplyLeading: false,
        leading: IconButton(
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
          icon: const Icon(Icons.menu, color: AppColors.onPrimary),
        ),
        titleSpacing: 12,
        title: Row(
          children: [
            SizedBox(
              width: 38,
              height: 38,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          Colors.white.withValues(alpha: 0.95),
                          Colors.white.withValues(alpha: 0.3),
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.55, 1.0],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.white.withValues(alpha: 0.75),
                          blurRadius: 18,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                  ),
                  Image.asset(
                    'assets/branding/uet_logo.png',
                    width: 30,
                    height: 30,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) {
                      return const Icon(Icons.school,
                          color: AppColors.onPrimary);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.onPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    displayPhone.isNotEmpty
                        ? '$universityName • $displayPhone'
                        : universityName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFFE7EBFF),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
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
                      builder: (_) => const NotificationsScreen(),
                    ),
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
        ],
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _openBuyWithSearch(),
                    decoration: InputDecoration(
                      hintText: AppStrings.homeSearchHint,
                      prefixIcon: const Icon(Icons.search,
                          color: AppColors.foregroundMuted),
                      suffixIcon: IconButton(
                        onPressed: _toggleVoiceSearch,
                        icon: Icon(
                          _isListening ? Icons.mic : Icons.mic_none,
                          color: _isListening
                              ? const Color(0xFF2E8FA3)
                              : AppColors.foregroundMuted,
                        ),
                      ),
                      filled: true,
                      fillColor: AppColors.surface,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 14),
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
                  const SizedBox(height: 16),
                  GridView.count(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.35,
                    physics: const NeverScrollableScrollPhysics(),
                    shrinkWrap: true,
                    children: [
                      _HomeActionCard(
                        icon: Icons.shopping_cart_outlined,
                        label: AppStrings.buy,
                        onTap: () => _handleActionTap(AppStrings.buy),
                      ),
                      _HomeActionCard(
                        icon: Icons.sell_outlined,
                        label: AppStrings.sell,
                        onTap: () => _handleActionTap(AppStrings.sell),
                      ),
                      _HomeActionCard(
                        icon: Icons.access_time,
                        label: AppStrings.rent,
                        onTap: () => _handleActionTap(AppStrings.rent),
                      ),
                      _HomeActionCard(
                        icon: Icons.swap_horiz,
                        label: AppStrings.exchange,
                        onTap: () => _handleActionTap(AppStrings.exchange),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    AppStrings.mostRentedItems,
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_topRentedItems.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 20),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.inputBorder),
                      ),
                      child: const Text(
                        'No completed rentals yet.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    )
                  else
                    Column(
                      children: [
                        for (int i = 0; i < _topRentedItems.length; i += 2) ...[
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: _RentedItemCard(
                                  product: _topRentedItems[i],
                                  rentedCount: _rentalCountsByProduct[_topRentedItems[i].id] ?? 0,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: (i + 1 < _topRentedItems.length)
                                    ? _RentedItemCard(
                                        product: _topRentedItems[i + 1],
                                        rentedCount: _rentalCountsByProduct[_topRentedItems[i + 1].id] ?? 0,
                                      )
                                    : const SizedBox.shrink(),
                              ),
                            ],
                          ),
                          if (i + 2 < _topRentedItems.length) const SizedBox(height: 12),
                        ],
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

class _HomeActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _HomeActionCard({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.inputBorder),
          ),
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: AppColors.accentSoft,
                ),
                child: Icon(icon, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RentedItemCard extends StatelessWidget {
  final ProductModel product;
  final int rentedCount;

  const _RentedItemCard({
    required this.product,
    required this.rentedCount,
  });

  @override
  Widget build(BuildContext context) {
    final image = product.imageUrls.isNotEmpty
        ? product.imageUrls.first
        : 'https://via.placeholder.com/600x600?text=${Uri.encodeComponent(product.title)}';

    return Container(
      // ❌ height: 200,  <-- YEH HATA DO
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.inputBorder),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min, // 🔥 IMPORTANT FIX
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 🖼 IMAGE (FIXED HEIGHT → NO OVERFLOW)
          ClipRRect(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(16),
              topRight: Radius.circular(16),
            ),
            child: SizedBox(
              height: 110, // 🔥 FIXED HEIGHT (consistent cards, prevented overflow)
              width: double.infinity,
              child: Image.network(
                image,
                fit: BoxFit.cover,
                cacheHeight: 400,
                cacheWidth: 400,
                errorBuilder: (_, __, ___) => Container(
                  color: AppColors.infoBox,
                  child: const Center(
                    child: Icon(Icons.image_not_supported_outlined),
                  ),
                ),
              ),
            ),
          ),

          // 📄 TEXT SECTION
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.title,
                  maxLines: 1, // ✅ 2 ki jagah 1 line
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Rented $rentedCount times',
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
    );
  }
}

class _HomeDrawer extends StatelessWidget {
  final UserModel? user;
  final String? userEmail;
  final String? userPhone;
  final VoidCallback onMyListingsTap;
  final VoidCallback onMyOrdersTap;
  final VoidCallback onMyExchangeTap;
  final VoidCallback onHelpSupportTap;
  final VoidCallback onLogoutTap;

  const _HomeDrawer({
    required this.user,
    required this.userEmail,
    required this.userPhone,
    required this.onMyListingsTap,
    required this.onMyOrdersTap,
    required this.onMyExchangeTap,
    required this.onHelpSupportTap,
    required this.onLogoutTap,
  });

  @override
  Widget build(BuildContext context) {
    final name = user?.fullName.trim().isNotEmpty == true
        ? user!.fullName
        : 'Campus User';
    final email = (userEmail ?? '').trim().isNotEmpty ? userEmail! : 'No email';
    final phone = (userPhone ?? '').trim().isNotEmpty
        ? userPhone!.trim()
        : 'No phone number';

    return Drawer(
      backgroundColor: AppColors.surface,
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 18),
              color: AppColors.primary,
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 24,
                    backgroundColor: AppColors.infoBox,
                    child: Icon(Icons.person, color: AppColors.textPrimary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          phone,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.inventory_2_outlined),
              title: const Text('My Listings'),
              onTap: onMyListingsTap,
            ),
            ListTile(
              leading: const Icon(Icons.shopping_bag_outlined),
              title: const Text('My Orders'),
              onTap: onMyOrdersTap,
            ),
            ListTile(
              leading: const Icon(Icons.swap_horiz_outlined),
              title: const Text('My Exchange'),
              onTap: onMyExchangeTap,
            ),
            ListTile(
              leading: const Icon(Icons.support_agent_outlined),
              title: const Text('Help & Support'),
              onTap: onHelpSupportTap,
            ),
            const Spacer(),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text(
                'Logout',
                style: TextStyle(color: Colors.red),
              ),
              onTap: onLogoutTap,
            ),
          ],
        ),
      ),
    );
  }
}
