import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:societybox/core/audit/audit_log_helper.dart';
import 'package:societybox/core/database/firestore_paths.dart';
import 'package:societybox/core/notifications/notification_queue_service.dart';
import 'package:uuid/uuid.dart';

/// Client-side payment claim service using Firestore transactions and
/// unique transaction-reference locks.
///
/// Clients can only submit `pending_verification` claims (`verifiedByServer: false`);
/// verification (`verifiedByServer: true`, `status: 'paid'`) is reserved for a
/// trusted backend / payment webhook / GitHub Actions reconciliation job.
class PaymentService {
  PaymentService({
    required this._firestore,
    required this._auth,
    required this._notificationQueue,
  });

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final NotificationQueueService _notificationQueue;
  static const _uuid = Uuid();

  static String sanitizeTransactionRef(String rawRef) =>
      rawRef.trim().replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');

  Future<PaymentVerificationResult> submitAndVerifyPayment({
    required String societyId,
    required String moduleId,
    required String referenceId,
    required double amount,
    required String gatewayProvider,
    required String gatewayTransactionRef,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Authentication is required to submit a payment claim.');
    }
    final sanitizedRef = sanitizeTransactionRef(gatewayTransactionRef);
    if (amount <= 0 || sanitizedRef.isEmpty) {
      throw ArgumentError('Valid payment amount and transaction reference are required.');
    }

    final idempotencyKey = _uuid.v4();
    final lockRef = FirestorePaths.paymentTransactionLocks(_firestore, societyId)
        .doc(sanitizedRef);
    final contribRef =
        FirestorePaths.contributions(_firestore, societyId).doc();

    return _firestore.runTransaction((tx) async {
      final lockSnap = await tx.get(lockRef);
      if (lockSnap.exists) {
        final existingData = lockSnap.data()!;
        final existingContributionId =
            existingData['contributionId'] as String? ?? '';
        // Idempotent retry by same user for the same reference.
        if (existingData['uid'] == user.uid &&
            existingData['referenceId'] == referenceId) {
          return PaymentVerificationResult(
            contributionId: existingContributionId,
            verified: false,
            status: 'pending_verification',
          );
        }
        throw StateError('Duplicate payment transaction reference.');
      }

      tx.set(lockRef, {
        'contributionId': contribRef.id,
        'uid': user.uid,
        'referenceId': referenceId,
        'gatewayTransactionRef': gatewayTransactionRef.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });

      tx.set(contribRef, {
        'moduleId': moduleId,
        'referenceId': referenceId,
        'uid': user.uid,
        'amount': amount,
        'gatewayProvider': gatewayProvider.trim(),
        'gatewayTransactionRef': gatewayTransactionRef.trim(),
        'status': 'pending_verification',
        'verifiedByServer': false,
        'idempotencyKey': idempotencyKey,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (moduleId == 'group_buy') {
        final partRef = FirestorePaths.purchaseParticipants(_firestore, societyId)
            .doc('${referenceId}_${user.uid}');
        tx.update(partRef, {
          'paymentStatus': 'pending_verification',
          'lastClaimContributionId': contribRef.id,
        });
      }

      AuditLogHelper.enqueueInTransaction(
        tx,
        _firestore,
        actorUid: user.uid,
        societyId: societyId,
        action: 'payment.claimed',
        moduleId: moduleId,
        targetEntity: contribRef.path,
        newValue: {
          'amount': amount,
          'gatewayProvider': gatewayProvider.trim(),
          'status': 'pending_verification',
        },
      );

      _notificationQueue.enqueueInTransaction(
        tx,
        societyId: societyId,
        eventType: NotificationEventTypes.paymentClaim,
        title: 'Payment claim submitted',
        body: 'Payment claim of $amount is pending verification.',
        createdByUid: user.uid,
        targetTopic: 'society_${societyId}_admins',
        data: {
          'contributionId': contribRef.id,
          'referenceId': referenceId,
          'moduleId': moduleId,
        },
      );

      return PaymentVerificationResult(
        contributionId: contribRef.id,
        verified: false,
        status: 'pending_verification',
      );
    });
  }
}

class PaymentVerificationResult {
  const PaymentVerificationResult({
    required this.contributionId,
    required this.verified,
    required this.status,
  });

  final String contributionId;
  final bool verified;
  final String status;
}
