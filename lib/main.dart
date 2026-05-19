import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'firebase_options.dart';
import 'screens/chats_screen.dart';
import 'screens/edit_profile_screen.dart';
import 'screens/home_screen.dart';
import 'screens/sell_screen.dart';
import 'screens/splash_screen.dart';
import 'services/admob_interstitial_service.dart';
import 'utils/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await dotenv.load(fileName: '.env');

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await MobileAds.instance.initialize();
  InterstitialAdService.preload(
    adUnitId: 'ca-app-pub-3940256099942544/1033173712',
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final navigatorKey = GlobalKey<NavigatorState>();

    return MaterialApp(
      navigatorKey: navigatorKey,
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
                  final state = navigatorKey.currentState;
                  if (state != null && state.canPop()) {
                    state.maybePop();
                  }
                  return null;
                },
              ),
              _OpenNavShortcutIntent:
                  CallbackAction<_OpenNavShortcutIntent>(
                onInvoke: (intent) {
                  final state = navigatorKey.currentState;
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
    );
  }
}

class _OpenNavShortcutIntent extends Intent {
  final int index;

  const _OpenNavShortcutIntent(this.index);
}
