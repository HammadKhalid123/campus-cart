import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';

class AppLogger {
  AppLogger._();

  static final Logger _logger = Logger(
    printer: PrettyPrinter(
      methodCount: 1,
      errorMethodCount: 5,
      lineLength: 100,
      colors: kDebugMode,
      printEmojis: false,
      dateTimeFormat: DateTimeFormat.onlyTimeAndSinceStart,
    ),
  );

  static void init() {
    FlutterError.onError = (details) {
      FlutterError.presentError(details);
      error('Flutter error', details.exception, details.stack);
    };

    PlatformDispatcher.instance.onError = (error, stack) {
      AppLogger.error('Uncaught platform error', error, stack);
      return true;
    };
  }

  static void debug(String message, [Object? error, StackTrace? stackTrace]) {
    if (!kDebugMode) return;
    _logger.d(message, error: error, stackTrace: stackTrace);
  }

  static void info(String message) {
    if (!kReleaseMode) {
      _logger.i(message);
    }
  }

  static void warn(String message, [Object? error, StackTrace? stackTrace]) {
    _logger.w(message, error: error, stackTrace: stackTrace);
  }

  static void error(
    String message, [
    Object? error,
    StackTrace? stackTrace,
  ]) {
    _logger.e(message, error: error, stackTrace: stackTrace);
  }

  static Future<T> guard<T>(Future<T> Function() action, {String? label}) async {
    try {
      return await action();
    } catch (error, stackTrace) {
      AppLogger.error(label ?? 'Guarded async failure', error, stackTrace);
      rethrow;
    }
  }
}