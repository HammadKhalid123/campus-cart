enum ExchangeRequestStatus { pending, accepted, rejected, completed }

class ExchangeRequestModel {
  final String id;
  final String initiatorId;
  final String initiatorName;
  final String itemOfferedId;
  final String itemOfferedTitle;
  final String itemWantedId;
  final String itemWantedTitle;
  final String itemWantedOwnerId;
  final String? itemWantedOwnerName;
  final String? message;
  final ExchangeRequestStatus status;
  final DateTime createdAt;
  final DateTime? updatedAt;

  ExchangeRequestModel({
    required this.id,
    required this.initiatorId,
    required this.initiatorName,
    required this.itemOfferedId,
    required this.itemOfferedTitle,
    required this.itemWantedId,
    required this.itemWantedTitle,
    required this.itemWantedOwnerId,
    this.itemWantedOwnerName,
    this.message,
    required this.status,
    required this.createdAt,
    this.updatedAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'initiatorId': initiatorId,
      'initiatorName': initiatorName,
      'itemOfferedId': itemOfferedId,
      'itemOfferedTitle': itemOfferedTitle,
      'itemWantedId': itemWantedId,
      'itemWantedTitle': itemWantedTitle,
      'itemWantedOwnerId': itemWantedOwnerId,
      'itemWantedOwnerName': itemWantedOwnerName,
      'message': message,
      'status': status.toString().split('.').last,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }

  factory ExchangeRequestModel.fromJson(Map<String, dynamic> json) {
    return ExchangeRequestModel(
      id: json['id'] as String,
      initiatorId: json['initiatorId'] as String,
      initiatorName: json['initiatorName'] as String,
      itemOfferedId: json['itemOfferedId'] as String,
      itemOfferedTitle: json['itemOfferedTitle'] as String,
      itemWantedId: json['itemWantedId'] as String,
      itemWantedTitle: json['itemWantedTitle'] as String,
      itemWantedOwnerId: json['itemWantedOwnerId'] as String,
      itemWantedOwnerName: json['itemWantedOwnerName'] as String?,
      message: json['message'] as String?,
      status: _parseStatus(json['status']),
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'] as String)
          : null,
    );
  }

  static ExchangeRequestStatus _parseStatus(String? status) {
    switch (status) {
      case 'accepted':
        return ExchangeRequestStatus.accepted;
      case 'rejected':
        return ExchangeRequestStatus.rejected;
      case 'completed':
        return ExchangeRequestStatus.completed;
      default:
        return ExchangeRequestStatus.pending;
    }
  }
}
