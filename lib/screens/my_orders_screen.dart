import 'package:flutter/material.dart';

import '../constants/app_strings.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../utils/app_colors.dart';
import '../utils/responsive.dart';
import '../widgets/campus_page_app_bar.dart';

class MyOrdersScreen extends StatefulWidget {
  const MyOrdersScreen({super.key});

  @override
  State<MyOrdersScreen> createState() => _MyOrdersScreenState();
}

class _MyOrdersScreenState extends State<MyOrdersScreen> {
  final _authService = AuthService();
  final _firestoreService = FirestoreService();

  String? get _buyerId => _authService.currentUser?.uid;

  @override
  Widget build(BuildContext context) {
    final buyerId = _buyerId;
    final maxWidth = Responsive.maxContentWidth(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const CampusPageAppBar(
        title: AppStrings.myOrders,
        showNotificationAction: true,
        trailingActions: [SizedBox(width: 4)],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: buyerId == null
                ? const _EmptyState(
                    title: 'Please login to see your orders',
                    subtitle: 'Your checkout history appears here after login.',
                    icon: Icons.lock_outline,
                  )
                : StreamBuilder<List<Map<String, dynamic>>>(
                    stream: _firestoreService.getPaymentsByBuyerStream(
                      buyerId: buyerId,
                    ),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      if (snapshot.hasError) {
                        return _EmptyState(
                          title: 'Could not load orders',
                          subtitle: snapshot.error
                                  ?.toString()
                                  .replaceAll('Exception: ', '') ??
                              'Please try again later.',
                          icon: Icons.error_outline,
                        );
                      }

                      final orders = snapshot.data ?? const [];
                      if (orders.isEmpty) {
                        return const _EmptyState(
                          title: 'No orders yet',
                          subtitle:
                              'Once you buy something, your payment status will appear here.',
                          icon: Icons.shopping_bag_outlined,
                        );
                      }

                      return ListView.separated(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 18),
                        itemBuilder: (context, index) {
                          final order = orders[index];
                          return _OrderCard(order: order);
                        },
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemCount: orders.length,
                      );
                    },
                  ),
          ),
        ),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final Map<String, dynamic> order;

  const _OrderCard({required this.order});

  @override
  Widget build(BuildContext context) {
    final status = (order['status'] ?? '').toString();
    final productTitle =
        (order['productTitle'] ?? 'Campus Cart Item').toString().trim();
    final paymentMethod = (order['paymentMethod'] ?? '').toString();
    final createdAt = (order['createdAt'] ?? '').toString();
    final orderId = (order['id'] ?? '-').toString();

    final amount = _asDouble(order['totalAmount']);

    final statusStyle = _statusStyle(status);
    final dateText = _formatDate(createdAt);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.inputBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  productTitle.isEmpty ? 'Campus Cart Item' : productTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _StatusChip(
                label: statusStyle.label,
                background: statusStyle.bgColor,
                foreground: statusStyle.textColor,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Order ID: $orderId',
            style: const TextStyle(
              color: AppColors.textSecondary,
                fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _InfoPill(
                  icon: Icons.payments_outlined,
                  text: _methodLabel(paymentMethod),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _InfoPill(
                  icon: Icons.calendar_today_outlined,
                  text: dateText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            decoration: BoxDecoration(
              color: const Color(0xFFF5F9FA),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFDCECEF)),
            ),
            child: Row(
              children: [
                const Text(
                  'Total Paid',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
                const Spacer(),
                Text(
                  'Rs. ${amount.toStringAsFixed(0)}',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  double _asDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse((value ?? '').toString()) ?? 0;
  }

  String _formatDate(String raw) {
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return 'Unknown date';

    final local = parsed.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final year = local.year.toString();

    var hour = local.hour;
    final minute = local.minute.toString().padLeft(2, '0');
    final amPm = hour >= 12 ? 'PM' : 'AM';
    hour = hour % 12;
    if (hour == 0) hour = 12;
    final hourText = hour.toString().padLeft(2, '0');

    return '$day/$month/$year, $hourText:$minute $amPm';
  }

  String _methodLabel(String raw) {
    switch (raw) {
      case 'upi':
        return 'UPI';
      case 'card':
        return 'Card';
      case 'net_banking':
        return 'Net Banking';
      case 'cash_on_pickup':
        return 'Cash on Pickup';
      default:
        return raw.isEmpty ? 'Payment Method' : raw;
    }
  }

  _StatusStyle _statusStyle(String rawStatus) {
    switch (rawStatus) {
      case 'paid':
        return const _StatusStyle(
          label: 'Paid',
          bgColor: Color(0xFFE9F9EF),
          textColor: Color(0xFF0F7F3C),
        );
      case 'processing':
        return const _StatusStyle(
          label: 'Processing',
          bgColor: Color(0xFFEFF5FF),
          textColor: Color(0xFF1E5CB3),
        );
      case 'cod_confirmed':
        return const _StatusStyle(
          label: 'COD Confirmed',
          bgColor: Color(0xFFFFF4E6),
          textColor: Color(0xFFAF5D00),
        );
      case 'failed':
        return const _StatusStyle(
          label: 'Failed',
          bgColor: Color(0xFFFFEDEE),
          textColor: Color(0xFFB42318),
        );
      default:
        return const _StatusStyle(
          label: 'Pending',
          bgColor: Color(0xFFF2F4F7),
          textColor: Color(0xFF475467),
        );
    }
  }
}

class _InfoPill extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoPill({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.infoBox,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(icon, size: 14, color: AppColors.textSecondary),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final Color background;
  final Color foreground;

  const _StatusChip({
    required this.label,
    required this.background,
    required this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: foreground,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;

  const _EmptyState({
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 46, color: AppColors.textSecondary),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
                fontSize: 12,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusStyle {
  final String label;
  final Color bgColor;
  final Color textColor;

  const _StatusStyle({
    required this.label,
    required this.bgColor,
    required this.textColor,
  });
}
