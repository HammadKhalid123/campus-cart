# Campus Cart

Campus Cart is a full-featured Flutter marketplace application designed exclusively for university students. It enables students to buy, sell, rent, and exchange products within their campus community through a secure, fast, and user-friendly platform.

Built using **Flutter** and **Firebase**, the application provides real-time data synchronization, secure authentication, AI-powered listing generation, notifications, and media uploads.

---

## Features

-  Firebase Authentication (Email Verification & Google Sign-In)
-  Buy, Sell, Rent & Exchange Products
-  AI-Powered Product Description Generator
-  Real-Time Chat System
-  Push & Local Notifications
-  Wishlist & Favorites
-  User Profiles
-  Image Upload with Cloudinary
-  Google Mobile Ads Integration
-  Secure Firestore Database
-  Background Tasks using Workmanager
-  Responsive & Modern Flutter UI

---

## Tech Stack

- Flutter
- Dart
- Firebase Authentication
- Cloud Firestore
- Firebase Cloud Messaging
- Cloudinary
- Google Mobile Ads
- Gemini API
- Workmanager

---

## Project Structure

```
lib/
├── Models/
├── Screens/
├── Widgets/
├── Services/
├── Providers/
├── Utils/
├── Helpers/
└── main.dart
```

---

## Getting Started

### Clone Repository

```bash
git clone https://github.com/HammadKhalid123/campus-cart.git
```

### Install Dependencies

```bash
flutter pub get
```

### Configure Environment Variables

Create a `.env` file in the project root and add:

```env
VERIFICATION_CONTINUE_URL=
PASSWORD_ENCRYPTION_KEY=
GOOGLE_SERVER_CLIENT_ID=
GEMINI_API_KEY=
EMAILJS_SERVICE_ID=
EMAILJS_TEMPLATE_ID=
EMAILJS_PUBLIC_KEY=
EMAILJS_PRIVATE_KEY=
CLOUDINARY_CLOUD_NAME=
CLOUDINARY_UPLOAD_PRESET=
ADMOB_INTERSTITIAL_AD_UNIT_ID=
```

### Configure Firebase

- Add `google-services.json` (Android)
- Add `GoogleService-Info.plist` (iOS)
- Generate `firebase_options.dart` using FlutterFire CLI
- Enable Firebase Authentication providers
- Deploy Firestore Rules

### Run the Project

```bash
flutter run
```

---

## Security

- Firebase Authentication
- Firestore Security Rules
- Secure Local Storage
- Encrypted Sensitive Data
- Environment Variables for API Keys

---

## Future Improvements

- Payment Gateway Integration
- Product Recommendation System
- Admin Dashboard
- Product Analytics
- Order History

---

⭐ If you found this project useful, don't forget to give it a star.