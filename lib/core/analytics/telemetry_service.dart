import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Centralized analytics and crash reporting service scoped by moduleId.
class TelemetryService {
  TelemetryService({
    this._analytics,
    this._crashlytics,
  });

  final FirebaseAnalytics? _analytics;
  final FirebaseCrashlytics? _crashlytics;

  Future<void> logModuleEvent({
    required String moduleId,
    required String eventName,
    Map<String, Object>? parameters,
  }) async {
    try {
      await _analytics?.logEvent(
        name: '${moduleId}_$eventName',
        parameters: parameters,
      );
    } catch (e) {
      debugPrint('Analytics log skipped: $e');
    }
  }

  Future<void> recordError(Object error, StackTrace stack, {String? reason}) async {
    try {
      if (!kIsWeb) {
        await _crashlytics?.recordError(error, stack, reason: reason);
      }
    } catch (e) {
      debugPrint('Crashlytics record skipped: $e');
    }
  }
}
