# Campus Cart - Complete University Viva Technical Report

**Project:** campus_cart  
**Path:** d:\Flutter_project\campus_cart  
**Language:** Roman English  
**Prepared for:** University Viva / FYP Defense  

---

## Table of Contents

1. Project Overview  
2. Complete Folder Structure Analysis  
3. Flutter Architecture  
4. Models Analysis  
5. Firebase Analysis  
6. External APIs Analysis  
7. Libraries / Packages Analysis  
8. Security Analysis  
9. Notifications and Event Handling  
10. Background Tasks and Threading  
11. Permissions Analysis  
12. Advertisement / Monetization  
13. Logging and Debugging  
14. Profiling and Performance  
15. Flutter Installation and Environment  
16. Database Schema  
17. Navigation Flow  
18. Services Analysis  
19. Complete Viva Questions and Answers (50+)  
20. Final Cheat Sheet  
21. Architecture Diagrams  

---

# 1. Project Overview

## App ka purpose kya hai

**Campus Cart** ek **Flutter-based campus marketplace app** hai jo **university students** ke liye banayi gayi hai. Is app ka main goal yeh hai ke students apne campus ke andar **buy, sell, rent, aur exchange** kar saken — books, electronics, furniture, clothing waghera.

App specifically **verified university students** ke liye design hui hai. Email domain check hota hai (jaise `@student.uet.edu.pk`) taake sirf campus community access kar sake.

**Main entry file:** `lib/main.dart`  
**App name:** Campus Cart  
**Package ID:** `com.example.campus_cart`  
**Version:** 1.0.0+1 (`pubspec.yaml`)

## Main features kya hain

| Feature | File(s) | Description |
|---------|---------|-------------|
| Authentication | `lib/screens/auth_screen.dart`, `lib/services/auth_service.dart` | Email/password + Google Sign-In |
| Email Verification | `lib/services/auth_service.dart`, `lib/screens/verification_screen.dart` | Firebase email verification link |
| Profile Setup | `lib/screens/profile_setup.dart` | Name, course, year, hostel, WhatsApp |
| Home Dashboard | `lib/screens/home_screen.dart` | Search, voice search, categories, drawer |
| Buy Listings | `lib/screens/buy_screen.dart` | Products browse + search + favorites |
| Sell Listings | `lib/screens/sell_screen.dart`, `lib/screens/seller_information_screen.dart` | Media upload, AI description, post to Firestore |
| Rent | `lib/screens/rent_screen.dart` | Rental listings + rental requests |
| Exchange | `lib/screens/available_for_exchange_screen.dart`, `lib/screens/my_exchange_screen.dart` | Item exchange proposals |
| Product Details | `lib/screens/product_details_screen.dart` | Full product view, chat, buy, share |
| Payment (Simulated) | `lib/screens/payment_screen.dart` | UPI/Card/NetBanking/Cash UI — Firestore record |
| Chat | `lib/screens/chats_screen.dart`, `lib/screens/chat_thread_screen.dart` | Real-time Firestore chat |
| Notifications | `lib/screens/notifications_screen.dart`, `lib/services/notification_service.dart` | FCM + local notifications |
| My Listings / Orders | `lib/screens/my_listings_screen.dart`, `lib/screens/my_orders_screen.dart` | Seller/buyer history |
| Help & Support | `lib/screens/help_support_screen.dart` | Support ticket to Firestore |
| AI Descriptions | `lib/services/ai_description_service.dart` | Google Gemini vision API |
| Media Upload | `lib/services/storage_service.dart` | Cloudinary (NOT Firebase Storage) |
| Ads | `lib/services/admob_interstitial_service.dart`, `lib/widgets/admob_banner_widget.dart` | Google AdMob |
| Encryption | `lib/services/encryption_service.dart` | Product image URL encryption in Firestore |

## User flow kya hai

### New User Flow
```
App Launch (main.dart)
  -> SplashScreen (lib/screens/splash_screen.dart)
  -> AuthScreen (lib/screens/auth_screen.dart)
  -> Sign Up OR Google Sign-In
  -> EmailSentScreen (verification pending)
  -> User verifies email via link
  -> ProfileSetupScreen (lib/screens/profile_setup.dart)
  -> HomeScreen (lib/screens/home_screen.dart)
```

### Returning User Flow
```
SplashScreen
  -> FirebaseAuth.currentUser check
  -> Profile complete? -> HomeScreen
  -> Profile incomplete + verified? -> ProfileSetupScreen
  -> Not verified? -> AuthScreen
```

### Sell Flow
```
HomeScreen -> SellScreen
  -> Pick images/video (PermissionService + ImagePicker)
  -> Optional: AI description (Gemini API)
  -> SellerInformationScreen
  -> Upload media to Cloudinary (StorageService)
  -> Save ProductModel to Firestore (FirestoreService.addProduct)
  -> PostConfirmationScreen
```

### Buy Flow
```
HomeScreen / BuyScreen -> ProductDetailsScreen
  -> PaymentScreen (simulated gateway)
  -> FirestoreService.createPaymentRecord + markPaymentSuccessful
  -> Product marked isAvailable: false
```

## App startup se end tak workflow

**Startup sequence (`lib/main.dart` main function):**

1. `WidgetsFlutterBinding.ensureInitialized()` — Flutter engine ready
2. `dotenv.load('.env')` — secrets load
3. `AppLogger.init()` — error handlers attach
4. `SecureConfigService.bootstrap()` — encryption key secure storage mein cache
5. `Firebase.initializeApp()` — Firebase init with `lib/firebase_options.dart`
6. `FirebaseMessaging.onBackgroundMessage()` — background FCM handler register
7. `BackgroundTaskService.initialize()` — Workmanager periodic task
8. `PerformanceService.attachFrameTimingLogger()` — slow frame detection (debug)
9. `MobileAds.instance.initialize()` — AdMob init
10. `runApp(MyApp())` — UI start

**MyApp initState (post-frame):**
- `NotificationService.initialize()` — FCM + local notifications
- `AdConsentService.ensureConsent()` — ads privacy dialog
- `InterstitialAdService.preload()` — interstitial ad preload

**Initial route:** `SplashScreen` via `MaterialApp(home: SplashScreen())`

---

# 2. Complete Folder Structure Analysis

## Root level important files

| File | Purpose |
|------|---------|
| `pubspec.yaml` | Dependencies, assets, app version |
| `pubspec.lock` | Locked package versions |
| `.env` | API keys (NOT in git) |
| `.env.example` | Template for required env vars |
| `firestore.rules` | Firestore security rules |
| `firebase.json` | Firebase project config |
| `README.md` | Setup instructions |
| `android/app/google-services.json` | Firebase Android config |
| `lib/firebase_options.dart` | FlutterFire generated options |

## lib/ — Main Dart source (67 files)

