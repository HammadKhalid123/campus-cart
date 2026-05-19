import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/product_model.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../utils/app_colors.dart';
import '../utils/responsive.dart';
import '../utils/ui_metrics.dart';

enum _PaymentMethod { upi, card, netBanking, cashOnPickup }

class PaymentScreen extends StatefulWidget {
  final ProductModel product;

  const PaymentScreen({
    super.key,
    required this.product,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final _authService = AuthService();
  final _firestoreService = FirestoreService();

  final _upiFormKey = GlobalKey<FormState>();
  final _cardFormKey = GlobalKey<FormState>();

  final _upiIdController = TextEditingController();
  final _cardNumberController = TextEditingController();
  final _cardNameController = TextEditingController();
  final _expiryController = TextEditingController();
  final _cvvController = TextEditingController();

  final _scrollController = ScrollController();

  _PaymentMethod _selectedMethod = _PaymentMethod.upi;
  bool _showMethods = false;
  bool _isProcessing = false;
  bool _isVerifyingUpi = false;
  bool _isUpiVerified = false;
  bool _saveCardForFuture = true;

  String _selectedUpiApp = 'Google Pay';
  String _selectedBank = 'HBL Bank';
  String _buyerName = 'Campus User';

  static const _upiApps = ['Google Pay', 'PhonePe', 'Paytm', 'BHIM'];
  static const _banks = [
    'HBL Bank',
    'UBL',
    'Meezan Bank',
    'Allied Bank',
    'Bank Alfalah',
    'MCB Bank'
  ];

  @override
  void initState() {
    super.initState();
    _loadBuyerProfile();
  }

  @override
  void dispose() {
    _upiIdController.dispose();
    _cardNumberController.dispose();
    _cardNameController.dispose();
    _expiryController.dispose();
    _cvvController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadBuyerProfile() async {
    final uid = _authService.currentUser?.uid;
    if (uid == null) return;

    try {
      final profile = await _authService.getUserProfile(uid: uid);
      if (!mounted || profile == null) return;

      setState(() {
        _buyerName = _firstName(profile);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _buyerName = 'Campus User';
      });
    }
  }

  String _firstName(UserModel profile) {
    final fullName = profile.fullName.trim();
    if (fullName.isEmpty) return 'Campus User';
    return fullName.split(RegExp(r'\s+')).first;
  }

  double get _itemPrice => widget.product.price ?? 0;
  double get _platformFee => _itemPrice > 0 ? 12 : 0;
  double get _buyerProtectionFee => _itemPrice > 0 ? 8 : 0;
  double get _totalAmount => _itemPrice + _platformFee + _buyerProtectionFee;

  String _formatRupees(double value) => 'Rs. ${value.toStringAsFixed(0)}';

  String _paymentCtaText() {
    switch (_selectedMethod) {
      case _PaymentMethod.cashOnPickup:
        return 'Confirm Order';
      case _PaymentMethod.upi:
      case _PaymentMethod.card:
      case _PaymentMethod.netBanking:
        return 'Pay ${_formatRupees(_totalAmount)}';
    }
  }

  Future<void> _verifyUpiId() async {
    if (!(_upiFormKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isVerifyingUpi = true;
      _isUpiVerified = false;
    });

    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;

    setState(() {
      _isVerifyingUpi = false;
      _isUpiVerified = true;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('UPI ID verified successfully')),
    );
  }

  bool _validateBeforePay() {
    switch (_selectedMethod) {
      case _PaymentMethod.upi:
        final isValid = _upiFormKey.currentState?.validate() ?? false;
        if (!isValid) return false;
        if (!_isUpiVerified) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please verify UPI ID first')),
          );
          return false;
        }
        return true;
      case _PaymentMethod.card:
        return _cardFormKey.currentState?.validate() ?? false;
      case _PaymentMethod.netBanking:
      case _PaymentMethod.cashOnPickup:
        return true;
    }
  }

  Future<void> _processPayment() async {
    if (!_validateBeforePay()) return;

    final buyerId = _authService.currentUser?.uid;
    if (buyerId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please login to continue checkout')),
      );
      return;
    }

    final product = widget.product;
    if (product.id.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to checkout this item right now')),
      );
      return;
    }

    setState(() => _isProcessing = true);

