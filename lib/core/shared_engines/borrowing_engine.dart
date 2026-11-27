import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:societybox/core/database/firestore_paths.dart';
import 'package:uuid/uuid.dart';

class BorrowingRecord extends Equatable {
  const BorrowingRecord({
    required this.id,
    required this.resourceId,
    required this.resourceTitle,
    required this.moduleId,
    required this.memberId,
    required this.memberName,
    required this.status,
    required this.issuedAt,
    required this.dueAt,
    this.returnedAt,
    this.renewalCount = 0,
    this.conditionOnIssue = 'good',
    this.conditionOnReturn,
    this.lateFee = 0,
  });

  final String id;
  final String resourceId;
  final String resourceTitle;
  final String moduleId;
  final String memberId;
  final String memberName;
  final String status; // reserved | issued | returned | overdue | waiting
  final DateTime issuedAt;
  final DateTime dueAt;
  final DateTime? returnedAt;
  final int renewalCount;
  final String conditionOnIssue;
  final String? conditionOnReturn;
  final double lateFee;

  factory BorrowingRecord.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const <String, dynamic>{};
    return BorrowingRecord(
      id: doc.id,
      resourceId: d['resourceId'] as String? ?? '',
      resourceTitle: d['resourceTitle'] as String? ?? '',
      moduleId: d['moduleId'] as String? ?? '',
      memberId: d['memberId'] as String? ?? '',
      memberName: d['memberName'] as String? ?? '',
      status: d['status'] as String? ?? 'reserved',
      issuedAt: (d['issuedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      dueAt: (d['dueAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      returnedAt: (d['returnedAt'] as Timestamp?)?.toDate(),
      renewalCount: (d['renewalCount'] as num?)?.toInt() ?? 0,
      conditionOnIssue: d['conditionOnIssue'] as String? ?? 'good',
      conditionOnReturn: d['conditionOnReturn'] as String?,
      lateFee: (d['lateFee'] as num?)?.toDouble() ?? 0,
    );
  }

  @override
  List<Object?> get props =>
      [id, resourceId, memberId, status, dueAt, renewalCount];
}

abstract class BorrowingRepository {
  Stream<List<BorrowingRecord>> watchMemberBorrowings({
    required String societyId,
    required String memberId,
    String? moduleId,
  });

  Stream<List<BorrowingRecord>> watchModuleBorrowings({
    required String societyId,
    required String moduleId,
  });

  Future<String> requestOrIssueBorrowing({
    required String societyId,
    required String moduleId,
    required String resourceId,
    required int durationDays,
    String conditionOnIssue = 'good',
  });

  Future<void> returnBorrowing({
    required String societyId,
    required String borrowingId,
    required String conditionOnReturn,
  });

  Future<void> renewBorrowing({
    required String societyId,
    required String borrowingId,
  });
}

/// Atomic Firestore transaction-based Borrowing Engine (no Cloud Functions).
class FirebaseBorrowingRepository implements BorrowingRepository {
  FirebaseBorrowingRepository({
    required this._firestore,
    required this._auth,
  });

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  static const _uuid = Uuid();

  static String activeLockId(String resourceId, String memberId) =>
      '${resourceId}_$memberId';

  @override
  Stream<List<BorrowingRecord>> watchMemberBorrowings({
    required String societyId,
    required String memberId,
    String? moduleId,
  }) {
    Query<Map<String, dynamic>> query = FirestorePaths.borrowings(
      _firestore,
      societyId,
    ).where('memberId', isEqualTo: memberId);
    if (moduleId != null) {
      query = query.where('moduleId', isEqualTo: moduleId);
    }
    return query
        .orderBy('dueAt', descending: false)
        .limit(50)
        .snapshots()
        .map((snap) => snap.docs.map(BorrowingRecord.fromDoc).toList());
  }

  @override
  Stream<List<BorrowingRecord>> watchModuleBorrowings({
    required String societyId,
    required String moduleId,
  }) {
    return FirestorePaths.borrowings(_firestore, societyId)
        .where('moduleId', isEqualTo: moduleId)
        .orderBy('dueAt', descending: false)
        .limit(50)
        .snapshots()
        .map((snap) => snap.docs.map(BorrowingRecord.fromDoc).toList());
  }