| Subfolder | Files | Purpose |
|-----------|-------|---------|
| `lib/main.dart` | 1 | App entry, Provider setup, MaterialApp |
| `lib/app/` | `app_navigation.dart` | Global NavigatorKey, notification deep link |
| `lib/state/` | `app_state_controller.dart` | Provider ChangeNotifier for auth state |
| `lib/models/` | 5 models | Data classes with fromJson/toJson |
| `lib/services/` | 16 services | Business logic, API, Firebase operations |
| `lib/screens/` | 22 screens | Full-page UI widgets |
| `lib/widgets/` | 11 widgets | Reusable UI components |
| `lib/utils/` | 8 utils | Theme, constants, helpers |
| `lib/constants/` | `app_strings.dart` | User-facing strings |

**Note:** Is project mein `pages/`, `providers/`, `repositories/`, `helpers/` folders **NAHI** hain. Screens directly services call karti hain.

## lib/services/ (16 files)

Business logic layer — screens in services ko call karti hain.

## lib/screens/ (22 files)

| Screen File | Purpose |
|-------------|---------|
| `splash_screen.dart` | Session check + routing |
| `auth_screen.dart` | Login, signup, Google auth |
| `verification_screen.dart` | Alternate auth/verification UI |
| `profile_setup.dart` | First-time profile |
| `home_screen.dart` | Main dashboard |
| `buy_screen.dart` | Browse/purchase listings |
| `sell_screen.dart` | Create sell listing form |
| `seller_information_screen.dart` | Seller details + upload + post |
| `post_confirmation_screen.dart` | Success after posting |
| `rent_screen.dart` | Rent listings + requests |
| `available_for_exchange_screen.dart` | Exchange marketplace |
| `my_exchange_screen.dart` | User's exchange requests |
| `my_listings_screen.dart` | Seller's own products |
| `my_orders_screen.dart` | Buy/rent order history |
| `product_details_screen.dart` | Single product view |
| `payment_screen.dart` | Checkout UI |
| `chats_screen.dart` | Chat thread list |
| `chat_thread_screen.dart` | Single conversation |
| `notifications_screen.dart` | In-app notifications |
| `edit_profile_screen.dart` | Edit user profile |
| `help_support_screen.dart` | Support form |

## lib/widgets/ (11 files)

Reusable UI: buttons, app bars, bottom nav, media upload, ads banner, etc.

## lib/models/ (5 files)

Data transfer objects — Firestore JSON se Dart objects.

## lib/state/ (NOT providers/)

`AppStateController` — Provider pattern ke liye, lekin abhi screens isko use nahi karti.

## lib/utils/

| File | Purpose |
|------|---------|
| `app_constants.dart` | Env vars, collection names, limits |
| `app_colors.dart` | Color palette |
| `app_theme.dart` | MaterialApp theme |
| `responsive.dart` | Screen size helpers |
| `ui_metrics.dart` | Spacing/sizing constants |
| `bottom_nav_helper.dart` | Bottom nav navigation logic |
| `image_picker_util.dart` | Image picking helper |
| `password_crypto_service.dart` | Legacy password AES encryption |

## firebase/

Firebase config root level par hai: `firebase.json`, `firestore.rules`, `lib/firebase_options.dart`

## assets/

`pubspec.yaml` mein declared: `assets/branding/` (uet_logo.png for splash/icon)

## Platform folders

- `android/` — AndroidManifest, build.gradle.kts, permissions, AdMob app ID
- `ios/` — Info.plist, permissions, AdMob, background modes
- `web/`, `windows/`, `linux/`, `macos/` — Multi-platform Flutter support

---

# 3. Flutter Architecture

## Kaunsi architecture use hui hai

**Primary Pattern: Service-Oriented Layered Architecture**

```
UI Layer (Screens + Widgets)
        |
        v
Service Layer (AuthService, FirestoreService, StorageService, etc.)
        |
        v
External APIs (Firebase, Cloudinary, Gemini, EmailJS, AdMob)
```

**Yeh NAHI hai:**
- Clean Architecture (no domain/data/presentation separation)
- MVVM (no ViewModels)
- BLoC / Riverpod / GetX
- Repository pattern (no repositories folder)

**Partially use hua:**
- **Provider Pattern** — `ChangeNotifierProvider<AppStateController>` in `main.dart`
- **Singleton services** — `ApiClientService.instance`, `NotificationService.instance`

## State management konsa use hua hai

**Provider (^6.1.2)** — `lib/main.dart` line 84-86:
```dart
ChangeNotifierProvider(
  create: (_) => AppStateController()..start(),
  child: MaterialApp(...)
)
```

`AppStateController` (`lib/state/app_state_controller.dart`):
- Listens to `FirebaseAuth.instance.authStateChanges()`
- Exposes `currentUser`, `isAuthenticated`
- Calls `notifyListeners()` on auth change

**Important viva point:** Zyada tar screens **StatefulWidget + setState()** use karti hain aur directly `AuthService()` / `FirestoreService()` instantiate karti hain. Provider abhi fully adopted nahi hua — foundation rakha gaya hai.

## Data flow diagram

```
[User Tap on Screen]
        |
        v
[Screen State / setState]
        |
        v
[Service Method Call]  e.g. FirestoreService.addProduct()
        |
        v
[Model.toJson()]  e.g. ProductModel.toJson()
        |
        v
[Firebase / HTTP API]
        |
        v
[Response / Stream]
        |
        v
[Model.fromJson()]  e.g. ProductModel.fromJson()
        |
        v
[setState / StreamBuilder rebuild]
        |
        v
[UI Update]
```

## UI -> Service -> API -> Database flow (Sell example)

1. **UI:** `SellScreen` — user form fill karta hai
2. **UI:** `SellerInformationScreen._postItem()` call hota hai
3. **Service:** `StorageService.uploadMediaFiles()` — Cloudinary POST
4. **Service:** `FirestoreService.addProduct()` — Firestore `products` collection
5. **Model:** `ProductModel.toJson()` — image URLs encrypt hote hain
6. **Database:** Firestore document create + `id` field update
7. **UI:** `PostConfirmationScreen` navigate

---

# 4. Models Analysis

**Total Models: 5** (+ 2 enums inside models)

---

## Model 1: UserModel

**File:** `lib/models/user_model.dart`  
**Purpose:** Firestore `users/{uid}` document represent karta hai — student profile data.

**Fields:**
| Field | Type | Meaning |
|-------|------|---------|
| uid | String | Firebase Auth user ID |
| email | String | University email |
| fullName | String | Student ka naam |
| course | String | Degree/program |
| academicYear | String | 1st/2nd/3rd/4th year |
| accommodation | String | hostel/pgApartment/dayScholar |
| hostelName | String? | Hostel name (optional) |
| whatsappNumber | String? | Contact number |
| profileImageUrl | String? | Cloudinary profile photo URL |
| createdAt | DateTime | Account creation time |
| isVerified | bool | Verification flag |

**fromJson/toJson:** Firestore document Map se Dart object aur wapas Map banane ke liye. `Timestamp` aur `String` dono handle karta hai.

**Used In:** `profile_setup.dart`, `edit_profile_screen.dart`, `auth_service.dart`, `home_screen.dart`, `payment_screen.dart`, `seller_information_screen.dart`

