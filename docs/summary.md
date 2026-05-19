Project Summary — Campus Cart (concise, Romanized English)

**Authentication (Kahan aur kaise):**
- Firebase Email/Password + Google Sign-In is used.
- UI: [lib/screens/auth_screen.dart](lib/screens/auth_screen.dart) — `AuthScreen` handles sign-in, sign-up, email verification, password reset and Google continue.
- Logic & backend hooks: [lib/services/auth_service.dart](lib/services/auth_service.dart) — contains `signIn`, `signUp`, `signInWithGoogle`, `sendEmailVerification`, `resetPassword`, `saveUserProfile`, `getUserProfile`.
- Email verification flow: `AuthScreen` calls `AuthService.sendEmailVerification()` and navigates to verification screens. Also see [lib/services/verification_service.dart](lib/services/verification_service.dart).

**Gemini API (Kahan setup aur kaise kaam karti hai):**
- Config: API key read from `.env` via [lib/utils/app_constants.dart](lib/utils/app_constants.dart) — `AppConstants.geminiApiKey` (env keys: `API_KEY` or `GEMINI_API_KEY`).
- Model: `gemini-2.5-flash` defined in `AppConstants.geminiModel`.
- Usage: [lib/services/ai_description_service.dart](lib/services/ai_description_service.dart) — calls Google Generative Language endpoint:
  `https://generativelanguage.googleapis.com/v1beta/models/${AppConstants.geminiModel}:generateContent?key=$apiKey`.
- Where used in UI: `WriteThroughAiButton` in widgets (lib/widgets/write_through_ai_button.dart) is used on sell/rent/exchange screens (e.g., [lib/screens/sell_screen.dart](lib/screens/sell_screen.dart), [lib/screens/rent_screen.dart](lib/screens/rent_screen.dart)).

**Database (Firestore) — kaunse kaam kahan hue:**
- Firestore is primary DB: service implementations in [lib/services/firestore_service.dart](lib/services/firestore_service.dart) and Firestore usage also in [lib/services/auth_service.dart](lib/services/auth_service.dart).
- Collections used (see `AppConstants`): `products`, `users`, `payments`, `notifications`, `chat_threads`, `reviews`, plus `rental_requests`, `exchange_requests`.
- Key DB operations:
  - Products: add/get/search/update/delete in `FirestoreService`.
  - Rental flows: `rental_requests` collection and transactional updates (accept/decline) in `FirestoreService`.
  - User profiles: `AuthService.saveUserProfile()` and `getUserProfile()` store/read `users`.
  - Welcome-email gating uses Firestore flag `welcomeEmailSent` to avoid duplicate EmailJS sends.

**Models (Total aur kahan defined):**
- Models live in `lib/models/`.
- Present models (main ones):
  - `UserModel` — [lib/models/user_model.dart](lib/models/user_model.dart)
  - `ProductModel` — [lib/models/product_model.dart](lib/models/product_model.dart)
  - `RentalRequestModel` — [lib/models/rental_request_model.dart](lib/models/rental_request_model.dart)
  - `ExchangeRequestModel` — [lib/models/exchange_request_model.dart](lib/models/exchange_request_model.dart)
  - `AppNotificationModel` — [lib/models/app_notification_model.dart](lib/models/app_notification_model.dart)

**Email (EmailJS aur Firebase email dono):**
- Firebase verification emails: triggered by `AuthService.sendEmailVerification()` using Firebase Auth built-in sendEmailVerification (see [lib/services/auth_service.dart](lib/services/auth_service.dart)).
- EmailJS (transactional welcome email): implemented in `sendWelcomeEmail()` at top of [lib/services/auth_service.dart](lib/services/auth_service.dart). It posts to `https://api.emailjs.com/api/v1.0/email/send` with `service_id`, `template_id`, and `user_id`/public key. `AppConstants` also exposes env keys for EmailJS (`EMAILJS_*`).
- Note: code includes a Firestore flag to avoid sending welcome email multiple times.

**Ads (kahan aur kaise run hoti hain):**
- Ads use `google_mobile_ads` plugin.
- Ad widget: [lib/widgets/admob_banner_widget.dart](lib/widgets/admob_banner_widget.dart) — `AdMobBannerWidget` creates and loads `BannerAd` and renders `AdWidget`.
- Where placed: used in UI such as [lib/screens/product_details_screen.dart](lib/screens/product_details_screen.dart) (search shows an instance) and can be dropped into other screens.

**Widgets (kahan use hue aur examples):**
- Widgets folder: `lib/widgets/` — contains reusable UI pieces like `primary_button.dart`, `labeled_text_field.dart`, `campus_page_app_bar.dart`, `campus_bottom_nav_bar.dart`, `admob_banner_widget.dart`, `write_through_ai_button.dart` etc. (full list in repo).
- Example usages:
  - `campus_page_app_bar.dart` and `campus_bottom_nav_bar.dart` use `FirestoreService` streams for counts/status.
  - `write_through_ai_button.dart` triggers AI description generation on sell/rent/exchange forms.

**Quick file list (open for details):**
- Authentication UI: [lib/screens/auth_screen.dart](lib/screens/auth_screen.dart)
- Auth logic & EmailJS: [lib/services/auth_service.dart](lib/services/auth_service.dart)
- Firestore service: [lib/services/firestore_service.dart](lib/services/firestore_service.dart)
- Gemini/AI service: [lib/services/ai_description_service.dart](lib/services/ai_description_service.dart)
- App constants/.env keys: [lib/utils/app_constants.dart](lib/utils/app_constants.dart)
- Models: [lib/models/](lib/models/)
- Widgets: [lib/widgets/](lib/widgets/)

**Next steps to get a PDF (local):**
1. Open the generated summary file: `docs/summary.md`.
2. Run the provided script `tools/generate_pdf.py` to produce `docs/summary.pdf` (requires Python and `reportlab`).

---
