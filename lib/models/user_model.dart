import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String email;
  final String fullName;
  final String course;
  final String academicYear;
  final String accommodation;
  final String? hostelName;
  final String? whatsappNumber;
  final String? profileImageUrl;
  final DateTime createdAt;
  final bool isVerified;

  UserModel({
    required this.uid,
    required this.email,
    required this.fullName,
    required this.course,
    required this.academicYear,
    required this.accommodation,
    this.hostelName,
    this.whatsappNumber,
    this.profileImageUrl,
    required this.createdAt,
    required this.isVerified,
  });

  // Convert UserModel to JSON
  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'email': email,
      'fullName': fullName,
      'course': course,
      'academicYear': academicYear,
      'accommodation': accommodation,
      'hostelName': hostelName,
      'whatsappNumber': whatsappNumber,
      'profileImageUrl': profileImageUrl,
      'createdAt': createdAt.toIso8601String(),
      'isVerified': isVerified,
    };
  }

  // Create UserModel from JSON
  factory UserModel.fromJson(Map<String, dynamic> json) {
    String readString(List<String> keys, {String fallback = ''}) {
      for (final key in keys) {
        final value = json[key];
        if (value is String && value.trim().isNotEmpty) {
          return value.trim();
        }
      }
      return fallback;
    }

    bool readBool(String key, {bool fallback = false}) {
      final value = json[key];
      if (value is bool) return value;
      if (value is String) {
        final normalized = value.trim().toLowerCase();
        if (normalized == 'true') return true;
        if (normalized == 'false') return false;
      }
      return fallback;
    }

    DateTime readDateTime(String key) {
      final value = json[key];

      if (value is Timestamp) {
        return value.toDate();
      }

      if (value is DateTime) {
        return value;
      }

      if (value is String && value.trim().isNotEmpty) {
        final parsed = DateTime.tryParse(value.trim());
        if (parsed != null) return parsed;
      }

      if (value is int) {
        return DateTime.fromMillisecondsSinceEpoch(value);
      }

      return DateTime.now();
    }

    return UserModel(
      uid: readString(['uid', 'userId']),
      email: readString(['email']),
      fullName: readString(['fullName', 'name']),
      course: readString(['course']),
      academicYear: readString(['academicYear', 'year']),
      accommodation: readString(['accommodation']),
      hostelName: readString(['hostelName'], fallback: '').isEmpty
          ? null
          : readString(['hostelName']),
      whatsappNumber: readString(['whatsappNumber'], fallback: '').isEmpty
          ? null
          : readString(['whatsappNumber']),
      profileImageUrl: readString(['profileImageUrl'], fallback: '').isEmpty
          ? null
          : readString(['profileImageUrl']),
      createdAt: readDateTime('createdAt'),
      isVerified: readBool('isVerified'),
    );
  }

  // Copy with method
  UserModel copyWith({
    String? uid,
    String? email,
    String? fullName,
    String? course,
    String? academicYear,
    String? accommodation,
    String? hostelName,
    String? whatsappNumber,
    String? profileImageUrl,
    DateTime? createdAt,
    bool? isVerified,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      course: course ?? this.course,
      academicYear: academicYear ?? this.academicYear,
      accommodation: accommodation ?? this.accommodation,
      hostelName: hostelName ?? this.hostelName,
      whatsappNumber: whatsappNumber ?? this.whatsappNumber,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      createdAt: createdAt ?? this.createdAt,
      isVerified: isVerified ?? this.isVerified,
    );
  }
}