---

## Model 2: ProductModel

**File:** `lib/models/product_model.dart`  
**Purpose:** Marketplace listing — buy/sell/rent/exchange sab ke liye ek model.

**Enum:** `ListingType { buy, sell, rent, exchange }`

**Fields:**
| Field | Type | Meaning |
|-------|------|---------|
| id | String | Firestore document ID |
| sellerId | String | Owner ka Firebase UID |
| title | String | Item name |
| description | String | Item description |
| category | String | Books, Electronics, etc. |
| listingType | ListingType | sell/rent/exchange/buy |
| price | double? | Selling price |
| rentalPrice | String? | Rent price text |
| rentalDuration | String? | per day/week |
| condition | String | New/Like New/Good/Fair |
| imageUrls | List<String> | Cloudinary URLs (encrypted in Firestore) |
| createdAt | DateTime | Listing date |
| updatedAt | DateTime? | Last update |
| isAvailable | bool | Still available? |
| sellerInfo | Map? | Embedded seller details |
| exchangeWantedItem | String? | Exchange mein kya chahiye |
| viewCount | int | Views counter |

**Special:** `toJson()` mein `EncryptionService.encryptString()` image URLs par lagta hai. `fromJson()` mein decrypt.

**Used In:** Almost all marketplace screens + `firestore_service.dart`

---

## Model 3: ExchangeRequestModel

**File:** `lib/models/exchange_request_model.dart`  
**Purpose:** Jab user kisi item ke against exchange propose karta hai.

**Enum:** `ExchangeRequestStatus { pending, accepted, rejected, completed }`

**Fields:** id, initiatorId, initiatorName, itemOfferedId/Title, itemWantedId/Title, itemWantedOwnerId/Name, message, status, createdAt, updatedAt

**Used In:** `available_for_exchange_screen.dart`, `my_exchange_screen.dart`, `firestore_service.dart`

---

## Model 4: RentalRequestModel

**File:** `lib/models/rental_request_model.dart`  
**Purpose:** Rent request jab renter owner se item rent karna chahta hai.

**Enum:** `RentalRequestStatus { pending, accepted, declined, cancelled, active, returned }`

**Fields:** id, productId, productTitle, productImageUrl, category, ownerId/Name/Phone, renterId/Name/Phone, rentalPrice, rentalDuration, status, message, createdAt, updatedAt

**Used In:** `rent_screen.dart`, `my_orders_screen.dart`, `firestore_service.dart`

---

## Model 5: AppNotificationModel

**File:** `lib/models/app_notification_model.dart`  
**Purpose:** In-app notification inbox items.

**Fields:** id, userId, title, body, type, isRead, referenceId, createdAt

**Used In:** `notifications_screen.dart`, `firestore_service.dart`

---

## fromJson() aur toJson() ka role (Viva Answer)

- **toJson():** Dart object ko Firestore/API ke liye `Map<String, dynamic>` mein convert karta hai
- **fromJson():** Firestore/API response se Dart typed object banata hai
- **Benefit:** Type safety, reusable parsing, clean separation between UI and raw data
- **Factory constructor:** `factory UserModel.fromJson(...)` — named constructor pattern

---

# 5. Firebase Analysis

## Authentication

### Email/Password — YES
**File:** `lib/services/auth_service.dart`

**Sign Up Flow:**
1. `AuthScreen._signUp()` validate form
2. `AuthService.signUp()` -> `createUserWithEmailAndPassword()`
3. `AuthService.sendEmailVerification()` — verification link
4. Navigate to `EmailSentScreen`

**Sign In Flow:**
1. `AuthScreen._signIn()` -> `AuthService.signIn()`
2. `signInWithEmailAndPassword()` with raw password
3. Legacy fallback: encrypted password try (`PasswordCryptoService`)
4. If email verified -> profile check -> Home or ProfileSetup
5. If not verified -> EmailSentScreen

**Logout Flow:**
1. `HomeScreen._logout()` — confirmation dialog
2. `AuthService.signOut()` — Firebase sign out + Google session clear
3. Navigate to `SplashScreen`

### Google Sign In — YES
**File:** `lib/services/auth_service.dart` — `signInWithGoogle()`

Flow:
1. `GoogleSignIn.initialize(serverClientId from .env)`
2. `GoogleSignIn.authenticate()` — user account select
3. `GoogleAuthProvider.credential(idToken)`
4. `signInWithCredential()`
5. **Domain check:** email must end with `@student.uet.edu.pk` AND `emailVerified`
6. Fail -> account delete + sign out + error message
7. Success -> welcome email + return credential

### Phone Auth — NO (implemented nahi)
### Anonymous Auth — NO (implemented nahi)

## Database: Firestore (NOT Realtime Database)

**Package:** `cloud_firestore: ^5.4.0` (locked: 5.6.12)  
**Service:** `lib/services/firestore_service.dart`  
**Rules:** `firestore.rules`

### Collections

| Collection | CRUD Location |
|------------|---------------|
| users | AuthService.saveUserProfile, updateUserProfile |
| users/{uid}/favorites | FirestoreService add/remove/get favorites |
| products | FirestoreService add/update/delete/get/search |
| rental_requests | FirestoreService create/update rental |
| exchange_requests | FirestoreService create/update/stream |
| notifications | FirestoreService create/mark read |
| chat_threads | FirestoreService ensureChatThread, streams |
| chat_threads/{id}/messages | FirestoreService sendChatMessage |
| payments | FirestoreService createPaymentRecord, markPayment* |
| support_requests | FirestoreService submitSupportRequest |
| reviews | Rules exist, limited app usage |

### CRUD Examples

- **Create Product:** `FirestoreService.addProduct()` — line 19-28
- **Read Products:** `getAllProducts()`, `getProductsStream()`
- **Update Product:** `updateProduct()`, `incrementViewCount()`
- **Delete Product:** `deleteProduct()`

## Storage: Firebase Storage — NO

**Images Cloudinary par upload hoti hain**, Firebase Storage use NAHI hota.

**File:** `lib/services/storage_service.dart`  
**Endpoint:** `https://api.cloudinary.com/v1_1/{cloudName}/{resourceType}/upload`  
**Method:** POST multipart  
**Auth:** Unsigned upload preset (`CLOUDINARY_UPLOAD_PRESET` from `.env`)

**Upload flow:**
1. User picks image via `image_picker`
2. `StorageService.uploadMediaFiles()` loops files
3. Each file `_uploadToCloudinary()` — returns `secure_url`
4. URLs `ProductModel.imageUrls` mein store
5. Firestore mein save — URLs encrypted via `EncryptionService`

**Folders used:** `campuscart/products`, profile images bhi Cloudinary par

---

# 6. External APIs Analysis

## API 1: Firebase Auth + Firestore + FCM

| Property | Value |
|----------|-------|
| Base URL | Firebase SDK (no manual base URL) |
| Auth Method | Firebase SDK + google-services.json |
| Implementation | `auth_service.dart`, `firestore_service.dart`, `notification_service.dart` |
| Screens | All authenticated screens |

