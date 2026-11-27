import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:societybox/core/audit/audit_log_helper.dart';
import 'package:societybox/core/database/firestore_paths.dart';
import 'package:societybox/core/events/domain_event_bus.dart';
import 'package:societybox/core/providers/core_providers.dart';
import 'package:societybox/features/auth/domain/user_session.dart';
import 'package:societybox/features/auth/providers/auth_providers.dart';

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  return AdminRepository(
    firestore: ref.watch(firestoreProvider),
    auth: ref.watch(firebaseAuthProvider),
    eventBus: ref.watch(domainEventBusProvider),
  );
});

final societyMembersProvider = StreamProvider<List<SocietyMember>>((ref) {
  final session = ref.watch(activeSessionProvider).value;
  if (session == null || session.activeSocietyId == null) {
    return Stream.value(const []);
  }
  final sid = session.activeSocietyId!;
  final db = ref.watch(firestoreProvider);
  return FirestorePaths.members(db, sid)
      .orderBy('displayName')
      .limit(100)
      .snapshots()
      .map((snap) =>
          snap.docs.map((d) => SocietyMember.fromDoc(sid, d)).toList());
});

final societyAuditLogsProvider =
    StreamProvider<List<Map<String, dynamic>>>((ref) {
  final session = ref.watch(activeSessionProvider).value;
  if (session == null || session.activeSocietyId == null) {
    return Stream.value(const []);
  }
  final db = ref.watch(firestoreProvider);
  return FirestorePaths.auditLogs(db, session.activeSocietyId!)
      .orderBy('timestamp', descending: true)
      .limit(50)
      .snapshots()
      .map((snap) => snap.docs.map((d) => {'id': d.id, ...d.data()}).toList());
});

class AdminRepository {
  AdminRepository({
    required this._firestore,
    required this._auth,
    required this._eventBus,
  });

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final DomainEventBus _eventBus;

  Future<void> setModuleEnabled({
    required String societyId,
    required String moduleId,
    required bool enabled,
    required int displayOrder,
  }) async {
    final actorUid = _auth.currentUser?.uid;
    if (actorUid == null) {
      throw StateError('Authentication is required.');
    }

    final settingsRef = FirestorePaths.moduleSettings(_firestore, societyId);
    await _firestore.runTransaction((tx) async {
      final snap = await tx.get(settingsRef);
      final existingModules = Map<String, dynamic>.from(
        snap.data()?['modules'] as Map<String, dynamic>? ?? const {},
      );
      final prevModule = existingModules[moduleId] as Map<String, dynamic>?;
      final nextModule = {
        ...(prevModule ?? const <String, dynamic>{}),
        'enabled': enabled,
        'displayOrder': displayOrder,
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': actorUid,
      };
      existingModules[moduleId] = nextModule;

      tx.set(
        settingsRef,
        {
          'modules': existingModules,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      AuditLogHelper.enqueueInTransaction(
        tx,
        _firestore,
        actorUid: actorUid,
        societyId: societyId,
        action: 'module.toggled',
        moduleId: moduleId,
        targetEntity: settingsRef.path,
        previousValue: {'enabled': prevModule?['enabled']},
        newValue: {'enabled': enabled, 'displayOrder': displayOrder},
      );
    });

    _eventBus.publish(
      ModuleConfigUpdatedEvent(
        societyId: societyId,
        occurredAt: DateTime.now(),
      ),
    );
  }

  Future<void> updateMemberStatusAndRole({
    required String societyId,
    required String memberUid,
    required String status,
    required String roleId,
    List<String>? permissions,
  }) async {
    final actorUid = _auth.currentUser?.uid;
    if (actorUid == null) {
      throw StateError('Authentication is required.');
    }

    final memberRef = FirestorePaths.members(_firestore, societyId).doc(memberUid);
    await _firestore.runTransaction((tx) async {
      final snap = await tx.get(memberRef);
      if (!snap.exists) {
        throw StateError('Member not found.');
      }
      final prev = snap.data()!;
      final prevRole = prev['role'] ?? prev['roleId'];
      final prevStatus = prev['membershipStatus'] ?? prev['status'];

      final updates = <String, dynamic>{
        'role': roleId,
        'membershipStatus': status,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (permissions != null) {
        updates['permissions'] = permissions;
      }
      tx.update(memberRef, updates);

      AuditLogHelper.enqueueInTransaction(
        tx,
        _firestore,
        actorUid: actorUid,
        societyId: societyId,
        action: 'member.updated',
        moduleId: 'admin',
        targetEntity: memberRef.path,
        previousValue: {
          'role': prevRole,
          'membershipStatus': prevStatus,
        },
        newValue: {
          'role': roleId,
          'membershipStatus': status,
        },
      );
    });
  }

  Future<void> saveDefaultPolicy({
    required String societyId,
    required Map<String, dynamic> societyDefaultPolicy,
  }) async {
    final actorUid = _auth.currentUser?.uid;
    if (actorUid == null) {
      throw StateError('Authentication is required.');
    }

    final policyRef = FirestorePaths.policySettings(_firestore, societyId);
    await _firestore.runTransaction((tx) async {
      final snap = await tx.get(policyRef);
      final prevDefault = snap.data()?['societyDefault'] as Map<String, dynamic>?;
      final currentVersion = (snap.data()?['version'] as num?)?.toInt() ?? 0;

      tx.set(
        policyRef,
        {
          'societyDefault': societyDefaultPolicy,
          'version': currentVersion + 1,
          'updatedAt': FieldValue.serverTimestamp(),
          'updatedBy': actorUid,
        },
        SetOptions(merge: true),
      );

      AuditLogHelper.enqueueInTransaction(
        tx,
        _firestore,
        actorUid: actorUid,
        societyId: societyId,
        action: 'policy.updated',
        moduleId: 'admin',
        targetEntity: policyRef.path,
        previousValue: prevDefault,
        newValue: societyDefaultPolicy,
      );
    });
  }
}
