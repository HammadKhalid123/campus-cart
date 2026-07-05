import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/app_notification_model.dart';
import '../models/product_model.dart';
import '../models/rental_request_model.dart';
import '../models/exchange_request_model.dart';
import 'product_processing_service.dart';
import '../utils/app_constants.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String _normalizedRentalStatus(dynamic status) {
    return status?.toString().trim().toLowerCase() ?? '';
  }

  // ==================== PRODUCTS ====================

  // Add new product
  Future<String> addProduct({required ProductModel product}) async {
    try {
      final docRef =
          await _firestore.collection('products').add(product.toJson());
      // Update document with its own ID
      await docRef.update({'id': docRef.id});
      return docRef.id;
    } catch (e) {
      throw Exception('Failed to add product: $e');
    }
  }

  // Get all products
  Future<List<ProductModel>> getAllProducts() async {
    try {
      final snapshot = await _firestore
          .collection('products')
          .where('isAvailable', isEqualTo: true)
          .orderBy('createdAt', descending: true)
          .get();
      return snapshot.docs
          .map((doc) => ProductModel.fromJson(doc.data()))
          .toList();
    } on FirebaseException catch (e) {
      // Fallback for projects missing composite index on isAvailable + createdAt.
      if (e.code == 'failed-precondition') {
        final snapshot = await _firestore.collection('products').get();
        final products = snapshot.docs
            .map((doc) => ProductModel.fromJson(doc.data()))
            .where((product) => product.isAvailable)
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return products;
      }
      throw Exception('Failed to get products: ${e.message ?? e.code}');
    } catch (e) {
      throw Exception('Failed to get products: $e');
    }
  }

  // Get products by category
  Future<List<ProductModel>> getProductsByCategory({
    required String category,
  }) async {
    try {
      final snapshot = await _firestore
          .collection('products')
          .where('category', isEqualTo: category)
          .where('isAvailable', isEqualTo: true)
          .orderBy('createdAt', descending: true)
          .get();
      return snapshot.docs
          .map((doc) => ProductModel.fromJson(doc.data()))
          .toList();
    } catch (e) {
      throw Exception('Failed to get products by category: $e');
    }
  }

  // Get products by listing type (buy, sell, rent, exchange)
  Future<List<ProductModel>> getProductsByListingType({
    required String listingType,
  }) async {
    try {
      final snapshot = await _firestore
          .collection('products')
          .where('listingType', isEqualTo: listingType)
          .where('isAvailable', isEqualTo: true)
          .orderBy('createdAt', descending: true)
          .get();
      return snapshot.docs
          .map((doc) => ProductModel.fromJson(doc.data()))
          .toList();
    } catch (e) {
      throw Exception('Failed to get products by listing type: $e');
    }
  }

  // Get single product
  Future<ProductModel?> getProduct({required String productId}) async {
    try {
      final doc = await _firestore.collection('products').doc(productId).get();
      if (doc.exists) {
        return ProductModel.fromJson(doc.data()!);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get product: $e');
    }
  }

  // Get products by seller ID
  Future<List<ProductModel>> getProductsBySeller(
      {required String sellerId}) async {
    try {
      final snapshot = await _firestore
          .collection('products')
          .where('sellerId', isEqualTo: sellerId)
          .orderBy('createdAt', descending: true)
          .get();
      return snapshot.docs
          .map((doc) => ProductModel.fromJson(doc.data()))
          .toList();
    } on FirebaseException catch (e) {
      // Fallback for projects missing composite index on sellerId + createdAt.
      if (e.code == 'failed-precondition') {
        final snapshot = await _firestore.collection('products').get();
        final products = snapshot.docs
            .map((doc) => ProductModel.fromJson(doc.data()))
            .where((product) => product.sellerId == sellerId)
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return products;
      }
      throw Exception('Failed to get seller products: ${e.message ?? e.code}');
    } catch (e) {
      throw Exception('Failed to get seller products: $e');
    }
  }

  // Search products by title/description
  Future<List<ProductModel>> searchProducts({required String query}) async {
    try {
      final snapshot = await _firestore
          .collection('products')
          .where('isAvailable', isEqualTo: true)
          .orderBy('createdAt', descending: true)
          .get();

      final products = snapshot.docs
          .map((doc) => ProductModel.fromJson(doc.data()))
          .toList();

      return ProductProcessingService.filterByQuery(
        products: products,
        query: query,
      );
    } catch (e) {
      throw Exception('Failed to search products: $e');
    }
  }

  // Update product
  Future<void> updateProduct({
    required String productId,
    required Map<String, dynamic> updates,
  }) async {
    try {
      updates['updatedAt'] = DateTime.now().toIso8601String();
      await _firestore.collection('products').doc(productId).update(updates);
    } catch (e) {
      throw Exception('Failed to update product: $e');
    }
  }

  // Delete product
  Future<void> deleteProduct({required String productId}) async {
    try {
      await _firestore.collection('products').doc(productId).delete();
    } catch (e) {
      throw Exception('Failed to delete product: $e');
    }
  }

  // Increment view count
  Future<void> incrementViewCount({required String productId}) async {
    try {
      await _firestore.collection('products').doc(productId).update({
        'viewCount': FieldValue.increment(1),
      });
    } catch (e) {
      throw Exception('Failed to increment view count: $e');
    }
  }

  // ==================== RENTALS ====================

  Future<String> createRentalRequest({
    required RentalRequestModel request,
  }) async {
    try {
      final docRef =
          await _firestore.collection('rental_requests').add(request.toJson());
      await docRef.update({'id': docRef.id});
      return docRef.id;
    } catch (e) {
      throw Exception('Failed to create rental request: $e');
    }
  }

  Future<List<RentalRequestModel>> getRentalRequestsByRenter({
    required String renterId,
  }) async {
    try {
      final snapshot = await _firestore
          .collection('rental_requests')
          .where('renterId', isEqualTo: renterId)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => RentalRequestModel.fromJson(doc.data()))
          .toList();
    } on FirebaseException catch (e) {
      if (e.code == 'failed-precondition') {
        final snapshot = await _firestore.collection('rental_requests').get();
        final requests = snapshot.docs
            .map((doc) => RentalRequestModel.fromJson(doc.data()))
            .where((request) => request.renterId == renterId)
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return requests;
      }
      throw Exception('Failed to get rental requests: ${e.message ?? e.code}');
    } catch (e) {
      throw Exception('Failed to get rental requests: $e');
    }
  }

  Future<List<RentalRequestModel>> getRentalRequestsByOwner({
    required String ownerId,
  }) async {
    try {
      final snapshot = await _firestore
          .collection('rental_requests')
          .where('ownerId', isEqualTo: ownerId)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => RentalRequestModel.fromJson(doc.data()))
          .toList();
    } on FirebaseException catch (e) {
      if (e.code == 'failed-precondition') {
        final snapshot = await _firestore.collection('rental_requests').get();
        final requests = snapshot.docs
            .map((doc) => RentalRequestModel.fromJson(doc.data()))
            .where((request) => request.ownerId == ownerId)
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return requests;
      }
      throw Exception('Failed to get rental requests: ${e.message ?? e.code}');
    } catch (e) {
      throw Exception('Failed to get rental requests: $e');
    }
  }

  Future<void> updateRentalRequestStatus({
    required String requestId,
    required RentalRequestStatus status,
  }) async {
    try {
      final now = DateTime.now().toIso8601String();
      final requestRef =
          _firestore.collection('rental_requests').doc(requestId);

      await _firestore.runTransaction((transaction) async {
        final requestSnapshot = await transaction.get(requestRef);
        if (!requestSnapshot.exists) {
          throw Exception('Rental request not found');
        }

        final requestData = requestSnapshot.data() ?? <String, dynamic>{};
        final productId = (requestData['productId'] ?? '').toString();

        transaction.update(requestRef, {
          'status': status.name,
          'updatedAt': now,
        });

        if (productId.isNotEmpty &&
            (status == RentalRequestStatus.accepted ||
                status == RentalRequestStatus.returned)) {
          final productRef = _firestore.collection('products').doc(productId);
          transaction.update(productRef, {
            'isAvailable': status == RentalRequestStatus.returned,
            'updatedAt': now,
          });
        }
      });

      if (status == RentalRequestStatus.accepted) {
        final requestSnapshot = await requestRef.get();
        final requestData = requestSnapshot.data() ?? <String, dynamic>{};
        final productId = (requestData['productId'] ?? '').toString();

        if (productId.isNotEmpty) {
          final pendingSnapshot = await _firestore
              .collection('rental_requests')
              .where('productId', isEqualTo: productId)
              .where('status', isEqualTo: RentalRequestStatus.pending.name)
              .get();

          final batch = _firestore.batch();
          for (final doc in pendingSnapshot.docs) {
            if (doc.id == requestId) continue;
            batch.update(doc.reference, {
              'status': RentalRequestStatus.declined.name,
              'updatedAt': now,
            });
          }
          await batch.commit();
        }
      }
    } catch (e) {
      throw Exception('Failed to update rental request: $e');
    }
  }

  Future<Set<String>> getCurrentlyRentedProductIds({
    required List<String> productIds,
  }) async {
    if (productIds.isEmpty) return <String>{};

    try {
      final rentedIds = <String>{};

      for (var i = 0; i < productIds.length; i += 10) {
        final end = (i + 10) > productIds.length ? productIds.length : (i + 10);
        final chunk = productIds.sublist(i, end);

        final snapshot = await _firestore
            .collection('rental_requests')
            .where('productId', whereIn: chunk)
            .get();

        for (final doc in snapshot.docs) {
          final data = doc.data();
          final status = _normalizedRentalStatus(data['status']);
          if (status == RentalRequestStatus.accepted.name ||
              status == RentalRequestStatus.active.name) {
            final productId = (data['productId'] ?? '').toString();
            if (productId.isNotEmpty) {
              rentedIds.add(productId);
            }
          }
        }
      }

      return rentedIds;
    } catch (e) {
      throw Exception('Failed to get currently rented products: $e');
    }
  }

  // ==================== PAYMENTS ====================

  Future<String> createPaymentRecord({
    required ProductModel product,
    required String buyerId,
    required String buyerName,
    required String paymentMethod,
    required String paymentStatus,
    required double itemAmount,
    required double platformFee,
    required double protectionFee,
    required double totalAmount,
    Map<String, dynamic>? paymentDetails,
    bool reserveProduct = false,
  }) async {
    try {
      if (product.id.trim().isEmpty) {
        throw Exception('Missing product ID for checkout');
      }

      final paymentRef =
          _firestore.collection(AppConstants.paymentsCollection).doc();
      final productRef = _firestore
          .collection(AppConstants.productsCollection)
          .doc(product.id);
      final timestamp = DateTime.now().toIso8601String();

      await _firestore.runTransaction((transaction) async {
        final productSnapshot = await transaction.get(productRef);
        if (!productSnapshot.exists) {
          throw Exception('Product no longer exists');
        }

        final isAvailable =
            productSnapshot.data()?['isAvailable'] as bool? ?? true;
        if (!isAvailable) {
          throw Exception('This item is no longer available');
        }

        transaction.set(paymentRef, {
          'id': paymentRef.id,
          'productId': product.id,
          'productTitle': product.title,
          'sellerId': product.sellerId,
          'buyerId': buyerId,
          'buyerName': buyerName,
          'paymentMethod': paymentMethod,
          'status': paymentStatus,
          'itemAmount': itemAmount,
          'platformFee': platformFee,
          'protectionFee': protectionFee,
          'totalAmount': totalAmount,
          'paymentDetails': paymentDetails ?? {},
          'createdAt': timestamp,
          'updatedAt': timestamp,
        });

        if (reserveProduct) {
          transaction.update(productRef, {
            'isAvailable': false,
            'updatedAt': timestamp,
          });
        }
      });

      return paymentRef.id;
    } catch (e) {
      throw Exception('Failed to create payment record: $e');
    }
  }

  Future<void> markPaymentSuccessful({
    required String paymentId,
    required String productId,
    String? gatewayReference,
  }) async {
    try {
      final paymentRef =
          _firestore.collection(AppConstants.paymentsCollection).doc(paymentId);
      final productRef =
          _firestore.collection(AppConstants.productsCollection).doc(productId);
      final timestamp = DateTime.now().toIso8601String();

      await _firestore.runTransaction((transaction) async {
        final paymentSnapshot = await transaction.get(paymentRef);
        if (!paymentSnapshot.exists) {
          throw Exception('Payment record not found');
        }

        final productSnapshot = await transaction.get(productRef);
        if (!productSnapshot.exists) {
          throw Exception('Product no longer exists');
        }

        transaction.update(paymentRef, {
          'status': 'paid',
          'paidAt': timestamp,
          'gatewayReference': gatewayReference,
          'updatedAt': timestamp,
        });

        transaction.update(productRef, {
          'isAvailable': false,
          'updatedAt': timestamp,
        });
      });
    } catch (e) {
      throw Exception('Failed to mark payment successful: $e');
    }
  }

  Future<void> markPaymentFailed({
    required String paymentId,
    required String reason,
  }) async {
    try {
      await _firestore
          .collection(AppConstants.paymentsCollection)
          .doc(paymentId)
          .update({
        'status': 'failed',
        'failureReason': reason,
        'updatedAt': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      throw Exception('Failed to mark payment failed: $e');
    }
  }

  Future<void> updatePaymentStatus({
    required String paymentId,
    required String status,
    Map<String, dynamic>? updates,
  }) async {
    try {
      final payload = {
        'status': status,
        'updatedAt': DateTime.now().toIso8601String(),
        ...?updates,
      };
      await _firestore
          .collection(AppConstants.paymentsCollection)
          .doc(paymentId)
          .update(payload);
    } catch (e) {
      throw Exception('Failed to update payment status: $e');
    }
  }

  Stream<List<Map<String, dynamic>>> getPaymentsByBuyerStream({
    required String buyerId,
  }) {
    return _firestore
        .collection(AppConstants.paymentsCollection)
        .where('buyerId', isEqualTo: buyerId)
        .snapshots()
        .map((snapshot) {
      final records = snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = data['id'] ?? doc.id;
        return data;
      }).toList();

      records.sort((a, b) {
        final aTime = DateTime.tryParse((a['createdAt'] ?? '').toString()) ??
            DateTime.fromMillisecondsSinceEpoch(0);
        final bTime = DateTime.tryParse((b['createdAt'] ?? '').toString()) ??
            DateTime.fromMillisecondsSinceEpoch(0);
        return bTime.compareTo(aTime);
      });

      return records;
    });
  }

  // ==================== NOTIFICATIONS ====================

  Future<String> createNotification({
    required String userId,
    required String title,
    required String body,
    required String type,
    String? referenceId,
  }) async {
    try {
      final docRef =
          _firestore.collection(AppConstants.notificationsCollection).doc();
      final payload = {
        'id': docRef.id,
        'userId': userId,
        'title': title,
        'body': body,
        'type': type,
        'isRead': false,
        'referenceId': referenceId,
        'createdAt': DateTime.now().toIso8601String(),
      };
      await docRef.set(payload);
      return docRef.id;
    } catch (e) {
      throw Exception('Failed to create notification: $e');
    }
  }

  Stream<List<AppNotificationModel>> getNotificationsStream({
    required String userId,
  }) {
    return _firestore
        .collection(AppConstants.notificationsCollection)
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
      final notifications = snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = data['id'] ?? doc.id;
        return AppNotificationModel.fromJson(data);
      }).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return notifications;
    });
  }

  String getChatThreadId({
    required String userA,
    required String userB,
  }) {
    final ids = [userA.trim(), userB.trim()]..sort();
    return '${ids[0]}_${ids[1]}';
  }

  Future<String> ensureChatThread({
    required String currentUserId,
    required String otherUserId,
    required String currentUserName,
    required String otherUserName,
    String? productId,
    String? productTitle,
  }) async {
    try {
      final threadId =
          getChatThreadId(userA: currentUserId, userB: otherUserId);
      final threadRef = _firestore
          .collection(AppConstants.chatThreadsCollection)
          .doc(threadId);

      final snapshot = await threadRef.get();
      final now = DateTime.now().toIso8601String();

      if (!snapshot.exists) {
        await threadRef.set({
          'id': threadId,
          'participants': [currentUserId, otherUserId],
          'participantNames': {
            currentUserId: currentUserName,
            otherUserId: otherUserName,
          },
          'unreadCountBy': {
            currentUserId: 0,
            otherUserId: 0,
          },
          'productId': productId,
          'productTitle': productTitle,
          'lastMessage': 'Chat started',
          'lastSenderId': currentUserId,
          'lastMessageAt': now,
          'updatedAt': now,
          'createdAt': now,
        });
      } else {
        await threadRef.update({
          'participantNames': {
            currentUserId: currentUserName,
            otherUserId: otherUserName,
          },
          'unreadCountBy.$currentUserId': 0,
          'unreadCountBy.$otherUserId': 0,
          'productId': productId,
          'productTitle': productTitle,
          'updatedAt': now,
        });
      }

      return threadId;
    } catch (e) {
      throw Exception('Failed to ensure chat thread: $e');
    }
  }

  Future<void> sendChatMessage({
    required String threadId,
    required String senderId,
    required String receiverId,
    required String senderName,
    required String text,
    List<String> imageUrls = const [],
  }) async {
    try {
      final cleaned = text.trim();
      final cleanedImageUrls = imageUrls
          .map((url) => url.trim())
          .where((url) => url.isNotEmpty)
          .toList(growable: false);
      if (cleaned.isEmpty && cleanedImageUrls.isEmpty) return;

      final preview = cleaned.isNotEmpty
          ? cleaned
          : 'Shared ${cleanedImageUrls.length} image${cleanedImageUrls.length == 1 ? '' : 's'}';

      final now = DateTime.now().toIso8601String();
      final messageRef = _firestore
          .collection(AppConstants.chatThreadsCollection)
          .doc(threadId)
          .collection('messages')
          .doc();

      await _firestore.runTransaction((transaction) async {
        final threadRef = _firestore
            .collection(AppConstants.chatThreadsCollection)
            .doc(threadId);
        final threadSnapshot = await transaction.get(threadRef);
        if (!threadSnapshot.exists) {
          throw Exception('Chat thread no longer exists');
        }

        transaction.set(messageRef, {
          'id': messageRef.id,
          'threadId': threadId,
          'senderId': senderId,
          'receiverId': receiverId,
          'senderName': senderName,
          'text': cleaned,
          'imageUrls': cleanedImageUrls,
          'createdAt': now,
        });

        transaction.update(threadRef, {
          'lastMessage': preview,
          'lastSenderId': senderId,
          'lastMessageAt': now,
          'unreadCountBy.$senderId': 0,
          'unreadCountBy.$receiverId': FieldValue.increment(1),
          'updatedAt': now,
        });
      });

      await createNotification(
        userId: receiverId,
        title: 'New Message',
        body: cleaned.isNotEmpty
            ? cleanedImageUrls.isNotEmpty
                ? '$senderName: $cleaned (${cleanedImageUrls.length} image${cleanedImageUrls.length == 1 ? '' : 's'})'
                : '$senderName: $cleaned'
            : '$senderName sent ${cleanedImageUrls.length} image${cleanedImageUrls.length == 1 ? '' : 's'}',
        type: 'chat',
        referenceId: threadId,
      );
    } catch (e) {
      throw Exception('Failed to send chat message: $e');
    }
  }

  Stream<List<Map<String, dynamic>>> getUserChatThreadsStream({
    required String userId,
  }) {
    return _firestore
        .collection(AppConstants.chatThreadsCollection)
        .where('participants', arrayContains: userId)
        .snapshots()
        .map((snapshot) {
      final threads = snapshot.docs.map((doc) {
        /// ✅ FORCE SAFE CAST
        final data = Map<String, dynamic>.from(doc.data() as Map);

        return {
          'id': data['id'] ?? doc.id,
          ...data,
        };
      }).toList();

      threads.sort((a, b) {
        final aTime =
            DateTime.tryParse((a['lastMessageAt'] ?? '').toString()) ??
                DateTime.fromMillisecondsSinceEpoch(0);
        final bTime =
            DateTime.tryParse((b['lastMessageAt'] ?? '').toString()) ??
                DateTime.fromMillisecondsSinceEpoch(0);
        return bTime.compareTo(aTime);
      });

      return threads;
    });
  }

  Stream<int> getUnreadChatsCountStream({
    required String userId,
  }) {
    return getUserChatThreadsStream(userId: userId).map((threads) {
      var total = 0;
      for (final thread in threads) {
        final unreadMap = (thread['unreadCountBy'] as Map?) ?? const {};
        final unreadValue = unreadMap[userId];
        if (unreadValue is int) {
          total += unreadValue;
        } else {
          total += int.tryParse((unreadValue ?? '0').toString()) ?? 0;
        }
      }
      return total;
    });
  }

  Future<void> markChatThreadAsRead({
    required String threadId,
    required String userId,
  }) async {
    try {
      await _firestore
          .collection(AppConstants.chatThreadsCollection)
          .doc(threadId)
          .update({
        'unreadCountBy.$userId': 0,
        'updatedAt': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      throw Exception('Failed to mark chat thread as read: $e');
    }
  }

  Stream<List<Map<String, dynamic>>> getChatMessagesStream({
    required String threadId,
  }) {
    return _firestore
        .collection(AppConstants.chatThreadsCollection)
        .doc(threadId)
        .collection('messages')
        .snapshots()
        .map((snapshot) {
      final messages = snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = data['id'] ?? doc.id;
        return data;
      }).toList();

      messages.sort((a, b) {
        final aTime = DateTime.tryParse((a['createdAt'] ?? '').toString()) ??
            DateTime.fromMillisecondsSinceEpoch(0);
        final bTime = DateTime.tryParse((b['createdAt'] ?? '').toString()) ??
            DateTime.fromMillisecondsSinceEpoch(0);
        return aTime.compareTo(bTime);
      });

      return messages;
    });
  }

  Stream<int> getUnreadNotificationsCountStream({
    required String userId,
  }) {
    return _firestore
        .collection(AppConstants.notificationsCollection)
        .where('userId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  Future<void> markNotificationAsRead({required String notificationId}) async {
    try {
      await _firestore
          .collection(AppConstants.notificationsCollection)
          .doc(notificationId)
          .update({
        'isRead': true,
      });
    } catch (e) {
      throw Exception('Failed to mark notification as read: $e');
    }
  }

  Future<void> markAllNotificationsAsRead({required String userId}) async {
    try {
      final snapshot = await _firestore
          .collection(AppConstants.notificationsCollection)
          .where('userId', isEqualTo: userId)
          .where('isRead', isEqualTo: false)
          .get();

      if (snapshot.docs.isEmpty) return;

      final batch = _firestore.batch();
      for (final doc in snapshot.docs) {
        batch.update(doc.reference, {'isRead': true});
      }
      await batch.commit();
    } catch (e) {
      throw Exception('Failed to mark all notifications as read: $e');
    }
  }

  Future<Map<String, int>> getAcceptedRentalCountsByProduct({
    required List<String> productIds,
  }) async {
    if (productIds.isEmpty) return {};

    try {
      final counts = <String, int>{};

      for (var i = 0; i < productIds.length; i += 10) {
        final end = (i + 10) > productIds.length ? productIds.length : (i + 10);
        final chunk = productIds.sublist(i, end);

        final snapshot = await _firestore
            .collection('rental_requests')
            .where('productId', whereIn: chunk)
            .get();

        for (final doc in snapshot.docs) {
          final data = doc.data();
          final status = _normalizedRentalStatus(data['status']);
          if (status == RentalRequestStatus.accepted.name ||
              status == RentalRequestStatus.active.name ||
              status == RentalRequestStatus.returned.name) {
            final productId = (data['productId'] ?? '').toString();
            if (productId.isEmpty) continue;
            counts[productId] = (counts[productId] ?? 0) + 1;
          }
        }
      }

      return counts;
    } catch (e) {
      throw Exception('Failed to get rental counts: $e');
    }
  }

  // Ye ma ne new bnaya ha
  // ✅ YEH NAYA FUNCTION ADD KARO (kisi existing function ko mat hatao)
Future<String> createOrGetChatThread({
  required String productId,
  required String buyerId,
  required String sellerId,
  required String productTitle,
  required String buyerName,    // Current user ka name
  required String sellerName,   // Jis se chat ho rahi hai us ka name
}) async {
  try {
    final threadId = '${buyerId}_${sellerId}_$productId';
    
    final threadRef = _firestore
        .collection(AppConstants.chatThreadsCollection)
        .doc(threadId);
    
    final threadDoc = await threadRef.get();
    
    if (threadDoc.exists) {
      // ✅ Update names agar change hue hain
      await threadRef.update({
        'participantNames.$buyerId': buyerName,
        'participantNames.$sellerId': sellerName,
      });
      return threadId;
    }
    
    final now = DateTime.now().toIso8601String();
    
    final threadData = {
      'id': threadId,
      'participants': [buyerId, sellerId],
      'participantNames': {
        buyerId: buyerName,   // Jo current user hai
        sellerId: sellerName,  // Jis se chat ho rahi hai (ye seller hai)
      },
      'productId': productId,
      'productTitle': productTitle,
      'lastMessage': '',
      'lastMessageAt': now,
      'lastSenderId': null,
      'createdAt': now,
      'updatedAt': now,
      'unreadCountBy': {
        buyerId: 0,
        sellerId: 0,
      },
    };
    
    await threadRef.set(threadData);
    
    return threadId;
    
  } catch (e) {
    throw Exception('Failed to create chat thread: $e');
  }
}
  // ==================== EXCHANGE ====================

  Future<String> createExchangeRequest({
    required ExchangeRequestModel request,
  }) async {
    try {
      final docRef = await _firestore
          .collection('exchange_requests')
          .add(request.toJson());
      await docRef.update({'id': docRef.id});
      return docRef.id;
    } catch (e) {
      throw Exception('Failed to create exchange request: $e');
    }
  }

  Future<List<ProductModel>> getExchangeListings() async {
    try {
      final snapshot = await _firestore
          .collection('products')
          .where('listingType', isEqualTo: 'exchange')
          .where('isAvailable', isEqualTo: true)
          .orderBy('createdAt', descending: true)
          .get();
      return snapshot.docs
          .map((doc) => ProductModel.fromJson(doc.data()))
          .toList();
    } on FirebaseException catch (e) {
      if (e.code == 'failed-precondition') {
        final snapshot = await _firestore
            .collection('products')
            .where('listingType', isEqualTo: 'exchange')
            .where('isAvailable', isEqualTo: true)
            .get();

        final listings = snapshot.docs
            .map((doc) => ProductModel.fromJson(doc.data()))
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

        return listings;
      }
      throw Exception(
          'Failed to get exchange listings: ${e.message ?? e.code}');
    } catch (e) {
      throw Exception('Failed to get exchange listings: $e');
    }
  }

  Stream<List<ExchangeRequestModel>> getExchangeRequestsByUserStream({
    required String userId,
  }) {
    return _firestore
        .collection('exchange_requests')
        .where('initiatorId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) {
              final data = doc.data();
              data['id'] = data['id'] ?? doc.id;
              return ExchangeRequestModel.fromJson(data);
            }).toList()
              ..sort((a, b) => b.createdAt.compareTo(a.createdAt)));
  }

  Stream<List<ExchangeRequestModel>> getReceivedExchangeRequestsStream({
    required String userId,
  }) {
    return _firestore
        .collection('exchange_requests')
        .where('itemWantedOwnerId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) {
              final data = doc.data();
              data['id'] = data['id'] ?? doc.id;
              return ExchangeRequestModel.fromJson(data);
            }).toList()
              ..sort((a, b) => b.createdAt.compareTo(a.createdAt)));
  }

  Future<void> updateExchangeRequestStatus({
    required String requestId,
    required ExchangeRequestStatus status,
  }) async {
    try {
      await _firestore.collection('exchange_requests').doc(requestId).update({
        'status': status.toString().split('.').last,
        'updatedAt': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      throw Exception('Failed to update exchange request: $e');
    }
  }

  // ==================== FAVORITES ====================

  // Add to favorites
  Future<void> addToFavorites({
    required String userId,
    required String productId,
  }) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('favorites')
          .doc(productId)
          .set(
        {
          'productId': productId,
          'addedAt': DateTime.now().toIso8601String(),
        },
      );
    } catch (e) {
      throw Exception('Failed to add to favorites: $e');
    }
  }

  // Remove from favorites
  Future<void> removeFromFavorites({
    required String userId,
    required String productId,
  }) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('favorites')
          .doc(productId)
          .delete();
    } catch (e) {
      throw Exception('Failed to remove from favorites: $e');
    }
  }

  // Get favorite products
  Future<List<ProductModel>> getFavoriteProducts(
      {required String userId}) async {
    try {
      final favSnapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('favorites')
          .get();

      final products = <ProductModel>[];
      for (final doc in favSnapshot.docs) {
        final productId = doc['productId'] as String;
        final product = await getProduct(productId: productId);
        if (product != null) {
          products.add(product);
        }
      }
      return products;
    } catch (e) {
      throw Exception('Failed to get favorite products: $e');
    }
  }

  // Check if product is favorited
  Future<bool> isFavorited({
    required String userId,
    required String productId,
  }) async {
    try {
      final doc = await _firestore
          .collection('users')
          .doc(userId)
          .collection('favorites')
          .doc(productId)
          .get();
      return doc.exists;
    } catch (e) {
      throw Exception('Failed to check favorite status: $e');
    }
  }

  // ==================== SUPPORT ====================

  // Submit support/help request
  Future<void> submitSupportRequest({
    required String userId,
    required String userEmail,
    required String subject,
    required String message,
  }) async {
    try {
      await _firestore.collection('support_requests').add({
        'userId': userId,
        'userEmail': userEmail,
        'subject': subject,
        'message': message,
        'status': 'open',
        'createdAt': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      throw Exception('Failed to submit support request: $e');
    }
  }

  // ==================== REAL-TIME STREAMS ====================

  // Stream all products
  Stream<List<ProductModel>> getProductsStream() {
    return _firestore
        .collection('products')
        .where('isAvailable', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ProductModel.fromJson(doc.data()))
            .toList());
  }

  // Stream products by category
  Stream<List<ProductModel>> getProductsByCategoryStream(
      {required String category}) {
    return _firestore
        .collection('products')
        .where('category', isEqualTo: category)
        .where('isAvailable', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ProductModel.fromJson(doc.data()))
            .toList());
  }
}