## API 2: Cloudinary Media Upload

| Property | Value |
|----------|-------|
| API Name | Cloudinary Upload API |
| Base URL | `https://api.cloudinary.com/v1_1/{CLOUDINARY_CLOUD_NAME}/` |
| Endpoint | `{resourceType}/upload` (image or video) |
| Method | POST (multipart/form-data) |
| Headers | Content-Type: multipart (auto) |
| Auth | Unsigned upload preset in form field `upload_preset` |
| Response | JSON with `secure_url` |
| Service | `lib/services/storage_service.dart` |
| Screens | `seller_information_screen.dart`, `edit_profile_screen.dart`, rent/exchange forms |

**Flow:** File pick -> StorageService -> Cloudinary -> secure_url -> ProductModel -> Firestore

## API 3: Google Gemini (AI Descriptions)

| Property | Value |
|----------|-------|
| API Name | Google Generative Language API |
| Base URL | `https://generativelanguage.googleapis.com/v1beta/` |
| Endpoint | `models/gemini-2.5-flash:generateContent?key={API_KEY}` |
| Method | POST |
| Headers | Content-Type: application/json |
| Auth | API key in query string (from `.env` GEMINI_API_KEY) |
| Request Body | `{ contents: [{ parts: [text prompt, inline_data image] }] }` |
| Response | `{ candidates[0].content.parts[0].text }` |
| Service | `lib/services/ai_description_service.dart` |
| Client | `lib/services/api_client_service.dart` (Dio) |
| Screens | `sell_screen.dart`, rent/exchange forms via `WriteThroughAiButton` |

## API 4: EmailJS (Welcome Email)

| Property | Value |
|----------|-------|
| API Name | EmailJS Send API |
| Base URL | `https://api.emailjs.com` |
| Endpoint | `/api/v1.0/email/send` |
| Method | POST |
| Headers | Content-Type: application/json |
| Auth | user_id (public key) + optional accessToken (private key) |
| Body | service_id, template_id, template_params |
| Service | `lib/services/auth_service.dart` — `sendWelcomeEmail()` |
| Trigger | After verified sign-in (email or Google) |

## API 5: Google AdMob

| Property | Value |
|----------|-------|
| SDK | google_mobile_ads |
| App ID | `ca-app-pub-9446602979817306~4730229871` (AndroidManifest + Info.plist) |
| Interstitial | From `.env` ADMOB_INTERSTITIAL_AD_UNIT_ID or test IDs |
| Banner | Test ID hardcoded in product_details_screen.dart |
| Service | `admob_interstitial_service.dart`, `admob_banner_widget.dart` |

## API 6: Google Sign-In

| Property | Value |
|----------|-------|
| Package | google_sign_in ^7.2.0 |
| Config | GOOGLE_SERVER_CLIENT_ID in `.env` |
| Service | `auth_service.dart` — `_ensureGoogleInitialized()` |

---

# 7. Libraries / Packages Analysis

| Package | Version (lock) | Purpose | Implementation Files |
|---------|----------------|---------|---------------------|
| firebase_core | 3.15.2 | Firebase init | main.dart, firebase_options.dart |
| firebase_auth | 5.7.0 | Authentication | auth_service.dart, app_state_controller.dart |
| cloud_firestore | 5.6.12 | NoSQL database | firestore_service.dart, auth_service.dart |
| firebase_messaging | 15.2.10 | Push notifications | notification_service.dart, main.dart |
| google_sign_in | 7.x | Google OAuth | auth_service.dart |
| provider | 6.x | State management | main.dart, app_state_controller.dart |
| dio | 5.9.2 | HTTP client with retry | api_client_service.dart |
| http | 1.x | Multipart upload | storage_service.dart |
| logger | 2.x | Structured logging | app_logger.dart |
| flutter_dotenv | 6.0.1 | .env file loading | main.dart, app_constants.dart |
| encrypt | 5.0.3 | AES encryption | encryption_service.dart, password_crypto_service.dart |
| flutter_secure_storage | 9.x | Secure key storage | secure_config_service.dart, ad_consent_service.dart |
| google_mobile_ads | 5.x | AdMob ads | admob_interstitial_service.dart, admob_banner_widget.dart |
| image_picker | 1.x | Camera/gallery pick | sell_screen.dart, media_upload_panel.dart |
| permission_handler | 11.x | Runtime permissions | permission_service.dart |
| flutter_local_notifications | 18.0.1 | Local notification display | notification_service.dart |
| workmanager | 0.7.0 | Background periodic tasks | background_task_service.dart |
| speech_to_text | 7.x | Voice search | home_screen.dart |
| url_launcher | 6.x | Open URLs/WhatsApp | product_details_screen.dart |
| share_plus | 10.x | Share product link | product_details_screen.dart |
| font_awesome_flutter | 10.x | Social icons | auth_screen.dart |
| cupertino_icons | 1.0.8 | iOS style icons | Various |

**NOT used:** getx, bloc, riverpod, hive, sqflite, shared_preferences, firebase_storage

---

# 8. Security Analysis

## Encryption — YES

**File:** `lib/services/encryption_service.dart`  
- Algorithm: **AES-GCM**  
- Key source: `PASSWORD_ENCRYPTION_KEY` from `.env` via `SecureConfigService`  
- Use case: Product **image URLs** encrypt before Firestore save  
- Format: `base64(iv):base64(ciphertext)`

## Decryption — YES

**File:** `lib/services/encryption_service.dart` — `decryptString()`  
**Called from:** `ProductModel.fromJson()` when reading products

## Secure Storage — YES

**File:** `lib/services/secure_config_service.dart`  
- Stores encryption key in `FlutterSecureStorage`  
- Key: `campus_cart_password_key`

**File:** `lib/services/ad_consent_service.dart`  
- Stores ad consent preference

## API Keys Storage

**File:** `.env` (project root) — loaded by `flutter_dotenv`  
**Accessed via:** `lib/utils/app_constants.dart` getters  
**Keys:** GEMINI_API_KEY, CLOUDINARY_*, EMAILJS_*, GOOGLE_SERVER_CLIENT_ID, ADMOB_*, PASSWORD_ENCRYPTION_KEY

**Viva tip:** `.env` git mein commit NAHI hona chahiye. `pubspec.yaml` assets mein `.env` listed hai — production mein obfuscation consider karein.

## Password Handling

- **Current (correct):** Plain password Firebase ko bheja jata hai — Firebase apna hashing karta hai (`auth_service.dart` line 91-94)
- **Legacy fallback:** `PasswordCryptoService.encryptForAuth()` purane accounts ke liye
- **Firebase tokens:** Firebase SDK internally manage karta hai — manually store nahi hota

## Firestore Security Rules

**File:** `firestore.rules`
- users: owner-only read/write
- products: public read, seller-only write
- notifications: owner read/update
- chat_threads: participants only
- payments: **deny all client access** (allow read, write: if false)

## Security Weaknesses (Honest viva points)

