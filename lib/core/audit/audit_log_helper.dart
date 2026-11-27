import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:societybox/core/database/firestore_paths.dart';

/// Builds immutable audit log payloads for Firestore transactions and batches.
class AuditLogHelper {
  AuditLogHelper._();

  static Map<String, dynamic> buildEntry({
    required String actorUid,
    required String societyId,
    required String action,
    required String moduleId,
    required String targetEntity,
    Map<String, dynamic>? previousValue,
    Map<String, dynamic>? newValue,
  }) {
    return {
      'actorUid': actorUid,
      'societyId': societyId,
      'action': action,
      'moduleId': moduleId,
      'targetEntity': targetEntity,
      'previousValue': previousValue ?? const <String, dynamic>{},
      'newValue': newValue ?? const <String, dynamic>{},
      'timestamp': FieldValue.serverTimestamp(),
    };
  }

  static void enqueueInTransaction(
    Transaction tx,
    FirebaseFirestore firestore, {
    required String actorUid,
    required String societyId,
    required String action,
    required String moduleId,
    required String targetEntity,
    Map<String, dynamic>? previousValue,
    Map<String, dynamic>? newValue,
  }) {
    final ref = FirestorePaths.auditLogs(firestore, societyId).doc();
    tx.set(
      ref,
      buildEntry(
        actorUid: actorUid,
        societyId: societyId,
        action: action,
        moduleId: moduleId,
        targetEntity: targetEntity,
        previousValue: previousValue,
        newValue: newValue,
      ),
    );
  }

  static void enqueueInBatch(
    WriteBatch batch,
    FirebaseFirestore firestore, {
    required String actorUid,
    required String societyId,
    required String action,
    required String moduleId,
    required String targetEntity,
    Map<String, dynamic>? previousValue,
    Map<String, dynamic>? newValue,
  }) {
    final ref = FirestorePaths.auditLogs(firestore, societyId).doc();
    batch.set(
      ref,
      buildEntry(
        actorUid: actorUid,
        societyId: societyId,
        action: action,
        moduleId: moduleId,
        targetEntity: targetEntity,
        previousValue: previousValue,
        newValue: newValue,
      ),
    );
  }
}
