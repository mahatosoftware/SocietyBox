import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:societybox/core/audit/audit_log_helper.dart';
import 'package:societybox/core/database/firestore_paths.dart';
import 'package:societybox/core/notifications/notification_queue_service.dart';
import 'package:societybox/core/providers/core_providers.dart';
import 'package:societybox/features/auth/domain/user_session.dart';

final societyOnboardingRepoProvider =
    Provider<SocietyOnboardingRepository>((ref) {
  return SocietyOnboardingRepository(
    firestore: ref.watch(firestoreProvider),
    auth: ref.watch(firebaseAuthProvider),
    notificationQueue: ref.watch(notificationQueueServiceProvider),
  );
});

final pendingSocietiesProvider = StreamProvider<List<SocietyEntity>>((ref) {
  final db = ref.watch(firestoreProvider);
  return FirestorePaths.societies(db)
      .where('approvalStatus', isEqualTo: 'pending')
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((snap) => snap.docs.map(SocietyEntity.fromDoc).toList());
});

class SocietyOnboardingRepository {
  SocietyOnboardingRepository({
    required this._firestore,
    required this._auth,
    required this._notificationQueue,
  });

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final NotificationQueueService _notificationQueue;

  static final _random = Random.secure();

  static String _generateJoinCode(String name) {
    final cleaned = name.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toUpperCase();
    final prefix = cleaned.length >= 4
        ? cleaned.substring(0, 4)
        : cleaned.padRight(4, 'X');
    final suffix = 1000 + _random.nextInt(9000);
    return 'SB-$prefix-$suffix';
  }