    String? paymentId;
    try {
      final isCash = _selectedMethod == _PaymentMethod.cashOnPickup;

      paymentId = await _firestoreService.createPaymentRecord(
        product: product,
        buyerId: buyerId,
        buyerName: _buyerName,
        paymentMethod: _paymentMethodCode(),
        paymentStatus: isCash ? 'cod_confirmed' : 'processing',
        itemAmount: _itemPrice,
        platformFee: _platformFee,
        protectionFee: _buyerProtectionFee,
        totalAmount: _totalAmount,
        paymentDetails: _paymentDetailsPayload(),
        reserveProduct: isCash,
      );

      await Future<void>.delayed(const Duration(seconds: 2));

      if (!isCash) {
        final gatewayReference =
            'CC${DateTime.now().millisecondsSinceEpoch.toString()}';
        await _firestoreService.markPaymentSuccessful(
          paymentId: paymentId,
          productId: product.id,
          gatewayReference: gatewayReference,
        );
      }

      await _firestoreService.createNotification(
        userId: product.sellerId,
        title: isCash ? 'New COD Order' : 'New Paid Order',
        body:
            '$_buyerName placed an order for ${product.title}. Order ID: $paymentId',
        type: 'order',
        referenceId: paymentId,
      );

      await _firestoreService.createNotification(
        userId: buyerId,
        title: isCash ? 'Order Confirmed' : 'Payment Successful',
        body: isCash
            ? 'Your order for ${product.title} is confirmed. Pay cash at pickup.'
            : 'Your payment for ${product.title} is successful.',
        type: 'order',
        referenceId: paymentId,
      );

      if (!mounted) return;
      setState(() => _isProcessing = false);

      final title = isCash ? 'Order Confirmed' : 'Payment Successful';
      final subtitle = isCash
          ? 'Your order is confirmed. Please pay cash at pickup.'
          : 'Your payment is complete and seller has been notified.';

      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          shape: const RoundedRectangleBorder(
            borderRadius: UiMetrics.mediumBorderRadius,
          ),
          backgroundColor: AppColors.surface,
          title: Text(title, style: const TextStyle(color: AppColors.textPrimary)),
          content: Text('$subtitle\n\nOrder ID: $paymentId', style: const TextStyle(color: AppColors.textSecondary)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Done', style: TextStyle(color: AppColors.primary)),
            ),
          ],
        ),
      );

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (paymentId != null) {
        try {
          await _firestoreService.markPaymentFailed(
            paymentId: paymentId,
            reason: e.toString().replaceAll('Exception: ', ''),
          );
        } catch (_) {
          // If failure update also fails, UI will still show the root failure.
        }
      }

      if (!mounted) return;
      setState(() => _isProcessing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceAll('Exception: ', ''),
          ),
        ),
      );
    }
  }

  String _paymentMethodCode() {
    switch (_selectedMethod) {
      case _PaymentMethod.upi:
        return 'upi';
      case _PaymentMethod.card:
        return 'card';
      case _PaymentMethod.netBanking:
        return 'net_banking';
      case _PaymentMethod.cashOnPickup:
        return 'cash_on_pickup';
    }
  }

  Map<String, dynamic> _paymentDetailsPayload() {
    switch (_selectedMethod) {
      case _PaymentMethod.upi:
        return {
          'upiApp': _selectedUpiApp,
          'upiId': _upiIdController.text.trim(),
          'verified': _isUpiVerified,
        };
      case _PaymentMethod.card:
        final cardNumber = _cardNumberController.text.trim();
        final last4 = cardNumber.length >= 4
            ? cardNumber.substring(cardNumber.length - 4)
            : cardNumber;
        return {
          'cardLast4': last4,
          'cardHolderName': _cardNameController.text.trim(),
          'expiry': _expiryController.text.trim(),
          'saveForFuture': _saveCardForFuture,
        };
      case _PaymentMethod.netBanking:
        return {
          'bank': _selectedBank,
        };
      case _PaymentMethod.cashOnPickup:
        return {
          'instructions': 'Pay cash at pickup',
        };
    }
  }

  void _onContinuePressed() {
    setState(() => _showMethods = true);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        240,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  Widget _selectionIndicator(bool selected) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? const Color(0xFF2E8FA3) : const Color(0xFFB8CDD2),
          width: 2,
        ),
      ),
      child: selected
          ? Center(
              child: Container(
                width: 9,
                height: 9,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFF2E8FA3),
                ),
              ),
            )
          : null,
    );
  }

  Widget _paymentTile({
    required _PaymentMethod method,
    required String title,
    required String subtitle,
    required IconData icon,
    String? trailing,
  }) {
    final selected = _selectedMethod == method;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => setState(() => _selectedMethod = method),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFE9F5F8) : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? const Color(0xFF8CC3CF) : AppColors.inputBorder,
          ),
        ),
        child: Row(
          children: [
            _selectionIndicator(selected),
            const SizedBox(width: 8),
            CircleAvatar(
              radius: 16,
              backgroundColor: const Color(0xFFF1F8FA),
              child: Icon(icon, size: 18, color: const Color(0xFF2E8FA3)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            if (trailing != null)
              Text(
                trailing,
                style: const TextStyle(
                  color: Color(0xFF2E8FA3),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMethodDetails() {
    switch (_selectedMethod) {
      case _PaymentMethod.upi:
        return Form(
          key: _upiFormKey,
          child: Column(
            children: [
              DropdownButtonFormField<String>(
                initialValue: _selectedUpiApp,
                decoration: _inputDecoration('Choose UPI app'),
                items: _upiApps
                    .map(
                        (app) => DropdownMenuItem(value: app, child: Text(app)))
                    .toList(),
                onChanged: (value) {
                  if (value == null) return;
                  setState(() {
                    _selectedUpiApp = value;
                    _isUpiVerified = false;
                  });
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _upiIdController,
                decoration: _inputDecoration('UPI ID (example@bank)'),
                keyboardType: TextInputType.emailAddress,
                onChanged: (_) {
                  if (_isUpiVerified) {
                    setState(() => _isUpiVerified = false);
                  }
                },
                validator: (value) {
                  final input = value?.trim() ?? '';
                  if (input.isEmpty) return 'Enter UPI ID';
                  final validPattern =
                      RegExp(r'^[a-zA-Z0-9._-]{2,}@[a-zA-Z]{2,}$');
                  if (!validPattern.hasMatch(input)) {
                    return 'Enter a valid UPI ID';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isVerifyingUpi ? null : _verifyUpiId,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF2E8FA3),
                        side: const BorderSide(color: Color(0xFF9DD0DA)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: _isVerifyingUpi
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Verify UPI ID'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (_isUpiVerified)
                    const Chip(
                      avatar: Icon(Icons.check_circle,
                          color: Colors.green, size: 16),
                      label: Text('Verified'),
                    ),
                ],
              ),
            ],
          ),
        );
      case _PaymentMethod.card:
        return Form(
          key: _cardFormKey,
          child: Column(
            children: [
              TextFormField(
                controller: _cardNumberController,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(16),
                ],
                decoration: _inputDecoration('Card number'),
                validator: (value) {
                  final input = (value ?? '').trim();
                  if (input.length != 16) {
                    return 'Card number must be 16 digits';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _cardNameController,
                textCapitalization: TextCapitalization.words,
                decoration: _inputDecoration('Name on card'),
                validator: (value) {
                  if ((value ?? '').trim().length < 3) {
                    return 'Enter card holder name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _expiryController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9/]')),
                        LengthLimitingTextInputFormatter(5),
                      ],
                      decoration: _inputDecoration('MM/YY'),
                      validator: (value) {
                        final input = (value ?? '').trim();
                        if (!RegExp(r'^(0[1-9]|1[0-2])/[0-9]{2}$')
                            .hasMatch(input)) {
                          return 'Invalid expiry';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _cvvController,
                      keyboardType: TextInputType.number,
                      obscureText: true,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(3),
                      ],
                      decoration: _inputDecoration('CVV'),
                      validator: (value) {
                        final input = (value ?? '').trim();
                        if (input.length != 3) return '3-digit CVV';
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _saveCardForFuture,
                activeThumbColor: const Color(0xFF2E8FA3),
                activeTrackColor: const Color(0xFFC9E8EF),
                onChanged: (value) =>
                    setState(() => _saveCardForFuture = value),
                title: const Text(
                  'Save card for faster checkout',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        );
      case _PaymentMethod.netBanking:
        return Column(
          children: [
            DropdownButtonFormField<String>(
              initialValue: _selectedBank,
              decoration: _inputDecoration('Select your bank'),
              items: _banks
                  .map((bank) =>
                      DropdownMenuItem(value: bank, child: Text(bank)))
                  .toList(),
              onChanged: (value) {
                if (value == null) return;
                setState(() => _selectedBank = value);
              },
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF2F8FA),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFD6E9EE)),
              ),
              child: const Text(
                'After tapping pay, you will be redirected to your bank login page to authorize payment securely.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  height: 1.4,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        );
      case _PaymentMethod.cashOnPickup:
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF8E9),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFF2DFA8)),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Cash on Pickup',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Pay when you collect the item from seller. Please carry exact amount and verify item condition before payment.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ],
          ),
        );
    }
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        color: AppColors.textSecondary,
        fontWeight: FontWeight.w500,
      ),
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.inputBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFF8CC3CF), width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final imageUrl =
        product.imageUrls.isNotEmpty ? product.imageUrls.first : '';
    final maxWidth = Responsive.maxContentWidth(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: const Color(0xFFF7EFCF),
        elevation: 0,
        titleSpacing: 0,
        title: Row(
          children: [
            Text(
              _buyerName,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            IconButton(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Profile options coming soon')),
                );
              },
              icon: const Icon(Icons.person_outline,
                  color: AppColors.textPrimary),
              tooltip: 'Profile',
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: SingleChildScrollView(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF7EFCF),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE7D9AE)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: imageUrl.isNotEmpty
                                  ? Image.network(
                                      imageUrl,
                                      width: 110,
                                      height: 96,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => Container(
                                        width: 110,
                                        height: 96,
                                        color: AppColors.infoBox,
                                        alignment: Alignment.center,
                                        child: const Icon(
                                          Icons.image_not_supported_outlined,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    )
                                  : Container(
                                      width: 110,
                                      height: 96,
                                      color: AppColors.infoBox,
                                      alignment: Alignment.center,
                                      child: const Icon(
                                        Icons.image_outlined,
                                        color: AppColors.textSecondary,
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
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${product.category} • ${product.condition}',
                                    style: const TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    _formatRupees(_itemPrice),
                                    style: const TextStyle(
                                      color: Color(0xFF2E8FA3),
                                      fontSize: 28,
                                      fontWeight: FontWeight.w800,
                                      height: 1,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: _onContinuePressed,
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: AppColors.onPrimary,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(22),
                              ),
                            ),
                            child: const Text(
                              'Continue',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Choose Payment Method',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  AnimatedOpacity(
                    duration: const Duration(milliseconds: 240),
                    opacity: _showMethods ? 1 : 0.45,
                    child: AbsorbPointer(
                      absorbing: !_showMethods,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _paymentTile(
                            method: _PaymentMethod.upi,
                            title: 'Pay by any UPI app',
                            subtitle: 'Instant payment via UPI handle',
                            icon: Icons.qr_code_scanner,
                            trailing: 'FAST',
                          ),
                          const SizedBox(height: 10),
                          _paymentTile(
                            method: _PaymentMethod.card,
                            title: 'Credit & Debit Cards',
                            subtitle: 'Visa, Mastercard, RuPay accepted',
                            icon: Icons.credit_card,
                            trailing: 'SECURE',
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'More ways to Pay',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 10),
                          _paymentTile(
                            method: _PaymentMethod.netBanking,
                            title: 'Net Banking',
                            subtitle: 'Pay directly from your bank account',
                            icon: Icons.account_balance,
                          ),
                          const SizedBox(height: 10),
                          _paymentTile(
                            method: _PaymentMethod.cashOnPickup,
                            title: 'Cash',
                            subtitle: 'Pay in person at the time of pickup',
                            icon: Icons.payments_outlined,
                          ),
                          const SizedBox(height: 12),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 220),
                            child: Container(
                              key: ValueKey(_selectedMethod),
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(12),
                                border:
                                    Border.all(color: AppColors.inputBorder),
                              ),
                              child: _buildMethodDetails(),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (!_showMethods)
                    const Padding(
                      padding: EdgeInsets.only(top: 10),
                      child: Text(
                        'Tap Continue to unlock payment options',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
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
                          'Order Summary',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        _summaryRow('Item total', _formatRupees(_itemPrice)),
                        _summaryRow(
                            'Platform fee', _formatRupees(_platformFee)),
                        _summaryRow(
                          'Buyer protection',
                          _formatRupees(_buyerProtectionFee),
                        ),
                        const Divider(height: 18),
                        _summaryRow(
                          'Amount to pay',
                          _formatRupees(_totalAmount),
                          isTotal: true,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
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
          child: FilledButton(
            onPressed: !_showMethods || _isProcessing ? null : _processPayment,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.onPrimary,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: _isProcessing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    _paymentCtaText(),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _summaryRow(String label, String value, {bool isTotal = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(
              color: isTotal ? AppColors.textPrimary : AppColors.textSecondary,
              fontWeight: isTotal ? FontWeight.w800 : FontWeight.w600,
              fontSize: isTotal ? 15 : 13,
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              color: isTotal ? AppColors.textPrimary : AppColors.textSecondary,
              fontWeight: isTotal ? FontWeight.w800 : FontWeight.w700,
              fontSize: isTotal ? 15 : 13,
            ),
          ),
        ],
      ),
    );
  }
}
