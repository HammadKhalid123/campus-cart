enum RentalRequestStatus { pending, accepted, declined, cancelled, active, returned }

class RentalRequestModel {
  final String id;
  final String productId;
  final String productTitle;
  final String productImageUrl;
  final String category;
  final String ownerId;
  final String ownerName;
  final String ownerPhone;
  final String renterId;
  final String renterName;
  final String renterPhone;
  final String rentalPrice;
  final String rentalDuration;
  final String status;
  final String? message;
  final DateTime createdAt;
  final DateTime? updatedAt;

  const RentalRequestModel({
    required this.id,
    required this.productId,
    required this.productTitle,
    required this.productImageUrl,
    required this.category,
    required this.ownerId,
    required this.ownerName,
    required this.ownerPhone,
    required this.renterId,
    required this.renterName,
    required this.renterPhone,
    required this.rentalPrice,
    required this.rentalDuration,
    required this.status,
    this.message,
    required this.createdAt,
    this.updatedAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'productId': productId,
      'productTitle': productTitle,
      'productImageUrl': productImageUrl,
      'category': category,
      'ownerId': ownerId,
      'ownerName': ownerName,
      'ownerPhone': ownerPhone,
      'renterId': renterId,
      'renterName': renterName,
      'renterPhone': renterPhone,
      'rentalPrice': rentalPrice,
      'rentalDuration': rentalDuration,
      'status': status,
      'message': message,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }

  factory RentalRequestModel.fromJson(Map<String, dynamic> json) {
    return RentalRequestModel(
      id: json['id'] as String? ?? '',
      productId: json['productId'] as String,
      productTitle: json['productTitle'] as String,
      productImageUrl: json['productImageUrl'] as String? ?? '',
      category: json['category'] as String,
      ownerId: json['ownerId'] as String,
      ownerName: json['ownerName'] as String? ?? 'Owner',
      ownerPhone: json['ownerPhone'] as String? ?? '',
      renterId: json['renterId'] as String,
      renterName: json['renterName'] as String? ?? 'Renter',
      renterPhone: json['renterPhone'] as String? ?? '',
      rentalPrice: json['rentalPrice'] as String? ?? '',
      rentalDuration: json['rentalDuration'] as String? ?? '',
      status: json['status'] as String? ?? RentalRequestStatus.pending.name,
      message: json['message'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'] as String)
          : null,
    );
  }

  RentalRequestModel copyWith({
    String? id,
    String? productId,
    String? productTitle,
    String? productImageUrl,
    String? category,
    String? ownerId,
    String? ownerName,
    String? ownerPhone,
    String? renterId,
    String? renterName,
    String? renterPhone,
    String? rentalPrice,
    String? rentalDuration,
    String? status,
    String? message,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return RentalRequestModel(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      productTitle: productTitle ?? this.productTitle,
      productImageUrl: productImageUrl ?? this.productImageUrl,
      category: category ?? this.category,
      ownerId: ownerId ?? this.ownerId,
      ownerName: ownerName ?? this.ownerName,
      ownerPhone: ownerPhone ?? this.ownerPhone,
      renterId: renterId ?? this.renterId,
      renterName: renterName ?? this.renterName,
      renterPhone: renterPhone ?? this.renterPhone,
      rentalPrice: rentalPrice ?? this.rentalPrice,
      rentalDuration: rentalDuration ?? this.rentalDuration,
      status: status ?? this.status,
      message: message ?? this.message,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