  Future<void> _ensureUserProfileDoc(User user) async {
    final userRef = FirestorePaths.user(_firestore, user.uid);
    final snap = await userRef.get();
    if (!snap.exists) {
      final rawName = user.displayName?.trim() ?? '';
      await userRef.set({
        'uid': user.uid,
        'email': user.email ?? '',
        'displayName': rawName.isNotEmpty ? rawName : 'Resident',
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  /// Registers a new society with `approvalStatus: 'pending'` using a Firestore
  /// batch and reserves its lookup entry in `societyJoinCodes/{joinCode}`.
  Future<String> registerSociety({
    required String name,
    required String registrationNumber,
    required String address,
    required String city,
    required String pinCode,
    required int totalFlats,
    required String subscriptionPlan,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Authentication is required to register a society.');
    }

    await _ensureUserProfileDoc(user);

    final trimmedName = name.trim();
    final joinCode = _generateJoinCode(trimmedName);
    final societyRef = FirestorePaths.societies(_firestore).doc();
    final joinCodeRef = FirestorePaths.societyJoinCode(_firestore, joinCode);
    final userRef = FirestorePaths.user(_firestore, user.uid);

    final batch = _firestore.batch();
    batch.set(societyRef, {
      'name': trimmedName,
      'registrationNumber': registrationNumber.trim(),
      'address': address.trim(),
      'city': city.trim(),
      'pinCode': pinCode.trim(),
      'totalFlats': totalFlats,
      'joinCode': joinCode,
      'approvalStatus': 'pending',
      'subscriptionPlan': subscriptionPlan,
      'createdByUid': user.uid,
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.set(joinCodeRef, {
      'societyId': societyRef.id,
      'societyName': trimmedName,
      'approvalStatus': 'pending',
      'createdByUid': user.uid,
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.update(userRef, {
      'activeSocietyId': societyRef.id,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
    return societyRef.id;
  }

  /// Resident joins an approved society using its join code without querying
  /// the entire `societies` collection.
  Future<void> joinSociety({
    required String joinCode,
    required String flatNumber,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Authentication is required to join a society.');
    }

    await _ensureUserProfileDoc(user);

    final normalizedCode = joinCode.trim().toUpperCase();
    final normalizedFlat = flatNumber.trim().toUpperCase();
    if (normalizedCode.isEmpty || normalizedFlat.isEmpty) {
      throw ArgumentError('Join code and flat number are required.');
    }

    final codeSnap =
        await FirestorePaths.societyJoinCode(_firestore, normalizedCode).get();
    if (!codeSnap.exists) {
      throw StateError('No society found with join code $normalizedCode.');
    }
    final codeData = codeSnap.data()!;
    if (codeData['approvalStatus'] != 'approved') {
      throw StateError('This society is not approved yet.');
    }
    final societyId = codeData['societyId'] as String? ?? '';
    if (societyId.isEmpty) {
      throw StateError('Invalid society join code record.');
    }

    final memberRef = FirestorePaths.members(_firestore, societyId).doc(user.uid);
    final userRef = FirestorePaths.user(_firestore, user.uid);

    await _firestore.runTransaction((tx) async {
      final existingMember = await tx.get(memberRef);
      if (existingMember.exists) {
        throw StateError('You have already requested or joined this society.');
      }

      final displayName = (user.displayName?.trim().isNotEmpty ?? false)
          ? user.displayName!.trim()
          : 'Resident';

      tx.set(memberRef, {
        'uid': user.uid,
        'displayName': displayName,
        'email': user.email ?? '',
        'flatNumber': normalizedFlat,
        'role': 'resident',
        'membershipStatus': 'pending',
        'permissions': const <String>[],
        'joinedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      tx.update(userRef, {
        'activeSocietyId': societyId,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      _notificationQueue.enqueueInTransaction(
        tx,
        societyId: societyId,
        eventType: NotificationEventTypes.memberJoined,
        title: 'New member join request',
        body: '$displayName ($normalizedFlat) requested to join the society.',
        createdByUid: user.uid,
        targetTopic: 'society_${societyId}_admins',
        data: {'memberUid': user.uid, 'flatNumber': normalizedFlat},
      );
    });
  }

  /// Super Administrator approves a pending society registration.
  /// Protected by Firestore Security Rules (`users/{uid}.isSuperAdmin == true`).
  Future<void> approveSociety(String societyId) async {
    final reviewer = _auth.currentUser;
    if (reviewer == null) {
      throw StateError('Authentication is required.');
    }

    final societyRef = FirestorePaths.society(_firestore, societyId);
    await _firestore.runTransaction((tx) async {
      final societySnap = await tx.get(societyRef);
      if (!societySnap.exists) {
        throw StateError('Society not found.');
      }
      final sData = societySnap.data()!;
      if (sData['approvalStatus'] == 'approved') return;

      final creatorUid = sData['createdByUid'] as String? ?? '';
      final joinCode = sData['joinCode'] as String? ?? '';
      final creatorSnap =
          await tx.get(FirestorePaths.user(_firestore, creatorUid));
      final creatorData = creatorSnap.data() ?? const <String, dynamic>{};

      tx.update(societyRef, {
        'approvalStatus': 'approved',
        'reviewedByUid': reviewer.uid,
        'approvedAt': FieldValue.serverTimestamp(),
      });

      if (joinCode.isNotEmpty) {
        tx.update(FirestorePaths.societyJoinCode(_firestore, joinCode), {
          'approvalStatus': 'approved',
        });
      }

      tx.set(FirestorePaths.members(_firestore, societyId).doc(creatorUid), {
        'uid': creatorUid,
        'displayName': creatorData['displayName'] as String? ?? 'Society Admin',
        'email': creatorData['email'] as String? ?? '',
        'flatNumber': 'ADMIN',
        'role': 'society_admin',
        'membershipStatus': 'active',
        'permissions': const <String>['*'],
        'joinedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      tx.set(FirestorePaths.moduleSettings(_firestore, societyId), {
        'modules': {
          'library': {'enabled': true, 'displayOrder': 0, 'settings': {}},
          'sports_equipment': {
            'enabled': true,
            'displayOrder': 1,
            'settings': {},
          },
          'amenity_booking': {
            'enabled': true,
            'displayOrder': 2,
            'settings': {},
          },
          'group_buy': {'enabled': false, 'displayOrder': 3, 'settings': {}},
        },
        'updatedAt': FieldValue.serverTimestamp(),
      });

      tx.set(FirestorePaths.policySettings(_firestore, societyId), {
        'version': 1,
        'societyDefault': {
          'maxConcurrentItems': 2,
          'maxBookingHours': 2,
          'advanceBookingDays': 14,
          'issueDurationDays': 7,
          'maxRenewals': 1,
          'requiresApproval': false,
          'depositAmount': 0,
          'latePenaltyPerDay': 10,
        },
        'modulePolicies': const <String, dynamic>{},
        'categoryPolicies': const <String, dynamic>{},
      });

      AuditLogHelper.enqueueInTransaction(
        tx,
        _firestore,
        actorUid: reviewer.uid,
        societyId: societyId,
        action: 'society.approved',
        moduleId: 'onboarding',
        targetEntity: societyRef.path,
        previousValue: {'approvalStatus': sData['approvalStatus']},
        newValue: {'approvalStatus': 'approved'},
      );
    });
  }

  /// Super Administrator rejects a pending society registration.
  Future<void> rejectSociety(String societyId, String reason) async {
    final reviewer = _auth.currentUser;
    if (reviewer == null) {
      throw StateError('Authentication is required.');
    }

    final trimmedReason = reason.trim().isNotEmpty
        ? reason.trim()
        : 'Registration details could not be verified.';
    final societyRef = FirestorePaths.society(_firestore, societyId);

    await _firestore.runTransaction((tx) async {
      final societySnap = await tx.get(societyRef);
      if (!societySnap.exists) {
        throw StateError('Society not found.');
      }
      final sData = societySnap.data()!;
      final joinCode = sData['joinCode'] as String? ?? '';

      tx.update(societyRef, {
        'approvalStatus': 'rejected',
        'rejectionReason': trimmedReason,
        'reviewedByUid': reviewer.uid,
        'reviewedAt': FieldValue.serverTimestamp(),
      });

      if (joinCode.isNotEmpty) {
        tx.update(FirestorePaths.societyJoinCode(_firestore, joinCode), {
          'approvalStatus': 'rejected',
        });
      }

      AuditLogHelper.enqueueInTransaction(
        tx,
        _firestore,
        actorUid: reviewer.uid,
        societyId: societyId,
        action: 'society.rejected',
        moduleId: 'onboarding',
        targetEntity: societyRef.path,
        previousValue: {'approvalStatus': sData['approvalStatus']},
        newValue: {
          'approvalStatus': 'rejected',
          'rejectionReason': trimmedReason,
        },
      );
    });
  }
}
