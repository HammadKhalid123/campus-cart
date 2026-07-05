import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';

import '../firebase_options.dart';
import 'app_logger.dart';

class BackgroundTaskService {
  BackgroundTaskService._();

  static const String periodicSyncTask = 'campus_cart_periodic_sync';

  static Future<void> initialize() async {
    await Workmanager().initialize(
      callbackDispatcher,
      isInDebugMode: false,
    );

    await registerTasks();
  }

  static Future<void> registerTasks() async {
    await Workmanager().registerPeriodicTask(
      periodicSyncTask,
      periodicSyncTask,
      frequency: const Duration(hours: 6),
      constraints: Constraints(
        networkType: NetworkType.connected,
      ),
      existingWorkPolicy: ExistingWorkPolicy.keep,
    );
  }

  @pragma('vm:entry-point')
  static void callbackDispatcher() {
    Workmanager().executeTask((taskName, inputData) async {
      WidgetsFlutterBinding.ensureInitialized();
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );

      try {
        if (taskName == periodicSyncTask) {
          await _runPeriodicSync();
        }
        return true;
      } catch (error, stackTrace) {
        AppLogger.error('Background task failed', error, stackTrace);
        return false;
      }
    });
  }

  static Future<void> _runPeriodicSync() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    AppLogger.info('Background sync running for ${currentUser.uid}');

    if (!Platform.isAndroid && !Platform.isIOS) return;
  }
}