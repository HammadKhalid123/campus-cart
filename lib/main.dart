import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'state/app_state_controller.dart';
import 'screens/chats_screen.dart';
import 'screens/edit_profile_screen.dart';
import 'screens/home_screen.dart';
import 'screens/sell_screen.dart';
import 'screens/splash_screen.dart';
import 'app/app_navigation.dart';
import 'services/app_logger.dart';
import 'services/background_task_service.dart';
import 'services/admob_interstitial_service.dart';
import 'services/notification_service.dart';
import 'services/performance_service.dart';
import 'services/secure_config_service.dart';
import 'services/ad_consent_service.dart';
import 'utils/app_constants.dart';
import 'utils/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await dotenv.load(fileName: '.env');
  AppLogger.init();
  await SecureConfigService.bootstrap();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  await BackgroundTaskService.initialize();
  PerformanceService.attachFrameTimingLogger();

  await MobileAds.instance.initialize();

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(
        NotificationService.instance.initialize(
          onTap: (_) async {
            openNotificationsScreen();
          },
        ),
      );

      final context = appNavigatorKey.currentContext;
      if (context != null) {
        unawaited(
          AdConsentService.ensureConsent(context).then((_) {
            InterstitialAdService.preload(
              adUnitId: AppConstants.admobInterstitialAdUnitId,
            );
          }),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AppStateController()..start(),
      child: MaterialApp(
        navigatorKey: appNavigatorKey,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const SplashScreen(),
        builder: (context, child) {
          return Shortcuts(
            shortcuts: const <ShortcutActivator, Intent>{
              SingleActivator(LogicalKeyboardKey.escape): DismissIntent(),
              SingleActivator(LogicalKeyboardKey.digit1, control: true):
                  _OpenNavShortcutIntent(0),
              SingleActivator(LogicalKeyboardKey.digit2, control: true):
                  _OpenNavShortcutIntent(1),
              SingleActivator(LogicalKeyboardKey.digit3, control: true):
                  _OpenNavShortcutIntent(2),
              SingleActivator(LogicalKeyboardKey.digit4, control: true):
                  _OpenNavShortcutIntent(3),
            },
            child: Actions(
              actions: <Type, Action<Intent>>{
                DismissIntent: CallbackAction<DismissIntent>(
                  onInvoke: (intent) {
                    final state = appNavigatorKey.currentState;
                    if (state != null && state.canPop()) {
                      state.maybePop();
                    }
                    return null;
                  },
                ),
                _OpenNavShortcutIntent:
                    CallbackAction<_OpenNavShortcutIntent>(
                  onInvoke: (intent) {
                    final state = appNavigatorKey.currentState;
                    if (state == null) return null;

                    switch (intent.index) {
                      case 0:
                        state.pushAndRemoveUntil(
                          MaterialPageRoute(builder: (_) => const HomeScreen()),
                          (route) => false,
                        );
                        break;
                      case 1:
                        state.push(
                          MaterialPageRoute(builder: (_) => const SellScreen()),
                        );
                        break;
                      case 2:
                        state.push(
                          MaterialPageRoute(builder: (_) => const ChatsScreen()),
                        );
                        break;
                      case 3:
                        state.push(
                          MaterialPageRoute(
                            builder: (_) => const EditProfileScreen(),
                          ),
                        );
                        break;
                    }
                    return null;
                  },
                ),
              },
              child: Focus(
                autofocus: true,
                child: child ?? const SizedBox.shrink(),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _OpenNavShortcutIntent extends Intent {
  final int index;

  const _OpenNavShortcutIntent(this.index);
}
