// App-wide constants for the Campus Cart application

import 'dart:io';

import 'package:flutter_dotenv/flutter_dotenv.dart';

class AppConstants {
  // Verification email routing (optional):
  // Add VERIFICATION_CONTINUE_URL in .env and whitelist it in Firebase Auth
  // Authorized domains for best deliverability and trusted links.
  static String get verificationContinueUrl =>
      dotenv.env['VERIFICATION_CONTINUE_URL'] ?? '';

  // App identifiers used by ActionCodeSettings.
  static const String androidPackageName = 'com.example.campus_cart';
  static const String iosBundleId = 'com.example.campusCart';

  // Cloudinary (unsigned upload)
  static String get cloudinaryCloudName =>
      dotenv.env['CLOUDINARY_CLOUD_NAME'] ?? '';
  static String get cloudinaryUploadPreset =>
      dotenv.env['CLOUDINARY_UPLOAD_PRESET'] ?? '';

  // AI configuration (loaded from .env)
  static String get geminiApiKey =>
      dotenv.env['API_KEY'] ?? dotenv.env['GEMINI_API_KEY'] ?? '';
  static String get googleServerClientId =>
      dotenv.env['GOOGLE_SERVER_CLIENT_ID'] ?? '';
  static String get passwordEncryptionKey =>
      dotenv.env['PASSWORD_ENCRYPTION_KEY'] ?? '';
  static String get emailJsServiceId =>
      dotenv.env['EMAILJS_SERVICE_ID'] ?? '';
  static String get emailJsTemplateId =>
      dotenv.env['EMAILJS_TEMPLATE_ID'] ?? '';
  static String get emailJsPublicKey =>
      dotenv.env['EMAILJS_PUBLIC_KEY'] ?? '';
  static String get emailJsPrivateKey =>
      dotenv.env['EMAILJS_PRIVATE_KEY'] ?? '';
  static String get admobInterstitialAdUnitId {
    final envId = dotenv.env['ADMOB_INTERSTITIAL_AD_UNIT_ID'];
    if (envId != null && envId.isNotEmpty) {
      return envId;
    }
    if (Platform.isIOS) {
      return 'ca-app-pub-3940256099942544/4411468910'; // iOS Interstitial Test ID
    }
    return 'ca-app-pub-3940256099942544/1033173712'; // Android Interstitial Test ID
  }

  // EmailJS configuration (loaded from .env)
  static const String geminiModel = 'gemini-2.5-flash';

  // Product categories
  static const List<String> productCategories = [
    'Books',
    'Electronics',
    'Furniture',
    'Clothing',
    'Sports',
    'Accessories',
    'Kitchen',
    'Beauty',
    'Gadgets',
    'Other',
  ];

  // Product conditions
  static const List<String> productConditions = [
    'New',
    'Like New',
    'Good',
    'Fair',
  ];

  // Usage duration options
  static const List<String> usageDurations = [
    'Less than 1 month',
    '1-3 months',
    '3-6 months',
    '6-12 months',
    '1-2 years',
    'More than 2 years',
  ];

  // Image constraints
  static const int maxProductImages = 3;
  static const int maxProductVideos = 1;
  static const int maxImageSizeInMB = 10;

  // Form validation
  static const int minItemNameLength = 3;
  static const int maxItemNameLength = 100;
  static const int minDescriptionLength = 10;
  static const int maxDescriptionLength = 500;

  // Price constraints
  static const double minPrice = 0.0;
  static const double maxPrice = 999999.0;

  // Firebase collections
  static const String productsCollection = 'products';
  static const String usersCollection = 'users';
  static const String paymentsCollection = 'payments';
  static const String notificationsCollection = 'notifications';
  static const String chatThreadsCollection = 'chat_threads';
  static const String reviewsCollection = 'reviews';

  // Storage paths
  static const String productImagesPath = 'products';
  static const String profileImagesPath = 'profiles';
  static const String reviewImagesPath = 'reviews';
}
