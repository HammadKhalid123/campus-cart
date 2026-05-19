import '../services/encryption_service.dart';

enum ListingType { buy, sell, rent, exchange }

class ProductModel {
  final String id;
  final String sellerId;
  final String title;
  final String description;
  final String category;
  final ListingType listingType;
  final double? price;
  final String? rentalPrice; // For rent listings
  final String? rentalDuration; // e.g., "per day", "per week"
  final String condition; // New, Like New, Good, Fair
  final List<String> imageUrls;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final bool isAvailable;
  final Map<String, dynamic>? sellerInfo; // Name, hostel, year
  final String? exchangeWantedItem; // What they want in exchange
  final int viewCount;

  ProductModel({
    required this.id,
    required this.sellerId,
    required this.title,
    required this.description,
    required this.category,
    required this.listingType,
    this.price,
    this.rentalPrice,
    this.rentalDuration,
    required this.condition,
    required this.imageUrls,
    required this.createdAt,
    this.updatedAt,
    required this.isAvailable,
    this.sellerInfo,
    this.exchangeWantedItem,
    this.viewCount = 0,
  });

  // Convert ProductModel to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'sellerId': sellerId,
      'title': title,
      'description': description,
      'category': category,
      'listingType': listingType.toString().split('.').last,
      'price': price,
      'rentalPrice': rentalPrice,
      'rentalDuration': rentalDuration,
      'condition': condition,
      'imageUrls': imageUrls.map((u) => EncryptionService.encryptString(u)).toList(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'isAvailable': isAvailable,
      'sellerInfo': sellerInfo,
      'exchangeWantedItem': exchangeWantedItem,
      'viewCount': viewCount,
    };
  }

  // Create ProductModel from JSON
  factory ProductModel.fromJson(Map<String, dynamic> json) {
    return ProductModel(
      id: json['id'] as String,
      sellerId: json['sellerId'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      category: json['category'] as String,
      listingType: _parseListingType(json['listingType']),
      price: json['price'] as double?,
      rentalPrice: json['rentalPrice'] as String?,
      rentalDuration: json['rentalDuration'] as String?,
      condition: json['condition'] as String,
        imageUrls: (json['imageUrls'] as List? ?? [])
          .map((e) => EncryptionService.decryptString(e?.toString() ?? ''))
          .where((s) => s.isNotEmpty)
          .cast<String>()
          .toList(),
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: json['updatedAt'] != null ? DateTime.parse(json['updatedAt'] as String) : null,
      isAvailable: json['isAvailable'] as bool? ?? true,
      sellerInfo: json['sellerInfo'] as Map<String, dynamic>?,
      exchangeWantedItem: json['exchangeWantedItem'] as String?,
      viewCount: json['viewCount'] as int? ?? 0,
    );
  }

  // Helper function to parse ListingType
  static ListingType _parseListingType(String? type) {
    switch (type) {
      case 'sell':
        return ListingType.sell;
      case 'rent':
        return ListingType.rent;
      case 'exchange':
        return ListingType.exchange;
      default:
        return ListingType.buy;
    }
  }

  // Copy with method
  ProductModel copyWith({
    String? id,
    String? sellerId,
    String? title,
    String? description,
    String? category,
    ListingType? listingType,
    double? price,
    String? rentalPrice,
    String? rentalDuration,
    String? condition,
    List<String>? imageUrls,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isAvailable,
    Map<String, dynamic>? sellerInfo,
    String? exchangeWantedItem,
    int? viewCount,
  }) {
    return ProductModel(
      id: id ?? this.id,
      sellerId: sellerId ?? this.sellerId,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      listingType: listingType ?? this.listingType,
      price: price ?? this.price,
      rentalPrice: rentalPrice ?? this.rentalPrice,
      rentalDuration: rentalDuration ?? this.rentalDuration,
      condition: condition ?? this.condition,
      imageUrls: imageUrls ?? this.imageUrls,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isAvailable: isAvailable ?? this.isAvailable,
      sellerInfo: sellerInfo ?? this.sellerInfo,
      exchangeWantedItem: exchangeWantedItem ?? this.exchangeWantedItem,
      viewCount: viewCount ?? this.viewCount,
    );
  }
}