1. **Gemini API key client-side** — reverse engineering se expose ho sakti hai
2. **Cloudinary unsigned preset** — client se direct upload — abuse possible
3. **Payment screen simulated** — real PCI-compliant gateway nahi
4. **Firestore rules incomplete** — `rental_requests`, `exchange_requests`, `support_requests` par rules nahi hain
5. **Provider auth state unused** — screens directly FirebaseAuth call karti hain
6. **Encryption key in .env** — first install par secure storage mein copy hoti hai
7. **Release signing** — debug keys se sign ho raha hai (`build.gradle.kts`)

---

# 9. Notifications and Event Handling

## Firebase Cloud Messaging (FCM)

**Package:** firebase_messaging  
**Setup:** `main.dart` line 39 — background handler register  
**Handler:** `notification_service.dart` — `firebaseMessagingBackgroundHandler`

## Local Notifications

**Package:** flutter_local_notifications  
**Channel:** `campus_cart_notifications` (Android)  
**File:** `notification_service.dart`

## Configuration Files

- Android: `POST_NOTIFICATIONS` permission in AndroidManifest.xml
- iOS: `UIBackgroundModes`: fetch, remote-notification in Info.plist

## Notification Receive Flow

**Foreground:**
1. FCM message aata hai
2. `FirebaseMessaging.onMessage.listen` trigger
3. `NotificationService.showRemoteMessage()` — local notification show

**Background:**
1. `firebaseMessagingBackgroundHandler` (top-level function)
2. Firebase re-init
3. Local notification show

**Tap flow:**
1. `onMessageOpenedApp` OR `getInitialMessage`
2. Callback -> `openNotificationsScreen()` in `app_navigation.dart`
3. Push `NotificationsScreen`

**In-app notifications:** Firestore `notifications` collection + `notifications_screen.dart` StreamBuilder

---

# 10. Background Tasks and Threading

## WorkManager

**File:** `lib/services/background_task_service.dart`  
**Task name:** `campus_cart_periodic_sync`  
**Frequency:** Every 6 hours  
**Constraint:** Network connected  
**Current work:** Logs sync for logged-in user (placeholder logic)

## Isolates

**File:** `lib/services/product_processing_service.dart`  
**Use:** `compute()` for product search filtering — UI thread block nahi hota

## Streams

- `FirestoreService.getProductsStream()`
- `getNotificationsStream()`, `getChatMessagesStream()`
- `FirebaseAuth.authStateChanges()` in AppStateController

## Async/Await

Poori app async operations par based hai — Firebase calls, uploads, API calls sab `async/await` + `Future`

## Timers

Direct Timer use nahi — Workmanager periodic tasks use hoti hain. Ad interstitial 3-minute cooldown `DateTime` se check hota hai.

---

# 11. Permissions Analysis

## Android (`android/app/src/main/AndroidManifest.xml`)

| Permission | Feature | File Using |
|------------|---------|------------|
| CAMERA | Product photos capture | sell_screen, permission_service |
| RECORD_AUDIO | Voice search | home_screen (speech_to_text) |
| POST_NOTIFICATIONS | Push alerts | notification_service |
| READ_MEDIA_IMAGES | Gallery pick | sell_screen, image_picker |
| READ_MEDIA_VIDEO | Video pick | sell_screen |
| READ_EXTERNAL_STORAGE (SDK<=32) | Legacy storage | image_picker |
| RECEIVE_BOOT_COMPLETED | Workmanager | background_task_service |
| WAKE_LOCK | Background work | workmanager |

## iOS (`ios/Runner/Info.plist`)

| Key | Feature |
|-----|---------|
| NSCameraUsageDescription | Camera for product photos |
| NSPhotoLibraryUsageDescription | Gallery access |
| NSPhotoLibraryAddUsageDescription | Save captured media |
| UIBackgroundModes | fetch, remote-notification |

## NOT used

- Location — NO
- Contacts — NO
- Microphone declared on Android for speech_to_text (RECORD_AUDIO)

**Runtime request:** `lib/services/permission_service.dart` — camera aur gallery ke liye dialog + system prompt

---

# 12. Advertisement / Monetization

## Google AdMob — YES

### App ID
- Android: `AndroidManifest.xml` meta-data `APPLICATION_ID`
- iOS: `Info.plist` `GADApplicationIdentifier`
- Value: `ca-app-pub-9446602979817306~4730229871`

### Interstitial Ads — YES

**File:** `lib/services/admob_interstitial_service.dart`  
**Ad Unit ID:** `.env` ADMOB_INTERSTITIAL_AD_UNIT_ID OR Google test IDs (`app_constants.dart`)  
**Preload:** `main.dart` after consent  
**Show:** home_screen, buy_screen, rent_screen, product_details_screen  
**Cooldown:** 3 minutes between shows  
**Flow:** preload -> showIfAvailable -> on dismiss -> preload again

### Banner Ads — YES

**File:** `lib/widgets/admob_banner_widget.dart`  
**Used in:** `product_details_screen.dart`  
**Ad Unit:** `ca-app-pub-3940256099942544/6300978111` (Google TEST banner)  
**Type:** Adaptive anchored banner

### Ad Consent

**File:** `lib/services/ad_consent_service.dart`  
First launch par dialog — accept/decline stored in secure storage

## NOT implemented

- Facebook Ads — NO
- App Open Ads — NO
- Rewarded Ads — NO

---

# 13. Logging and Debugging

## Logger Package

**File:** `lib/services/app_logger.dart`  
**Package:** logger ^2.5.0  
**Levels:** debug, info, warn, error  
**Init:** Global error handlers — `FlutterError.onError`, `PlatformDispatcher.onError`  
**Debug only:** debug() and info() mostly debug/release gated

## debugPrint

**Used in:** auth_service.dart (welcome email errors), secure_config_service.dart

## print()

Direct print() minimal use — prefer AppLogger

## Debugging Strategy

1. `flutter run` with debug mode
2. `AppLogger.debug/warn/error` for tracing
3. `PerformanceService` slow frame warnings (>16ms)
4. `flutter analyze` + `flutter test`
5. Firebase Console for Auth/Firestore debugging

## Crash Reporting

Firebase Crashlytics **NOT integrated** in current codebase.

---

# 14. Profiling and Performance

## Existing Optimizations

1. **compute() isolate** — product search filtering off main thread (`product_processing_service.dart`)
2. **AI response cache** — `_cache` map in `AiDescriptionService`
3. **API retry with backoff** — `ApiClientService.postJson()` 3 attempts
4. **Firestore index fallback** — client-side sort if composite index missing
5. **Ad preload** — interstitial preloaded before show
6. **Frame timing logger** — debug mode slow frame detection
7. **Stream-based UI** — chat/notifications real-time without polling

## Widget Rebuilds

- StatefulWidget + setState — localized rebuilds
- StreamBuilder for Firestore streams
- Provider registered but underutilized

## Improvements (Viva mein suggest kar sakte ho)

1. Provider/ Riverpod se global state — duplicate service instances kam
2. `ListView.builder` everywhere for long lists (verify each screen)
3. Image caching — `cached_network_image` package add
4. Pagination for products — ab full collection fetch hoti hai
5. Firestore composite indexes properly deploy
6. Release signing + ProGuard/R8
7. Firebase Crashlytics add

