import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../utils/app_colors.dart';
import '../utils/bottom_nav_helper.dart';
import '../utils/responsive.dart';
import '../widgets/campus_bottom_nav_bar.dart';
import '../widgets/campus_page_app_bar.dart';
import 'chat_thread_screen.dart';

class ChatsScreen extends StatefulWidget {
  const ChatsScreen({super.key});

  @override
  State<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends State<ChatsScreen> {
  final _authService = AuthService();
  final _firestoreService = FirestoreService();
  final _searchController = TextEditingController();
  final _speech = stt.SpeechToText();

  bool _isListening = false;

  @override
  void dispose() {
    _speech.stop();
    _searchController.dispose();
    super.dispose();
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
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final userId = _authService.currentUser?.uid;
    final maxWidth = Responsive.maxContentWidth(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const CampusPageAppBar(
        title: 'Chats',
        showNotificationAction: true,
        trailingActions: [SizedBox(width: 4)],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: userId == null
                ? const Center(
                    child: Text(
                      'Please login to view chats',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  )
                : Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TextField(
                              controller: _searchController,
                              onChanged: (_) => setState(() {}),
                              decoration: InputDecoration(
                                hintText: 'Search conversations',
                                prefixIcon: const Icon(Icons.search),
                                suffixIcon: IconButton(
                                  tooltip: _isListening
                                      ? 'Stop voice search'
                                      : 'Start voice search',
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
                                  borderRadius:
                                      BorderRadius.all(Radius.circular(14)),
                                  borderSide:
                                      BorderSide(color: AppColors.inputBorder),
                                ),
                                enabledBorder: const OutlineInputBorder(
                                  borderRadius:
                                      BorderRadius.all(Radius.circular(14)),
                                  borderSide:
                                      BorderSide(color: AppColors.inputBorder),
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
                      ),
                      Expanded(
                        child: StreamBuilder<List<Map<String, dynamic>>>(
                          stream: _firestoreService.getUserChatThreadsStream(
                            userId: userId,
                          ),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState ==
                                ConnectionState.waiting) {
                              return const Center(
                                  child: CircularProgressIndicator());
                            }

                            if (snapshot.hasError) {
                              return Center(
                                child: Text(
                                  snapshot.error
                                          ?.toString()
                                          .replaceAll('Exception: ', '') ??
                                      'Unable to load chats',
                                ),
                              );
                            }

                            final items = snapshot.data ?? [];

                            final query =
                                _searchController.text.trim().toLowerCase();

                            final filtered = items.where((thread) {
                              /// ✅ FIXED: proper casting
                              final names = Map<String, dynamic>.from(
                                thread['participantNames'] ?? {},
                              );

                              String otherName = '';

                              for (final entry in names.entries) {
                                if (entry.key != userId) {
                                  otherName = entry.value?.toString() ?? '';
                                  break;
                                }
                              }

                              otherName = otherName.toLowerCase();

                              final productTitle =
                                  (thread['productTitle'] ?? '')
                                      .toString()
                                      .toLowerCase();

                              return query.isEmpty ||
                                  otherName.contains(query) ||
                                  productTitle.contains(query);
                            }).toList();

                            if (filtered.isEmpty) {
                              return const Center(
                                child: Text(
                                  'No conversations found',
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              );
                            }

                            return ListView.separated(
                              padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
                              itemBuilder: (context, index) {
                                final thread = filtered[index];

                                /// ✅ FIXED
                                final names = Map<String, dynamic>.from(
                                  thread['participantNames'] ?? {},
                                );

                                String otherUserId = '';
                                String otherUserName = 'User';

                                for (final entry in names.entries) {
                                  if (entry.key != userId) {
                                    otherUserId = entry.key;
                                    otherUserName =
                                        entry.value?.toString() ?? 'User';
                                    break;
                                  }
                                }

                                final lastMessage =
                                    (thread['lastMessage'] ?? '').toString();

                                final productTitle =
                                    (thread['productTitle'] ?? '').toString();

                                /// ✅ FIXED
                                final unreadMap = Map<String, dynamic>.from(
                                  thread['unreadCountBy'] ?? {},
                                );

                                final unreadCount = int.tryParse(
                                      (unreadMap[userId] ?? '0').toString(),
                                    ) ??
                                    0;

                                final time = _formatDateTime(
                                  DateTime.tryParse(
                                    (thread['lastMessageAt'] ?? '').toString(),
                                  ),
                                );

                                return Material(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(14),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(14),
                                    onTap: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => ChatThreadScreen(
                                            threadId:
                                                (thread['id'] ?? '').toString(),
                                            otherUserId: otherUserId,
                                            otherUserName: otherUserName,
                                          ),
                                        ),
                                      );
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                            color: AppColors.inputBorder),
                                      ),
                                      child: Row(
                                        children: [
                                          const CircleAvatar(
                                            radius: 22,
                                            backgroundColor: AppColors.infoBox,
                                            child: Icon(Icons.person,
                                                color: AppColors.textPrimary),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  otherUserName,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    color:
                                                        AppColors.textPrimary,
                                                    fontWeight: FontWeight.w700,
                                                      fontSize: 14,
                                                  ),
                                                ),
                                                if (productTitle
                                                    .trim()
                                                    .isNotEmpty)
                                                  Padding(
                                                    padding:
                                                        const EdgeInsets.only(
                                                            top: 2),
                                                    child: Text(
                                                      'Regarding: $productTitle',
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: const TextStyle(
                                                        color: AppColors
                                                            .textSecondary,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        fontSize: 12,
                                                      ),
                                                    ),
                                                  ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  lastMessage,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    color:
                                                        AppColors.textSecondary,
                                                    fontWeight: FontWeight.w500,
                                                    fontSize: 12,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.end,
                                            children: [
                                              Text(
                                                time,
                                                style: const TextStyle(
                                                  color:
                                                      AppColors.textSecondary,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                              if (unreadCount > 0)
                                                Container(
                                                  margin: const EdgeInsets.only(
                                                      top: 6),
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 6,
                                                    vertical: 2,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color:
                                                        const Color(0xFFD92D20),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            999),
                                                  ),
                                                  child: Text(
                                                    unreadCount > 99
                                                        ? '99+'
                                                        : unreadCount
                                                            .toString(),
                                                    style: const TextStyle(
                                                      color: Colors.white,
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.w700,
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
                              },
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 8),
                              itemCount: filtered.length,
                            );
                          },
                        ),
                      )
                    ],
                  ),
          ),
        ),
      ),
      bottomNavigationBar: CampusBottomNavBar(
        currentIndex: 2,
        onTap: (index) => BottomNavHelper.handleTap(
          context,
          index,
          currentIndex: 2,
        ),
      ),
    );
  }

  String _formatDateTime(DateTime? value) {
    if (value == null) return '';
    final local = value.toLocal();
    final now = DateTime.now();
    final sameDay = local.year == now.year &&
        local.month == now.month &&
        local.day == now.day;

    final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final minute = local.minute.toString().padLeft(2, '0');
    final amPm = local.hour >= 12 ? 'PM' : 'AM';

    if (sameDay) return '$hour:$minute $amPm';

    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    return '$day/$month';
  }
}