  @override
  Future<String> requestOrIssueBorrowing({
    required String societyId,
    required String moduleId,
    required String resourceId,
    required int durationDays,
    String conditionOnIssue = 'good',
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Authentication is required to borrow resources.');
    }

    final clampedDays = durationDays.clamp(1, 30);
    final idempotencyKey = _uuid.v4();
    final memberRef = FirestorePaths.members(_firestore, societyId).doc(user.uid);
    final resourceRef =
        FirestorePaths.resources(_firestore, societyId).doc(resourceId);
    final lockRef = FirestorePaths.activeBorrowingLocks(_firestore, societyId)
        .doc(activeLockId(resourceId, user.uid));
    final borrowingRef = FirestorePaths.borrowings(_firestore, societyId).doc();

    return _firestore.runTransaction((tx) async {
      final memberSnap = await tx.get(memberRef);
      final memberData = memberSnap.data();
      final memberStatus = memberData?['membershipStatus'] ?? memberData?['status'];
      if (!memberSnap.exists || memberStatus != 'active') {
        throw StateError('Active society membership is required.');
      }

      // Deterministic lock doc prevents duplicate active borrowing of same item.
      final lockSnap = await tx.get(lockRef);
      if (lockSnap.exists) {
        throw StateError('You already have an active borrowing for this item.');
      }

      final resSnap = await tx.get(resourceRef);
      if (!resSnap.exists) {
        throw StateError('Resource not found.');
      }
      final resData = resSnap.data()!;
      final available = (resData['availableQuantity'] as num?)?.toInt() ?? 0;
      if (available <= 0) {
        throw StateError('Resource is currently unavailable.');
      }

      final now = DateTime.now().toUtc();
      final due = now.add(Duration(days: clampedDays));
      final memberName = memberData?['displayName'] as String? ?? 'Resident';

      tx.update(resourceRef, {
        'availableQuantity': available - 1,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      tx.set(borrowingRef, {
        'resourceId': resourceId,
        'resourceTitle': resData['title'] as String? ?? '',
        'moduleId': moduleId,
        'memberId': user.uid,
        'memberName': memberName,
        'status': 'issued',
        'issuedAt': Timestamp.fromDate(now),
        'dueAt': Timestamp.fromDate(due),
        'renewalCount': 0,
        'conditionOnIssue': conditionOnIssue,
        'lateFee': 0,
        'idempotencyKey': idempotencyKey,
      });
      tx.set(lockRef, {
        'borrowingId': borrowingRef.id,
        'resourceId': resourceId,
        'memberId': user.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });

      return borrowingRef.id;
    });
  }

  @override
  Future<void> returnBorrowing({
    required String societyId,
    required String borrowingId,
    required String conditionOnReturn,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Authentication is required.');
    }

    final borrowingRef =
        FirestorePaths.borrowings(_firestore, societyId).doc(borrowingId);

    await _firestore.runTransaction((tx) async {
      final bSnap = await tx.get(borrowingRef);
      if (!bSnap.exists) {
        throw StateError('Borrowing record not found.');
      }
      final bData = bSnap.data()!;
      if (bData['status'] == 'returned') return;

      final resourceId = bData['resourceId'] as String? ?? '';
      final memberId = bData['memberId'] as String? ?? '';
      final resourceRef =
          FirestorePaths.resources(_firestore, societyId).doc(resourceId);
      final lockRef = FirestorePaths.activeBorrowingLocks(_firestore, societyId)
          .doc(activeLockId(resourceId, memberId));

      final rSnap = await tx.get(resourceRef);
      if (rSnap.exists) {
        final rData = rSnap.data()!;
        final avail = (rData['availableQuantity'] as num?)?.toInt() ?? 0;
        final total = (rData['totalQuantity'] as num?)?.toInt() ?? avail + 1;
        final nextAvail = (avail + 1).clamp(0, total);
        tx.update(resourceRef, {
          'availableQuantity': nextAvail,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      tx.update(borrowingRef, {
        'status': 'returned',
        'returnedAt': FieldValue.serverTimestamp(),
        'conditionOnReturn': conditionOnReturn,
      });
      tx.delete(lockRef);
    });
  }

  @override
  Future<void> renewBorrowing({
    required String societyId,
    required String borrowingId,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Authentication is required.');
    }

    final borrowingRef =
        FirestorePaths.borrowings(_firestore, societyId).doc(borrowingId);

    await _firestore.runTransaction((tx) async {
      final snap = await tx.get(borrowingRef);
      if (!snap.exists) {
        throw StateError('Borrowing record not found.');
      }
      final bData = snap.data()!;
      if (bData['status'] != 'issued') {
        throw StateError('Only issued borrowings can be renewed.');
      }
      final currentRenewals = (bData['renewalCount'] as num?)?.toInt() ?? 0;
      if (currentRenewals >= 2) {
        throw StateError('Maximum renewals reached.');
      }
      final currentDue = (bData['dueAt'] as Timestamp).toDate();
      final nextDue = currentDue.add(const Duration(days: 7));
      tx.update(borrowingRef, {
        'dueAt': Timestamp.fromDate(nextDue),
        'renewalCount': currentRenewals + 1,
      });
    });
  }
}