---

# 15. Flutter Installation and Environment

## Project Requirements

| Item | Value |
|------|-------|
| Flutter SDK | 3.41.4 (stable) — installed on dev machine |
| Dart SDK | >=3.5.0 <4.0.0 (pubspec) — running 3.11.1 |
| Android compileSdk | 36 |
| Android targetSdk | 36 |
| Android minSdk | 21 (flutter_launcher_icons config) |
| Java | VERSION_17 |
| Kotlin JVM | 17 |

## Viva Answer: Flutter install kaise karte hain?

1. **flutter.dev** se SDK download karein (Windows zip)
2. Extract karein — jaise `C:\src\flutter`
3. **PATH** mein `flutter\bin` add karein
4. Terminal mein `flutter doctor` run karein
5. Missing dependencies fix karein (Android Studio, Android SDK, VS Code)
6. `flutter doctor --android-licenses` accept karein
7. New project: `flutter create project_name`
8. Run: `flutter pub get` then `flutter run`

---

# 16. Database Schema

## Collection: users

**Fields:** uid, email, fullName, course, academicYear, accommodation, hostelName, whatsappNumber, profileImageUrl, createdAt, isVerified, welcomeEmailSent, welcomeEmailSentAt  
**Subcollection:** favorites/{productId} — productId, addedAt  
**Relations:** uid = Firebase Auth UID  
**Used In:** profile_setup, edit_profile, auth_service

## Collection: products

**Fields:** id, sellerId, title, description, category, listingType, price, rentalPrice, rentalDuration, condition, imageUrls[], createdAt, updatedAt, isAvailable, sellerInfo{}, exchangeWantedItem, viewCount  
**Relations:** sellerId -> users.uid  
**Used In:** buy, sell, rent, exchange, product_details screens

## Collection: rental_requests

**Fields:** RentalRequestModel fields  
**Relations:** productId -> products, ownerId/renterId -> users  
**Used In:** rent_screen, my_orders_screen

## Collection: exchange_requests

**Fields:** ExchangeRequestModel fields  
**Relations:** item IDs -> products, users via owner/initiator IDs  
**Used In:** available_for_exchange_screen, my_exchange_screen

## Collection: notifications

**Fields:** AppNotificationModel fields  
**Relations:** userId -> users.uid  
**Used In:** notifications_screen

## Collection: chat_threads

**Fields:** id, participants[], participantNames{}, productId, productTitle, lastMessage, lastMessageAt, lastSenderId, unreadCountBy{}, createdAt, updatedAt  
**Subcollection:** messages/{messageId} — senderId, receiverId, text, imageUrls[], createdAt  
**Used In:** chats_screen, chat_thread_screen

## Collection: payments

**Fields:** id, productId, sellerId, buyerId, buyerName, paymentMethod, status, amounts, paymentDetails, timestamps  
**Rules:** Client read/write DENIED — but app uses transactions (rules may block in production!)  
**Used In:** payment_screen, my_orders_screen

## Collection: support_requests

**Fields:** userId, userEmail, subject, message, status, createdAt  
**Used In:** help_support_screen

## Collection: reviews

**Fields:** (rules: authorId) — limited implementation

---

# 17. Navigation Flow

## Route Management

**Pattern:** Imperative navigation — `Navigator.push`, `pushReplacement`, `pushAndRemoveUntil`  
**NO named routes** — `routes:` map use nahi hua  
**Global key:** `appNavigatorKey` in `app_navigation.dart`

## Initial Route

`MaterialApp(home: SplashScreen())` — `lib/main.dart`

## Bottom Navigation (4 tabs)

**Helper:** `lib/utils/bottom_nav_helper.dart`

| Index | Screen |
|-------|--------|
| 0 | HomeScreen |
| 1 | SellScreen |
| 2 | ChatsScreen |
| 3 | EditProfileScreen |

## Flowchart

```
[SplashScreen]
    |-- no user --> [AuthScreen]
    |-- user + incomplete profile --> [ProfileSetupScreen]
    |-- user + complete --> [HomeScreen]

[HomeScreen]
    |-- Buy --> [BuyScreen] --> [ProductDetailsScreen] --> [PaymentScreen]
    |-- Sell --> [SellScreen] --> [SellerInformationScreen] --> [PostConfirmationScreen]
    |-- Rent --> [RentScreen]
    |-- Exchange --> [AvailableForExchangeScreen]
    |-- Drawer --> MyListings / MyExchange / MyOrders / HelpSupport
    |-- Logout --> [SplashScreen]

[HomeScreen] --> [NotificationsScreen] (via FCM tap or bell icon)
[ProductDetailsScreen] --> [ChatThreadScreen]
[ChatsScreen] --> [ChatThreadScreen]
```

## Keyboard Shortcuts (Desktop)

`main.dart` builder: Ctrl+1/2/3/4 — Home/Sell/Chats/Profile, Escape — pop route

---

# 18. Services Analysis

