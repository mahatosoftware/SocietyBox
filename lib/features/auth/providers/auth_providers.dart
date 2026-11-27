import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:societybox/core/database/firestore_paths.dart';
import 'package:societybox/core/providers/core_providers.dart';
import 'package:societybox/features/auth/domain/user_session.dart';

final authStateProvider = StreamProvider<User?>((ref) {
  if (!ref.watch(isFirebaseReadyProvider)) {
    return Stream.value(null);
  }
  return ref.watch(firebaseAuthProvider).authStateChanges();
});

/// Streams the full multi-tenant UserSession: user doc, active society, and
/// membership record.
final activeSessionProvider = StreamProvider<UserSession?>((ref) {
  if (!ref.watch(isFirebaseReadyProvider)) {
    return Stream.value(null);
  }
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value(null);

  final db = ref.watch(firestoreProvider);
  return FirestorePaths.user(db, user.uid).snapshots().asyncMap((userDoc) async {
    final userData = userDoc.data() ?? const <String, dynamic>{};
    final activeSocietyId = userData['activeSocietyId'] as String?;
    final isSuperAdmin = userData['isSuperAdmin'] as bool? ?? false;
    final displayName =
        userData['displayName'] as String? ?? user.displayName ?? 'Resident';

    SocietyEntity? society;
    SocietyMember? member;

    if (activeSocietyId != null && activeSocietyId.isNotEmpty) {
      final socSnap =
          await FirestorePaths.society(db, activeSocietyId).get();
      if (socSnap.exists) {
        society = SocietyEntity.fromDoc(socSnap);
      }
      final memSnap =
          await FirestorePaths.members(db, activeSocietyId).doc(user.uid).get();
      if (memSnap.exists) {
        member = SocietyMember.fromDoc(activeSocietyId, memSnap);
      }
    }

    return UserSession(
      uid: user.uid,
      email: user.email ?? '',
      displayName: displayName,
      isSuperAdmin: isSuperAdmin,
      activeSocietyId: activeSocietyId,
      activeSociety: society,
      member: member,
    );
  });
});

final authControllerProvider = Provider<AuthController>((ref) {
  return AuthController(
    auth: ref.watch(firebaseAuthProvider),
    firestore: ref.watch(firestoreProvider),
  );
});

class AuthController {
  AuthController({
    required this._auth,
    required this._firestore,
  });

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> signUp({
    required String displayName,
    required String email,
    required String password,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = cred.user!;
    final trimmedName = displayName.trim();
    await user.updateDisplayName(trimmedName);
    await _createUserProfileDoc(
      uid: user.uid,
      email: email.trim(),
      displayName: trimmedName,
    );
  }

  Future<void> signInWithGoogle() async {
    final googleSignIn = GoogleSignIn.instance;
    await googleSignIn.initialize();
    final account = await googleSignIn.authenticate();
    final googleAuth = account.authentication;
    final authz = await account.authorizationClient.authorizationForScopes([
      'email',
      'profile',
    ]);
    final credential = GoogleAuthProvider.credential(
      idToken: googleAuth.idToken,
      accessToken: authz?.accessToken,
    );
    final userCred = await _auth.signInWithCredential(credential);
    final user = userCred.user;
    if (user != null) {
      final userRef = FirestorePaths.user(_firestore, user.uid);
      final existing = await userRef.get();
      if (!existing.exists) {
        final rawName = user.displayName?.trim() ?? '';
        await _createUserProfileDoc(
          uid: user.uid,
          email: user.email ?? '',
          displayName: rawName.isNotEmpty ? rawName : 'Resident',
        );
      }
    }
  }

  Future<void> _createUserProfileDoc({
    required String uid,
    required String email,
    required String displayName,
  }) {
    // `isSuperAdmin` is server-managed and disallowed by Firestore create rules.
    return FirestorePaths.user(_firestore, uid).set({
      'uid': uid,
      'email': email,
      'displayName': displayName,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> signOut() async {
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      // Ignore if GoogleSignIn wasn't initialized for email/password sessions.
    }
    await _auth.signOut();
  }
}
