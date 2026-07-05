import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

import 'app_logger.dart';

class PerformanceService {
  PerformanceService._();

  static void attachFrameTimingLogger() {
    if (!kDebugMode) return;

    SchedulerBinding.instance.addTimingsCallback((timings) {
      for (final timing in timings) {
        final buildMs = timing.buildDuration.inMilliseconds;
        final rasterMs = timing.rasterDuration.inMilliseconds;
        if (buildMs > 16 || rasterMs > 16) {
          AppLogger.warn(
            'Slow frame detected: build=${buildMs}ms raster=${rasterMs}ms',
          );
        }
      }
    });
  }
}