**Total Services: 16 files in lib/services/**

| # | File | Purpose | Key Methods | Used By |
|---|------|---------|-------------|---------|
| 1 | auth_service.dart | Firebase Auth + profile + welcome email | signUp, signIn, signOut, signInWithGoogle, saveUserProfile | auth, splash, profile, home screens |
| 2 | firestore_service.dart | All Firestore CRUD | addProduct, getAllProducts, createRentalRequest, sendChatMessage, createPaymentRecord | Most screens |
| 3 | storage_service.dart | Cloudinary upload | uploadImage, uploadMediaFiles | seller_information, edit_profile |
| 4 | api_client_service.dart | Dio HTTP with retry | postJson | ai_description, auth (EmailJS) |
| 5 | ai_description_service.dart | Gemini AI listings | generateDescription | sell, rent, exchange screens |
| 6 | notification_service.dart | FCM + local notifications | initialize, showRemoteMessage | main.dart |
| 7 | background_task_service.dart | Workmanager tasks | initialize, registerTasks | main.dart |
| 8 | encryption_service.dart | AES encrypt/decrypt strings | encryptString, decryptString | product_model.dart |
| 9 | secure_config_service.dart | Secure key bootstrap | bootstrap, passwordEncryptionKey | main.dart, encryption |
| 10 | admob_interstitial_service.dart | Interstitial ads | preload, showIfAvailable | main, home, buy, rent, product_details |
| 11 | ad_consent_service.dart | Ads privacy consent | ensureConsent, getConsent | main.dart |
| 12 | permission_service.dart | Camera/gallery permissions | requestCameraAccess, requestGalleryAccess | sell_screen, media flows |
| 13 | app_logger.dart | Centralized logging | debug, info, warn, error, guard | All services |
| 14 | performance_service.dart | Frame timing | attachFrameTimingLogger | main.dart |
| 15 | product_processing_service.dart | Search filter isolate | filterByQuery | firestore_service search |
| 16 | verification_service.dart | Email domain verify wrapper | submitIdentity, isEmailVerified | verification_screen |

**Plus utility:** `password_crypto_service.dart` in utils — legacy auth password encryption

---

# 19. Complete Viva Questions and Answers (50+)

Q1: Aap ka project kis problem ko solve karta hai?  
A: Campus Cart university students ke liye ek marketplace hai jahan wo campus ke andar items buy, sell, rent aur exchange kar sakte hain bina external platforms par jaye.

Q2: App ka tech stack kya hai?  
A: Frontend Flutter/Dart hai. Backend Firebase Auth, Cloud Firestore, aur FCM use hota hai. Media Cloudinary par store hoti hai. AI ke liye Google Gemini API hai.

Q3: Aap ne Provider kyun use kiya?  
A: Provider se global auth state manage karne ke liye AppStateController banaya gaya jo Firebase authStateChanges listen karta hai. Yeh lightweight hai aur Flutter team recommend karti hai. Abhi screens mostly direct services use karti hain lekin Provider foundation ready hai.

Q4: BLoC ya Riverpod kyun nahi?  
A: Project scope ke liye Provider + Service layer kaafi tha. BLoC zyada boilerplate deta hai aur Riverpod learning curve barha deta. Team ne simple layered architecture choose ki.

Q5: Clean Architecture follow ki hai?  
A: Nahi fully. Presentation (screens) aur data (services) alag hain lekin domain layer aur repository pattern implement nahi hua. Yeh service-oriented layered architecture hai.

Q6: Model kya hota hai?  
A: Model ek Dart class hai jo real-world data represent karti hai — jaise UserModel student profile, ProductModel listing. Is mein fields, constructor, fromJson, toJson hota hai.

Q7: fromJson aur toJson ka purpose kya hai?  
A: fromJson Firestore/API se aane wale Map ko typed Dart object banata hai. toJson Dart object ko wapas Map mein convert karke database mein save karne ke liye use hota hai.

Q8: Firebase Authentication ka flow kya hai?  
A: User email/password ya Google se sign in karta hai. Firebase credentials verify karta hai aur session token internally manage karta hai. App AuthService ke through signUp, signIn, signOut call karti hai.

Q9: Google Sign-In ka flow explain karo.  
A: GoogleSignIn account select karta hai, idToken milta hai, Firebase credential ban kar signInWithCredential hota hai. Phir email domain @student.uet.edu.pk check hota hai warna account reject/delete.

Q10: Email verification kyun zaroori hai?  
A: Taake sirf valid university email wale students access kar saken. Firebase sendEmailVerification link bhejta hai. Bina verify kiye profile complete nahi hoti properly.

Q11: Firestore kya hai?  
A: Firestore Google ka NoSQL cloud document database hai. Collections aur documents mein data store hota hai. Real-time sync aur offline support deta hai.

Q12: Realtime Database kyun nahi use ki?  
A: Firestore zyada structured queries, better scaling, aur security rules flexibility deta hai jo marketplace app ke liye suitable hai.

Q13: Firebase Storage kyun nahi use ki?  
A: Cloudinary unsigned upload preset se direct client-side media upload easy hai aur CDN URLs milti hain. Trade-off: client-side preset security concern hai.

Q14: Cloudinary upload kaise hoti hai?  
A: StorageService multipart POST request bhejta hai Cloudinary API par with upload_preset, folder, aur file. Response mein secure_url milti hai jo Firestore mein save hoti hai.

Q15: Image URLs encrypt kyun ki hain?  
A: EncryptionService AES-GCM se URLs encrypt karta hai taake Firestore mein plain URLs na dikhein. ProductModel.toJson encrypt karta hai, fromJson decrypt.

Q16: PASSWORD_ENCRYPTION_KEY ka role kya hai?  
A: Yeh AES encryption key hai jo image URLs encrypt/decrypt ke liye use hoti hai. SecureConfigService ise .env se read karke FlutterSecureStorage mein cache karta hai.

Q17: Password Firebase ko kaise bheja jata hai?  
A: Ab plain text password Firebase Auth ko diya jata hai taake Firebase apna secure hashing kare. Purane bug ke liye encrypted fallback hai PasswordCryptoService se.

Q18: API call ka flow kya hai?  
A: Screen service call karti hai, service ApiClientService (Dio) ya http use karti hai, request bhejti hai, response parse karke model return ya UI update.

Q19: Dio aur http dono kyun?  
A: Dio JSON APIs ke liye retry/timeout support deta hai (Gemini, EmailJS). http package Cloudinary multipart upload ke liye simple hai.

Q20: Gemini AI description kaise generate hoti hai?  
A: Sell screen image bytes + prompt AiDescriptionService ko deti hai. Service Gemini API ko image + text bhejti hai. Response description field mein aata hai ya fallback template use hota hai.

Q21: AdMob integration kaise ki?  
A: google_mobile_ads package, main.dart mein MobileAds.initialize(), AndroidManifest/Info.plist mein App ID, InterstitialAdService preload/show, banner widget product details par.

Q22: Interstitial ad kab show hoti hai?  
A: Home, Buy, Rent, Product Details screens open hone par — lekin 3 minute cooldown ke sath taake user experience kharab na ho.

Q23: StatefulWidget kya hai?  
A: Widget jiska state change ho sakta hai. setState() call se UI rebuild hoti hai. Poori app screens StatefulWidget based hai.

Q24: Stream aur Future mein farq?  
A: Future ek baar value deta hai (async complete hone par). Stream multiple values over time deta hai — jaise Firestore snapshots, chat messages real-time.

Q25: StreamBuilder kahan use hua?  
A: Chat messages, notifications, payment history — jahan Firestore real-time updates chahiye.

Q26: Splash screen ka kaam kya hai?  
A: App start par cached Firebase user check, profile completeness verify, aur sahi screen par route karna — Auth, ProfileSetup, ya Home.

Q27: Bottom navigation kaise kaam karti hai?  
A: CampusBottomNavBar 4 tabs dikhati hai. BottomNavHelper.handleTap index ke hisaab se Navigator se screen push karta hai.

Q28: Payment gateway real hai?  
A: Nahi — UI simulated hai (UPI, Card, Net Banking). Firestore mein payment record create hota hai lekin actual bank API integrate nahi.

Q29: createPaymentRecord kya karta hai?  
A: Firestore transaction mein payment document create karta hai aur optionally product isAvailable false mark karta hai taake double sale na ho.

Q30: Chat system kaise kaam karta hai?  
A: Firestore chat_threads collection mein thread document, messages subcollection mein messages. sendChatMessage transaction se message + thread update + notification create karta hai.

Q31: Exchange feature explain karo.  
A: User exchange listing dekhta hai, apna item offer karta hai, ExchangeRequestModel Firestore exchange_requests mein save hota hai. Owner accept/reject kar sakta hai.

Q32: Rent feature explain karo.  
A: Rent listings browse, rental request create, owner accept kare to product unavailable mark, return par available wapas.

Q33: Favorites kaise save hote hain?  
A: users/{uid}/favorites/{productId} subcollection mein FirestoreService addToFavorites/removeFromFavorites se.

Q34: Firestore security rules ka role?  
A: Server-side access control — kaun read/write kar sakta hai. Jaise products sab read, sirf seller update. Payments client se blocked.

Q35: Workmanager kya karta hai?  
A: Android/iOS par periodic background task — har 6 ghante network connected par sync task register. Abhi placeholder logging hai.

Q36: Background FCM handler kyun alag function hai?  
A: Background isolate mein run hota hai — top-level function hona zaroori hai with @pragma('vm:entry-point'). Firebase dubara initialize karna padta hai.

Q37: Permission handler kyun use kiya?  
A: Runtime permissions Android 6+ aur iOS par — camera, photos — user se explicitly maangne ke liye before image picker open.

Q38: speech_to_text kahan use hua?  
A: HomeScreen voice search — mic button dabao, bol kar search query BuyScreen par bhejo.

Q39: .env file kya hai?  
A: Environment variables file jisme API keys store hain. flutter_dotenv se load hoti hai. Git mein commit nahi karni chahiye.

Q40: firebase_options.dart kya hai?  
A: FlutterFire CLI generate karta hai — har platform ke Firebase project IDs, API keys. Firebase.initializeApp() isko use karta hai.

Q41: Widget tree kya hai?  
A: Flutter UI ka hierarchical structure — parent widgets child widgets contain karte hain. MaterialApp -> Scaffold -> Column etc.

Q42: MaterialApp kya configure karta hai?  
A: Theme, home route, navigator key, debug banner, builder shortcuts — main.dart mein defined.

Q43: Hot reload vs hot restart?  
A: Hot reload state preserve karke UI update. Hot restart poori app dubara run — main() se start.

Q44: pubspec.yaml ka role?  
A: Dependencies, assets, app name, version declare karta hai. flutter pub get se packages download hote hain.

Q45: compileSdk aur minSdk farq?  
A: compileSdk = build time SDK version (36). minSdk = minimum Android version jahan app chalegi (21 = Android 5.0).

Q46: Image picker flow?  
A: PermissionService permission -> ImagePicker pick image/camera -> File path -> upload Cloudinary -> URL Firestore.

Q47: ProductModel mein listingType enum kyun?  
A: Ek hi model se sell, rent, exchange listings handle karne ke liye type discriminate karta hai queries aur UI mein.

Q48: Error handling strategy?  
A: try/catch blocks services aur screens mein, AppLogger.error logging, user ko SnackBar/AlertDialog se message.

Q49: Testing kya hai project mein?  
A: test/widget_test.dart default Flutter test hai — comprehensive tests abhi limited hain.

Q50: Agar examiner pooche improvements?  
A: Repository pattern, full Provider adoption, pagination, Crashlytics, proper payment gateway, complete Firestore rules, API keys server-side proxy, cached_network_image, release signing.

Q51: Navigator.push vs pushReplacement?  
A: push nayi screen stack par add karta hai back se wapas aa sakte ho. pushReplacement current screen replace karta hai — jaise splash se home.

Q52: GlobalKey Navigator ka kya fata hai?  
A: appNavigatorKey se bina BuildContext ke navigation — notification tap se NotificationsScreen open.

Q53: encrypt package AES-GCM kyun?  
A: GCM authenticated encryption hai — integrity + confidentiality. CBC se zyada secure considered for new code.

Q54: EmailJS kya hai?  
A: Third-party service jo client/server se email templates bhej sakti hai bina apna SMTP setup kiye. Welcome email ke liye use hua.

Q55: Campus Cart ka target user kaun?  
A: Verified university students — specifically UET domain @student.uet.edu.pk enforced for Google sign-in.

---

# 20. Final Cheat Sheet (15-Minute Revision)

## Entry & Config
- `lib/main.dart` — startup sequence, Provider, MaterialApp
- `lib/firebase_options.dart` — Firebase platform config
- `.env` — all API secrets
- `lib/utils/app_constants.dart` — collection names, limits, env getters
- `pubspec.yaml` — dependencies v1.0.0+1

## All Services (16)
auth, firestore, storage(Cloudinary), api_client(Dio), ai_description(Gemini), notification(FCM), background_task(Workmanager), encryption, secure_config, admob_interstitial, ad_consent, permission, app_logger, performance, product_processing, verification

## All Models (5)
UserModel, ProductModel, ExchangeRequestModel, RentalRequestModel, AppNotificationModel

## All Screens (22)
splash, auth, verification, profile_setup, home, buy, sell, seller_information, post_confirmation, rent, available_for_exchange, my_exchange, my_listings, my_orders, product_details, payment, chats, chat_thread, notifications, edit_profile, help_support

## Firebase Components
- Auth: email/password + Google
- Firestore: 10+ collections
- FCM: push + local display
- NO Firebase Storage

## External APIs
Cloudinary (upload), Gemini (AI), EmailJS (email), AdMob (ads), Google Sign-In

## Ads
- App ID: ca-app-pub-9446602979817306~4730229871
- Interstitial: env or test ID — home/buy/rent/details
- Banner: test ID on product_details
- Consent: ad_consent_service.dart

## Permissions
Camera, Gallery, Mic (voice), Notifications — NOT location/contacts

## Security Highlights
AES image URL encryption, secure storage for keys, firestore.rules, .env for secrets  
Weaknesses: client API keys, incomplete rules, simulated payment

## Architecture One-Liner
**Service-Oriented + StatefulWidget UI + Partial Provider + Firestore backend + Cloudinary media**

## Key Flows to Remember
1. Auth: Splash -> Auth -> Verify -> Profile -> Home
2. Sell: Form -> Cloudinary -> Firestore products
3. Buy: Details -> Payment record -> mark unavailable
4. Chat: thread + messages subcollection + streams

---

# 21. Architecture Diagrams (Text Based)

## Layer Diagram
```
+------------------------------------------+
|           PRESENTATION LAYER             |
|  Screens (22) + Widgets (11)             |
|  StatefulWidget, setState, StreamBuilder |
+------------------------------------------+
                    |
                    v
+------------------------------------------+
|            SERVICE LAYER               |
|  AuthService | FirestoreService | etc.   |
+------------------------------------------+
                    |
        +-----------+-----------+
        v           v           v
   Firebase     Cloudinary    Gemini
   Firestore    EmailJS       AdMob
   Auth/FCM
```

## Auth Flow
```
User -> AuthScreen -> AuthService.signIn/signUp
  -> Firebase Auth
  -> [Google: domain check @student.uet.edu.pk]
  -> [Email: verification link]
  -> ProfileSetupScreen -> Firestore users doc
  -> HomeScreen
```

## Data Flow (Product Listing)
```
SellScreen (form data)
  -> SellerInformationScreen
  -> StorageService -> Cloudinary API -> URLs
  -> ProductModel.toJson() [encrypt URLs]
  -> FirestoreService.addProduct()
  -> Firestore products/{id}
  -> PostConfirmationScreen
```

---

**Report End — Good luck for your viva!**
