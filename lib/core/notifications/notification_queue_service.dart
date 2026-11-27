import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:societybox/core/database/firestore_paths.dart';

/// Supported notification event types processed by the GitHub Actions FCM worker.
class NotificationEventTypes {
  NotificationEventTypes._();

  static const String societyAnnouncement = 'society_announcement';
  static const String memberJoined = 'member_joined';
  static const String bookingConfirmed = 'booking_confirmed';
  static const String bookingCancelled = 'booking_cancelled';
  static const String groupBuyUpdate = 'group_buy_update';
  static const String contributionRequest = 'contribution_request';
  static const String paymentClaim = 'payment_claim';
  static const String scheduledReminder = 'scheduled_reminder';
}

/// Queues notification events into `notificationEvents/{eventId}` for
/// asynchronous delivery via GitHub Actions + FCM HTTP v1.
class NotificationQueueService {
  NotificationQueueService({required this._firestore});

  final FirebaseFirestore _firestore;

  Map<String, dynamic> buildEvent({
    required String societyId,
    required String eventType,
    required String title,
    required String body,
    required String createdByUid,
    String? targetUid,
    String? targetTopic,
    Map<String, dynamic>? data,
  }) {
    return {
      'societyId': societyId,
      'eventType': eventType,
      'title': title,
      'body': body,
      'createdByUid': createdByUid,
      'targetUid': targetUid,
      'targetTopic': targetTopic ?? 'society_$societyId',
      'data': data ?? const <String, dynamic>{},
      'status': 'pending',
      'attempts': 0,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  Future<String> enqueue({
    required String societyId,
    required String eventType,
    required String title,
    required String body,
    required String createdByUid,
    String? targetUid,
    String? targetTopic,
    Map<String, dynamic>? data,
  }) async {
    final doc = FirestorePaths.notificationEvents(_firestore).doc();
    await doc.set(
      buildEvent(
        societyId: societyId,
        eventType: eventType,
        title: title,
        body: body,
        createdByUid: createdByUid,
        targetUid: targetUid,
        targetTopic: targetTopic,
        data: data,
      ),
    );
    return doc.id;
  }

  void enqueueInTransaction(
    Transaction tx, {
    required String societyId,
    required String eventType,
    required String title,
    required String body,
    required String createdByUid,
    String? targetUid,
    String? targetTopic,
    Map<String, dynamic>? data,
  }) {
    final doc = FirestorePaths.notificationEvents(_firestore).doc();
    tx.set(
      doc,
      buildEvent(
        societyId: societyId,
        eventType: eventType,
        title: title,
        body: body,
        createdByUid: createdByUid,
        targetUid: targetUid,
        targetTopic: targetTopic,
        data: data,
      ),
    );
  }
}
