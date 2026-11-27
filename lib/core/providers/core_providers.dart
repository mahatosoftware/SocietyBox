import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:societybox/core/analytics/telemetry_service.dart';
import 'package:societybox/core/database/local_cache_service.dart';
import 'package:societybox/core/events/domain_event_bus.dart';
import 'package:societybox/core/notifications/notification_queue_service.dart';
import 'package:societybox/core/payments/payment_service.dart';
import 'package:societybox/core/shared_engines/booking_engine.dart';
import 'package:societybox/core/shared_engines/borrowing_engine.dart';
import 'package:societybox/core/shared_engines/resource_repository.dart';
import 'package:societybox/core/shared_engines/rules_engine.dart';

/// Holds any startup error from `Firebase.initializeApp()` so the app can
/// render a helpful setup screen instead of crashing before `runApp()`.
final firebaseInitErrorProvider = Provider<String?>((ref) => null);

final isFirebaseReadyProvider = Provider<bool>((ref) {
  return Firebase.apps.isNotEmpty && ref.watch(firebaseInitErrorProvider) == null;
});

final firebaseAuthProvider = Provider<FirebaseAuth>((ref) {
  return FirebaseAuth.instance;
});

final firestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

final storageProvider = Provider<FirebaseStorage>((ref) {
  return FirebaseStorage.instance;
});

final messagingProvider = Provider<FirebaseMessaging>((ref) {
  return FirebaseMessaging.instance;
});

final localCacheProvider = Provider<LocalCacheService>((ref) {
  return LocalCacheService();
});

final domainEventBusProvider = Provider<DomainEventBus>((ref) {
  final bus = DomainEventBus();
  ref.onDispose(bus.dispose);
  return bus;
});

final telemetryServiceProvider = Provider<TelemetryService>((ref) {
  return TelemetryService(
    analytics: FirebaseAnalytics.instance,
    crashlytics: FirebaseCrashlytics.instance,
  );
});

final notificationQueueServiceProvider =
    Provider<NotificationQueueService>((ref) {
  return NotificationQueueService(firestore: ref.watch(firestoreProvider));
});

final paymentServiceProvider = Provider<PaymentService>((ref) {
  return PaymentService(
    firestore: ref.watch(firestoreProvider),
    auth: ref.watch(firebaseAuthProvider),
    notificationQueue: ref.watch(notificationQueueServiceProvider),
  );
});

final rulesEngineProvider = Provider<RulesEngine>((ref) {
  return const RulesEngine();
});

final resourceRepositoryProvider = Provider<ResourceRepository>((ref) {
  return FirebaseResourceRepository(firestore: ref.watch(firestoreProvider));
});

final borrowingRepositoryProvider = Provider<BorrowingRepository>((ref) {
  return FirebaseBorrowingRepository(
    firestore: ref.watch(firestoreProvider),
    auth: ref.watch(firebaseAuthProvider),
  );
});

final bookingRepositoryProvider = Provider<BookingRepository>((ref) {
  return FirebaseBookingRepository(
    firestore: ref.watch(firestoreProvider),
    auth: ref.watch(firebaseAuthProvider),
    notificationQueue: ref.watch(notificationQueueServiceProvider),
  );
});
