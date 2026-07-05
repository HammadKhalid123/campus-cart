import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../constants/app_strings.dart';
import '../models/exchange_request_model.dart';
import '../models/product_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../utils/app_colors.dart';
import '../utils/responsive.dart';
import '../utils/ui_metrics.dart';
import 'item_exchange_form_screen.dart';
import 'notifications_screen.dart';
import 'product_details_screen.dart';

class AvailableForExchangeScreen extends StatefulWidget {
  final int initialTab;

  const AvailableForExchangeScreen({
    super.key,
    this.initialTab = 0,
  });

  @override
  State<AvailableForExchangeScreen> createState() =>
      _AvailableForExchangeScreenState();
}

class _AvailableForExchangeScreenState extends State<AvailableForExchangeScreen>
    with SingleTickerProviderStateMixin {
  final _authService = AuthService();
  final _firestoreService = FirestoreService();
  late TabController _tabController;

  static const List<String> _tabs = [
    'Exchange',
    'Available for\nExchange',
    'My\nExchange',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: _tabs.length,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, _tabs.length - 1),
    );
    _tabController.addListener(_onTabChanged);
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    super.dispose();
  }

  void _onTabChanged() {
    if (!mounted) return;
    setState(() {});
  }

  Widget _buildTopTabs() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        UiMetrics.pageHorizontalPadding,
        UiMetrics.labelSpacing,
        UiMetrics.pageHorizontalPadding,
        0,
      ),
      child: Row(
        children: List.generate(_tabs.length, (index) {
          final selected = index == _tabController.index;
          return Expanded(
            child: GestureDetector(
              onTap: () => _tabController.animateTo(index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                margin: EdgeInsets.only(left: index == 0 ? 0 : 8),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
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
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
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

  Widget _buildNotificationAction() {
    final user = _authService.currentUser;
    if (user == null) {
      return IconButton(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => const NotificationsScreen(),
            ),
          );
        },
        icon: const Icon(
          Icons.notifications_none,
          color: AppColors.onPrimary,
        ),
      );
    }

    return StreamBuilder<int>(
      stream: _firestoreService.getUnreadNotificationsCountStream(
        userId: user.uid,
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
              const Icon(
                Icons.notifications_none,
                color: AppColors.onPrimary,
              ),
              if (unread > 0)
                Positioned(
                  right: -8,
                  top: -6,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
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
          'Exchange',
          style: TextStyle(
            color: AppColors.onPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          _buildNotificationAction(),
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
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      ItemExchangeFormScreen(
                        embeddedInParent: true,
                        onPosted: () => _tabController.animateTo(1),
                      ),
                      const _AvailableExchangeTab(),
                      const _MyExchangeTab(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AvailableExchangeTab extends StatefulWidget {
  const _AvailableExchangeTab();

  @override
  State<_AvailableExchangeTab> createState() => _AvailableExchangeTabState();
}

class _AvailableExchangeTabState extends State<_AvailableExchangeTab> {
  final _firestoreService = FirestoreService();
  final _searchController = TextEditingController();
  final stt.SpeechToText _speech = stt.SpeechToText();

  List<ProductModel> _allItems = [];
  List<ProductModel> _filteredItems = [];
  bool _isLoading = true;
  bool _isListening = false;
  String? _errorMessage;
  String _sortBy = 'newest';
  String _selectedCategory = 'All';

  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  @override
  void dispose() {
    _speech.stop();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadItems() async {
    try {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
      final items = await _firestoreService.getExchangeListings();
      if (!mounted) return;
      setState(() {
        _allItems = items;
        _applyFilters();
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

  void _applyFilters() {
    final query = _searchController.text.trim().toLowerCase();

    _filteredItems = _allItems.where((item) {
      final category = item.category.trim();
      final matchesCategory =
          _selectedCategory == 'All' || category == _selectedCategory;
      final matchesQuery = query.isEmpty ||
          item.title.toLowerCase().contains(query) ||
          item.description.toLowerCase().contains(query);
      return matchesCategory && matchesQuery;
    }).toList();

    if (_sortBy == 'oldest') {
      _filteredItems.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    } else {
      _filteredItems.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }
  }

  void _toggleSort() {
    setState(() {
      _sortBy = _sortBy == 'newest' ? 'oldest' : 'newest';
      _applyFilters();
    });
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
          _searchController.text = result.recognizedWords.trim();
          _searchController.selection = TextSelection.collapsed(
            offset: _searchController.text.length,
          );
          _applyFilters();
        });
      },
    );
  }

  Future<void> _openFilterSheet() async {
    String tempCategory = _selectedCategory;
    final categories = <String>{'All'}..addAll(
        _allItems
            .map((item) => item.category.trim())
            .where((c) => c.isNotEmpty),
      );

    final selected = await showModalBottomSheet<String>(
      context: context,
      builder: (context) {
        return SafeArea(
          child: RadioGroup<String>(
            groupValue: tempCategory,
            onChanged: (value) {
              if (value == null) return;
              tempCategory = value;
              Navigator.of(context).pop(value);
            },
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(16),
              children: [
                const Text(
                  'Filter by Category',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                ...categories.map(
                  (category) => RadioListTile<String>(
                    value: category,
                    title: Text(category),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (selected != null) {
      setState(() {
        _selectedCategory = selected;
        _applyFilters();
      });
    }
  }

  String _filterLabel() =>
      _selectedCategory == 'All' ? 'Filter' : _selectedCategory;

  String _sortLabel() => _sortBy == 'newest' ? 'Newest' : 'Oldest';

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _searchController,
            onChanged: (_) => setState(_applyFilters),
            decoration: InputDecoration(
              hintText: 'Search by product title',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                tooltip:
                    _isListening ? 'Stop voice search' : 'Start voice search',
                onPressed: _toggleVoiceSearch,
                icon: Icon(
                  _isListening ? Icons.mic : Icons.mic_none,
                  color: _isListening
                      ? AppColors.primary
                      : AppColors.foregroundMuted,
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
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildSearchBar(),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              _PillActionButton(
                icon: Icons.filter_alt,
                label: _filterLabel(),
                onTap: _openFilterSheet,
              ),
              const SizedBox(width: 8),
              _PillActionButton(
                icon: Icons.sort,
                label: _sortLabel(),
                onTap: _toggleSort,
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _errorMessage != null
                  ? Center(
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
                            onPressed: _loadItems,
                            child: const Text(AppStrings.retry),
                          ),
                        ],
                      ),
                    )
                  : _filteredItems.isEmpty
                      ? const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.inbox_outlined,
                                  size: 48, color: AppColors.textSecondary),
                              SizedBox(height: 16),
                              Text(
                                'No items available',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8),
                          itemCount: _filteredItems.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            return _ExchangeCard(item: _filteredItems[index]);
                          },
                        ),
        ),
      ],
    );
  }
}

class _MyExchangeTab extends StatefulWidget {
  const _MyExchangeTab();

  @override
  State<_MyExchangeTab> createState() => _MyExchangeTabState();
}

class _MyExchangeTabState extends State<_MyExchangeTab> {
  final _authService = AuthService();
  final _firestoreService = FirestoreService();
  bool _showSentRequests = true;

  @override
  Widget build(BuildContext context) {
    final userId = _authService.currentUser?.uid;

    if (userId == null) {
      return const Center(
        child: Text(
          'Please login to view exchange requests',
          style: TextStyle(color: AppColors.textSecondary),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () => setState(() => _showSentRequests = true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _showSentRequests
                        ? AppColors.primary
                        : AppColors.infoBox,
                    foregroundColor: _showSentRequests
                        ? AppColors.onPrimary
                        : AppColors.textPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: Text(
                    'Send Requests',
                    style: TextStyle(
                      color: _showSentRequests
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
                  onPressed: () => setState(() => _showSentRequests = false),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: !_showSentRequests
                        ? AppColors.primary
                        : AppColors.infoBox,
                    foregroundColor: !_showSentRequests
                        ? AppColors.onPrimary
                        : AppColors.textPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: Text(
                    'Receive Requests',
                    style: TextStyle(
                      color: !_showSentRequests
                          ? AppColors.onPrimary
                          : AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: StreamBuilder<List<ExchangeRequestModel>>(
              stream: _showSentRequests
                  ? _firestoreService.getExchangeRequestsByUserStream(
                      userId: userId,
                    )
                  : _firestoreService.getReceivedExchangeRequestsStream(
                      userId: userId,
                    ),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      snapshot.error
                              ?.toString()
                              .replaceAll('Exception: ', '') ??
                          'Unable to load requests',
                      style: const TextStyle(color: AppColors.textSecondary),
                      textAlign: TextAlign.center,
                    ),
                  );
                }

                final requests = snapshot.data ?? const [];
                if (requests.isEmpty) {
                  return Center(
                    child: Text(
                      _showSentRequests
                          ? 'No exchange requests sent yet'
                          : 'No exchange requests received yet',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  itemCount: requests.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    return _ExchangeRequestListCard(
                      request: requests[index],
                      showSentDetails: _showSentRequests,
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ExchangeRequestListCard extends StatefulWidget {
  final ExchangeRequestModel request;
  final bool showSentDetails;

  const _ExchangeRequestListCard({
    required this.request,
    required this.showSentDetails,
  });

  @override
  State<_ExchangeRequestListCard> createState() =>
      _ExchangeRequestListCardState();
}

class _ExchangeRequestListCardState extends State<_ExchangeRequestListCard> {
  final _firestoreService = FirestoreService();
  bool _isUpdatingStatus = false;

  String _statusLabel() {
    final status = widget.request.status.name;
    return status[0].toUpperCase() + status.substring(1);
  }

  Color _statusColor() {
    switch (widget.request.status) {
      case ExchangeRequestStatus.accepted:
        return const Color(0xFF0F8B4C);
      case ExchangeRequestStatus.rejected:
        return const Color(0xFFD92D20);
      case ExchangeRequestStatus.completed:
        return const Color(0xFF1E40AF);
      case ExchangeRequestStatus.pending:
        return const Color(0xFF8A6D1E);
    }
  }

  Future<void> _updateStatus(ExchangeRequestStatus status) async {
    if (_isUpdatingStatus) return;

    setState(() => _isUpdatingStatus = true);

    try {
      await _firestoreService.updateExchangeRequestStatus(
        requestId: widget.request.id,
        status: status,
      );

      var notificationSent = true;
      final statusText =
          status == ExchangeRequestStatus.accepted ? 'accepted' : 'rejected';

      try {
        await _firestoreService.createNotification(
          userId: widget.request.initiatorId,
          title: 'Exchange Request Updated',
          body:
              'Your exchange request for ${widget.request.itemWantedTitle} was $statusText.',
          type: 'exchange_request',
          referenceId: widget.request.id,
        );
      } catch (_) {
        notificationSent = false;
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            notificationSent
                ? (status == ExchangeRequestStatus.accepted
                    ? 'Exchange request accepted'
                    : 'Exchange request rejected')
                : (status == ExchangeRequestStatus.accepted
                    ? 'Exchange request accepted, but notification failed'
                    : 'Exchange request rejected, but notification failed'),
          ),
          backgroundColor: status == ExchangeRequestStatus.accepted
              ? Colors.green
              : Colors.orange,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Unable to update request: ${e.toString().replaceAll('Exception: ', '')}',
          ),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isUpdatingStatus = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final offeredLabel = widget.request.itemOfferedTitle.trim().isEmpty
        ? 'Not specified'
        : widget.request.itemOfferedTitle.trim();
    final canReviewRequest = !widget.showSentDetails &&
        widget.request.status == ExchangeRequestStatus.pending;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.inputBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.request.itemWantedTitle,
            style: const TextStyle(
              color: AppColors.textPrimary,
                fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            widget.showSentDetails
                ? 'To: ${widget.request.itemWantedOwnerName?.trim().isNotEmpty == true ? widget.request.itemWantedOwnerName : widget.request.itemWantedOwnerId}'
                : 'From: ${widget.request.initiatorName}',
            style: const TextStyle(
              color: AppColors.textSecondary,
                              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Offered: $offeredLabel',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
          if ((widget.request.message ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Message: ${widget.request.message!.trim()}',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
          ],
          if (canReviewRequest) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _isUpdatingStatus
                        ? null
                        : () => _updateStatus(ExchangeRequestStatus.rejected),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFD92D20),
                      side: const BorderSide(color: Color(0xFFD92D20)),
                    ),
                    child: const Text('Reject'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    onPressed: _isUpdatingStatus
                        ? null
                        : () => _updateStatus(ExchangeRequestStatus.accepted),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF0F8B4C),
                    ),
                    child: _isUpdatingStatus
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Accept'),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _statusColor().withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  _statusLabel(),
                  style: TextStyle(
                    color: _statusColor(),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                '${widget.request.createdAt.day.toString().padLeft(2, '0')}/${widget.request.createdAt.month.toString().padLeft(2, '0')}/${widget.request.createdAt.year}',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                        fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PillActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _PillActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primary,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: AppColors.onPrimary),
              const SizedBox(width: 4),
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.onPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExchangeCard extends StatefulWidget {
  final ProductModel item;

  const _ExchangeCard({required this.item});

  @override
  State<_ExchangeCard> createState() => _ExchangeCardState();
}

class _ExchangeCardState extends State<_ExchangeCard> {
  final _authService = AuthService();
  final _firestoreService = FirestoreService();
  bool _isProposing = false;

  bool get _isOwner {
    final currentUserId = _authService.currentUser?.uid;
    return currentUserId != null && currentUserId == widget.item.sellerId;
  }

  void _openDetails() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) {
          if (_isOwner) {
            return ProductDetailsScreen(product: widget.item);
          }
          return _ExchangeProductDetailScreen(item: widget.item);
        },
      ),
    );
  }

  Future<void> _proposeExchange() async {
    final currentUser = _authService.currentUser;
    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please login to propose an exchange')),
      );
      return;
    }

    if (_isOwner) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You cannot propose exchange on your own listing'),
        ),
      );
      return;
    }

    final messageController = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        shape: const RoundedRectangleBorder(
          borderRadius: UiMetrics.smallBorderRadius,
        ),
        backgroundColor: AppColors.surface,
        title: const Text('Propose Exchange', style: TextStyle(color: AppColors.textPrimary)),
        content: TextField(
          controller: messageController,
          decoration: const InputDecoration(
            hintText: 'Add a message (optional)',
            border: OutlineInputBorder(),
          ),
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textPrimary)),
          ),
          FilledButton(
            onPressed: () => _submitProposal(
              currentUser.uid,
              messageController.text,
            ),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
            ),
            child: const Text('Propose', style: TextStyle(color: AppColors.onPrimary)),
          ),
        ],
      ),
    );
  }

  Future<void> _submitProposal(String initiatorId, String message) async {
    Navigator.pop(context);

    setState(() => _isProposing = true);

    try {
      final initiatorProfile =
          await _authService.getUserProfile(uid: initiatorId);
      final sellerName =
          (widget.item.sellerInfo?['name'] as String?)?.trim() ?? 'Seller';

      final request = ExchangeRequestModel(
        id: '',
        initiatorId: initiatorId,
        initiatorName: initiatorProfile?.fullName ?? 'User',
        itemOfferedId: '',
        itemOfferedTitle: 'Not Specified',
        itemWantedId: widget.item.id,
        itemWantedTitle: widget.item.title,
        itemWantedOwnerId: widget.item.sellerId,
        itemWantedOwnerName: sellerName,
        message: message,
        status: ExchangeRequestStatus.pending,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await _firestoreService.createExchangeRequest(request: request);

      await _firestoreService.createNotification(
        userId: widget.item.sellerId,
        title: 'New Exchange Proposal',
        body:
            '${initiatorProfile?.fullName ?? 'A user'} proposed an exchange for ${widget.item.title}.',
        type: 'exchange_request',
        referenceId: widget.item.id,
      );

      await _firestoreService.createNotification(
        userId: initiatorId,
        title: 'Exchange Proposal Sent',
        body: 'Your proposal for ${widget.item.title} was sent successfully.',
        type: 'exchange_request',
        referenceId: widget.item.id,
      );

      if (!mounted) return;
      setState(() => _isProposing = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Exchange proposal sent!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isProposing = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString().replaceAll('Exception: ', '')}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final imageUrl =
        widget.item.imageUrls.isNotEmpty ? widget.item.imageUrls.first : '';
    final sellerName =
        (widget.item.sellerInfo?['name'] as String?)?.trim() ?? 'Seller';

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: _openDetails,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFB7D4DE)),
          ),
          padding: const EdgeInsets.all(10),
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
                            width: 148,
                            height: 128,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              width: 148,
                              height: 128,
                              color: AppColors.infoBox,
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.image_not_supported_outlined,
                              ),
                            ),
                          )
                        : Container(
                            width: 148,
                            height: 128,
                            color: AppColors.infoBox,
                            alignment: Alignment.center,
                            child: const Icon(Icons.image_outlined),
                          ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.item.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          widget.item.description,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(
                              Icons.account_circle,
                              size: 16,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                sellerName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: const Color(0xFFD6E8EC),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              'Open for Exchange',
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (!_isOwner)
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _isProposing ? null : _proposeExchange,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.onPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    child: _isProposing
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text(
                            'Propose Exchange',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                          ),
                  ),
                )
              else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.infoBox,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'Your listing',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              const Row(
                children: [
                  Icon(Icons.info_outline,
                      size: 14, color: AppColors.textSecondary),
                  SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Tap to see details for this exchange listing.',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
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

class _ExchangeProductDetailScreen extends StatelessWidget {
  final ProductModel item;

  const _ExchangeProductDetailScreen({required this.item});

  @override
  Widget build(BuildContext context) {
    final imageUrl = item.imageUrls.isNotEmpty ? item.imageUrls.first : '';
    final requestedItem = (item.exchangeWantedItem ?? '').trim().isEmpty
        ? 'No specific request mentioned'
        : item.exchangeWantedItem!.trim();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        title: const Text(
          'Exchange Details',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          MediaQuery.of(context).padding.bottom + 24,
        ),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              height: 260,
              width: double.infinity,
              color: AppColors.infoBox,
              child: imageUrl.isNotEmpty
                  ? Image.network(
                      imageUrl,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Center(
                        child: Icon(Icons.image_not_supported_outlined),
                      ),
                    )
                  : const Center(
                      child: Icon(Icons.image_outlined),
                    ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            item.title,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${item.category} • ${item.condition}',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          _DetailBlock(
            title: 'What the user is requesting in exchange',
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF2F8FA),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFB7D4DE)),
              ),
              child: Text(
                requestedItem,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  height: 1.35,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _DetailBlock(
            title: 'What the user is offering',
            child: Text(
              item.description,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailBlock extends StatelessWidget {
  final String title;
  final Widget child;

  const _DetailBlock({
    required this.title,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.inputBorder),
      ),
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
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}
