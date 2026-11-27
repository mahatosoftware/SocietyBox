import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:societybox/core/authorization/permissions.dart';
import 'package:societybox/core/configuration/subscription_plan.dart';
import 'package:societybox/core/database/firestore_paths.dart';
import 'package:societybox/core/providers/core_providers.dart';
import 'package:societybox/features/auth/providers/auth_providers.dart';
import 'package:societybox/features/module_registry/data/module_registry.dart';
import 'package:societybox/features/module_registry/domain/module_definition.dart';

/// Streams `societies/{societyId}/settings/modules`.
final societyModuleConfigsProvider =
    StreamProvider<Map<String, SocietyModuleConfig>>((ref) {
  final session = ref.watch(activeSessionProvider).value;
  if (session == null || session.activeSocietyId == null) {
    return Stream.value(const {});
  }
  final db = ref.watch(firestoreProvider);
  return FirestorePaths.moduleSettings(db, session.activeSocietyId!)
      .snapshots()
      .map((snap) {
    final data = snap.data() ?? const <String, dynamic>{};
    final modulesMap = data['modules'] as Map<String, dynamic>? ?? data;
    final result = <String, SocietyModuleConfig>{};
    modulesMap.forEach((key, value) {
      if (value is Map<String, dynamic>) {
        result[key] = SocietyModuleConfig.fromMap(key, value);
      }
    });
    return result;
  });
});

/// Streams `users/{uid}/preferences/{societyId}`.
final residentPreferencesProvider = StreamProvider<ResidentPreferences>((ref) {
  final session = ref.watch(activeSessionProvider).value;
  if (session == null || session.activeSocietyId == null) {
    return Stream.value(const ResidentPreferences());
  }
  final db = ref.watch(firestoreProvider);
  return FirestorePaths.userPreferences(
    db,
    session.uid,
    session.activeSocietyId!,
  ).snapshots().map((snap) => ResidentPreferences.fromMap(snap.data()));
});

/// Resolves modules enabled for the society AND permitted for the current user.
final permittedSocietyModulesProvider = Provider<List<ResolvedModule>>((ref) {
  final session = ref.watch(activeSessionProvider).value;
  final configs = ref.watch(societyModuleConfigsProvider).value ?? const {};
  final prefs =
      ref.watch(residentPreferencesProvider).value ?? const ResidentPreferences();
  final evaluator = ref.watch(permissionEvaluatorProvider);

  if (session == null || session.activeSociety == null) {
    return const [];
  }

  final entitlement = SubscriptionEntitlement(
    plan: session.activeSociety!.subscriptionPlan,
  );

  return ModuleRegistry.resolveActiveModules(
    entitlement: entitlement,
    societyConfigs: configs,
    permissions: evaluator,
    residentPrefs: prefs,
  );
});

/// Modules visible on the resident's personal Home dashboard (excludes hidden).
final homeDashboardModulesProvider = Provider<List<ResolvedModule>>((ref) {
  final all = ref.watch(permittedSocietyModulesProvider);
  final visible = all.where((m) => !m.isHiddenByResident).toList();
  visible.sort((a, b) {
    if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
    return a.config.displayOrder.compareTo(b.config.displayOrder);
  });
  return visible;
});

/// Controller for updating personal resident dashboard preferences.
final residentPreferencesControllerProvider =
    Provider<ResidentPreferencesController>((ref) {
  return ResidentPreferencesController(
    firestore: ref.watch(firestoreProvider),
    ref: ref,
  );
});

class ResidentPreferencesController {
  ResidentPreferencesController({
    required this._firestore,
    required this._ref,
  });

  final FirebaseFirestore _firestore;
  final Ref _ref;

  Future<void> togglePin(String moduleId) async {
    final session = _ref.read(activeSessionProvider).value;
    if (session == null || session.activeSocietyId == null) return;
    final current =
        _ref.read(residentPreferencesProvider).value ?? const ResidentPreferences();
    final pinned = List<String>.from(current.pinnedModuleIds);
    if (pinned.contains(moduleId)) {
      pinned.remove(moduleId);
    } else {
      pinned.add(moduleId);
    }
    await _save(session.uid, session.activeSocietyId!, current.copyWith(pinnedModuleIds: pinned));
  }

  Future<void> toggleHide(String moduleId) async {
    final session = _ref.read(activeSessionProvider).value;
    if (session == null || session.activeSocietyId == null) return;
    final current =
        _ref.read(residentPreferencesProvider).value ?? const ResidentPreferences();
    final hidden = List<String>.from(current.hiddenModuleIds);
    if (hidden.contains(moduleId)) {
      hidden.remove(moduleId);
    } else {
      hidden.add(moduleId);
    }
    await _save(session.uid, session.activeSocietyId!, current.copyWith(hiddenModuleIds: hidden));
  }

  Future<void> toggleModuleNotification(String moduleId, bool enabled) async {
    final session = _ref.read(activeSessionProvider).value;
    if (session == null || session.activeSocietyId == null) return;
    final current =
        _ref.read(residentPreferencesProvider).value ?? const ResidentPreferences();
    final notifs = Map<String, bool>.from(current.moduleNotifications);
    notifs[moduleId] = enabled;
    await _save(
      session.uid,
      session.activeSocietyId!,
      current.copyWith(moduleNotifications: notifs),
    );
  }

  Future<void> _save(
    String uid,
    String societyId,
    ResidentPreferences prefs,
  ) async {
    await FirestorePaths.userPreferences(_firestore, uid, societyId)
        .set(prefs.toMap(), SetOptions(merge: true));
  }
}

/// Convenience provider to check if a specific optional module is active.
final isModuleActiveProvider = Provider.family<bool, String>((ref, moduleId) {
  final active = ref.watch(permittedSocietyModulesProvider);
  return active.any((m) => m.definition.moduleId == moduleId);
});

/// Permission evaluator for the current member.
final permissionEvaluatorProvider = Provider<PermissionEvaluator>((ref) {
  final session = ref.watch(activeSessionProvider).value;
  if (session == null) {
    return const PermissionEvaluator(role: SocietyRole.resident);
  }
  return PermissionEvaluator(
    role: session.member?.role ?? SocietyRole.resident,
    customPermissions: session.member?.customPermissions ?? const [],
    isSuperAdmin: session.isSuperAdmin,
  );
});
