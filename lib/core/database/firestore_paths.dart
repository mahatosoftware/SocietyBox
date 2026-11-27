import 'package:cloud_firestore/cloud_firestore.dart';

/// Centralized multi-tenant Firestore path builders.
class FirestorePaths {
  FirestorePaths._();

  static CollectionReference<Map<String, dynamic>> users(FirebaseFirestore db) =>
      db.collection('users');

  static DocumentReference<Map<String, dynamic>> user(
    FirebaseFirestore db,
    String uid,
  ) =>
      users(db).doc(uid);

  static DocumentReference<Map<String, dynamic>> userPreferences(
    FirebaseFirestore db,
    String uid,
    String societyId,
  ) =>
      user(db, uid).collection('preferences').doc(societyId);

  static CollectionReference<Map<String, dynamic>> societies(
    FirebaseFirestore db,
  ) =>
      db.collection('societies');

  static DocumentReference<Map<String, dynamic>> society(
    FirebaseFirestore db,
    String societyId,
  ) =>
      societies(db).doc(societyId);

  static CollectionReference<Map<String, dynamic>> societyJoinCodes(
    FirebaseFirestore db,
  ) =>
      db.collection('societyJoinCodes');

  static DocumentReference<Map<String, dynamic>> societyJoinCode(
    FirebaseFirestore db,
    String joinCode,
  ) =>
      societyJoinCodes(db).doc(joinCode);

  static CollectionReference<Map<String, dynamic>> notificationEvents(
    FirebaseFirestore db,
  ) =>
      db.collection('notificationEvents');

  static CollectionReference<Map<String, dynamic>> members(
    FirebaseFirestore db,
    String societyId,
  ) =>
      society(db, societyId).collection('members');

  static DocumentReference<Map<String, dynamic>> moduleSettings(
    FirebaseFirestore db,
    String societyId,
  ) =>
      society(db, societyId).collection('settings').doc('modules');

  static DocumentReference<Map<String, dynamic>> permissionSettings(
    FirebaseFirestore db,
    String societyId,
  ) =>
      society(db, societyId).collection('settings').doc('permissions');

  static DocumentReference<Map<String, dynamic>> policySettings(
    FirebaseFirestore db,
    String societyId,
  ) =>
      society(db, societyId).collection('settings').doc('policies');

  static DocumentReference<Map<String, dynamic>> subscriptionSettings(
    FirebaseFirestore db,
    String societyId,
  ) =>
      society(db, societyId).collection('settings').doc('subscription');

  static CollectionReference<Map<String, dynamic>> resources(
    FirebaseFirestore db,
    String societyId,
  ) =>
      society(db, societyId).collection('resources');

  static CollectionReference<Map<String, dynamic>> bookings(
    FirebaseFirestore db,
    String societyId,
  ) =>
      society(db, societyId).collection('bookings');

  static CollectionReference<Map<String, dynamic>> bookingSlotLocks(
    FirebaseFirestore db,
    String societyId,
  ) =>
      society(db, societyId).collection('bookingSlotLocks');

  static CollectionReference<Map<String, dynamic>> borrowings(
    FirebaseFirestore db,
    String societyId,
  ) =>
      society(db, societyId).collection('borrowings');

  static CollectionReference<Map<String, dynamic>> activeBorrowingLocks(
    FirebaseFirestore db,
    String societyId,
  ) =>
      society(db, societyId).collection('activeBorrowingLocks');

  static CollectionReference<Map<String, dynamic>> purchaseCampaigns(
    FirebaseFirestore db,
    String societyId,
  ) =>
      society(db, societyId).collection('purchaseCampaigns');

  static CollectionReference<Map<String, dynamic>> purchaseParticipants(
    FirebaseFirestore db,
    String societyId,
  ) =>
      society(db, societyId).collection('purchaseParticipants');

  static CollectionReference<Map<String, dynamic>> vendorQuotations(
    FirebaseFirestore db,
    String societyId,
  ) =>
      society(db, societyId).collection('vendorQuotations');

  static CollectionReference<Map<String, dynamic>> purchaseOrders(
    FirebaseFirestore db,
    String societyId,
  ) =>
      society(db, societyId).collection('purchaseOrders');

  static CollectionReference<Map<String, dynamic>> contributions(
    FirebaseFirestore db,
    String societyId,
  ) =>
      society(db, societyId).collection('contributions');

  static CollectionReference<Map<String, dynamic>> paymentTransactionLocks(
    FirebaseFirestore db,
    String societyId,
  ) =>
      society(db, societyId).collection('paymentTransactionLocks');

  static CollectionReference<Map<String, dynamic>> auditLogs(
    FirebaseFirestore db,
    String societyId,
  ) =>
      society(db, societyId).collection('auditLogs');
}
