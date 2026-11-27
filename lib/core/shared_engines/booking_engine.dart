import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:societybox/core/database/firestore_paths.dart';
import 'package:societybox/core/notifications/notification_queue_service.dart';

class BookingRecord extends Equatable {
  const BookingRecord({
    required this.id,
    required this.resourceId,
    required this.resourceTitle,
    required this.moduleId,
    required this.memberId,
    required this.memberName,
    required this.startTime,
    required this.endTime,
    required this.status,
    this.notes,
  });

  final String id;
  final String resourceId;
  final String resourceTitle;
  final String moduleId;
  final String memberId;
  final String memberName;
  final DateTime startTime;
  final DateTime endTime;
  final String status; // pending | confirmed | checked_in | cancelled | no_show
  final String? notes;

  factory BookingRecord.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const <String, dynamic>{};
    return BookingRecord(
      id: doc.id,
      resourceId: d['resourceId'] as String? ?? '',
      resourceTitle: d['resourceTitle'] as String? ?? '',
      moduleId: d['moduleId'] as String? ?? '',
      memberId: d['memberId'] as String? ?? '',
      memberName: d['memberName'] as String? ?? '',
      startTime: (d['startTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
      endTime: (d['endTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
      status: d['status'] as String? ?? 'pending',
      notes: d['notes'] as String?,
    );
  }

  @override
  List<Object?> get props =>
      [id, resourceId, memberId, startTime, endTime, status];
}

abstract class BookingRepository {
  Stream<List<BookingRecord>> watchMemberBookings({
    required String societyId,
    required String memberId,
    String? moduleId,
  });

  Stream<List<BookingRecord>> watchModuleBookings({
    required String societyId,
    required String moduleId,
  });

  Future<String> createBooking({
    required String societyId,
    required String moduleId,
    required String resourceId,
    required DateTime startTime,
    required DateTime endTime,
    String? notes,
    bool requiresConfirmation = false,
  });

  Future<String> blockMaintenanceSlot({
    required String societyId,
    required String moduleId,
    required String resourceId,
    required DateTime startTime,
    required DateTime endTime,
    String? notes,
  });

  Future<void> updateBookingStatus({
    required String societyId,
    required String bookingId,
    required String status,
  });
}

/// Atomic Firestore transaction-based Booking Engine using deterministic
/// 30-minute slot lock documents (`bookingSlotLocks/{resourceId}_{bucket}`)
/// to prevent duplicate and overlapping reservations without Cloud Functions.
class FirebaseBookingRepository implements BookingRepository {
  FirebaseBookingRepository({
    required this._firestore,
    required this._auth,
    required this._notificationQueue,
  });

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final NotificationQueueService _notificationQueue;

  static const int _bucketMinutes = 30;
  static const int _bucketMs = _bucketMinutes * 60 * 1000;
  static const int _maxBucketsPerBooking = 24; // 12 hours max

  /// Computes deterministic 30-minute UTC bucket IDs covering `[start, end)`.
  static List<String> computeSlotLockIds(
    String resourceId,
    DateTime startTime,
    DateTime endTime,
  ) {
    final startMs = startTime.toUtc().millisecondsSinceEpoch;
    final endMs = endTime.toUtc().millisecondsSinceEpoch;
    if (endMs <= startMs) {
      throw ArgumentError('Booking endTime must be after startTime.');
    }
    final firstBucket = startMs ~/ _bucketMs;
    final lastBucket = (endMs - 1) ~/ _bucketMs;
    final count = lastBucket - firstBucket + 1;
    if (count > _maxBucketsPerBooking) {
      throw ArgumentError(
        'Booking duration cannot exceed ${_maxBucketsPerBooking * _bucketMinutes ~/ 60} hours.',
      );
    }
    return [
      for (int b = firstBucket; b <= lastBucket; b++) '${resourceId}_$b',
    ];
  }

  /// Deterministic booking ID for a resource + exact time window.
  static String deterministicBookingId(
    String resourceId,
    DateTime startTime,
    DateTime endTime,
  ) =>
      '${resourceId}_${startTime.toUtc().millisecondsSinceEpoch}_${endTime.toUtc().millisecondsSinceEpoch}';

  @override
  Stream<List<BookingRecord>> watchMemberBookings({
    required String societyId,
    required String memberId,
    String? moduleId,
  }) {
    Query<Map<String, dynamic>> query = FirestorePaths.bookings(
      _firestore,
      societyId,
    ).where('memberId', isEqualTo: memberId);
    if (moduleId != null) {
      query = query.where('moduleId', isEqualTo: moduleId);
    }
    return query
        .orderBy('startTime', descending: true)
        .limit(50)
        .snapshots()
        .map((snap) => snap.docs.map(BookingRecord.fromDoc).toList());
  }

  @override
  Stream<List<BookingRecord>> watchModuleBookings({
    required String societyId,
    required String moduleId,
  }) {
    return FirestorePaths.bookings(_firestore, societyId)
        .where('moduleId', isEqualTo: moduleId)
        .orderBy('startTime', descending: true)
        .limit(50)
        .snapshots()
        .map((snap) => snap.docs.map(BookingRecord.fromDoc).toList());
  }

  @override
  Future<String> createBooking({
    required String societyId,
    required String moduleId,
    required String resourceId,
    required DateTime startTime,
    required DateTime endTime,
    String? notes,
    bool requiresConfirmation = false,
  }) =>
      _createSlotRecord(
        societyId: societyId,
        moduleId: moduleId,
        resourceId: resourceId,
        startTime: startTime,
        endTime: endTime,
        status: requiresConfirmation ? 'pending' : 'confirmed',
        notes: notes,
      );

  @override
  Future<String> blockMaintenanceSlot({
    required String societyId,
    required String moduleId,
    required String resourceId,
    required DateTime startTime,
    required DateTime endTime,
    String? notes,
  }) =>
      _createSlotRecord(
        societyId: societyId,
        moduleId: moduleId,
        resourceId: resourceId,
        startTime: startTime,
        endTime: endTime,
        status: 'maintenance',
        notes: notes ?? 'Blocked for maintenance',
      );

  Future<String> _createSlotRecord({
    required String societyId,
    required String moduleId,
    required String resourceId,
    required DateTime startTime,
    required DateTime endTime,
    required String status,
    String? notes,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Authentication is required to create a booking.');
    }

    final lockIds = computeSlotLockIds(resourceId, startTime, endTime);
    final bookingId = deterministicBookingId(resourceId, startTime, endTime);
    final memberRef = FirestorePaths.members(_firestore, societyId).doc(user.uid);
    final resourceRef =
        FirestorePaths.resources(_firestore, societyId).doc(resourceId);
    final bookingRef =
        FirestorePaths.bookings(_firestore, societyId).doc(bookingId);
    final lockRefs = lockIds
        .map((id) => FirestorePaths.bookingSlotLocks(_firestore, societyId).doc(id))
        .toList();

    return _firestore.runTransaction((tx) async {
      final memberSnap = await tx.get(memberRef);
      final memberData = memberSnap.data();
      final memberStatus =
          memberData?['membershipStatus'] ?? memberData?['status'];
      if (!memberSnap.exists || memberStatus != 'active') {
        throw StateError('Active society membership is required.');
      }

      final resourceSnap = await tx.get(resourceRef);
      if (!resourceSnap.exists) {
        throw StateError('Resource not found.');
      }

      for (final lockRef in lockRefs) {
        final lockSnap = await tx.get(lockRef);
        if (lockSnap.exists) {
          throw StateError('Selected slot overlaps with an existing booking.');
        }
      }

      final resourceTitle = resourceSnap.data()?['title'] as String? ?? '';
      final memberName = memberData?['displayName'] as String? ?? 'Resident';

      tx.set(bookingRef, {
        'resourceId': resourceId,
        'resourceTitle': resourceTitle,
        'moduleId': moduleId,
        'memberId': user.uid,
        'memberName': memberName,
        'startTime': Timestamp.fromDate(startTime.toUtc()),
        'endTime': Timestamp.fromDate(endTime.toUtc()),
        'status': status,
        'slotLockIds': lockIds,
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });

      for (final lockRef in lockRefs) {
        tx.set(lockRef, {
          'bookingId': bookingId,
          'resourceId': resourceId,
          'memberId': user.uid,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      if (status == 'confirmed') {
        _notificationQueue.enqueueInTransaction(
          tx,
          societyId: societyId,
          eventType: NotificationEventTypes.bookingConfirmed,
          title: 'Booking confirmed',
          body: '$resourceTitle has been booked.',
          createdByUid: user.uid,
          targetUid: user.uid,
          data: {'bookingId': bookingId, 'resourceId': resourceId},
        );
      } else if (status == 'pending') {
        _notificationQueue.enqueueInTransaction(
          tx,
          societyId: societyId,
          eventType: NotificationEventTypes.bookingConfirmed,
          title: 'Booking pending confirmation',
          body: '$resourceTitle booking request awaiting admin confirmation.',
          createdByUid: user.uid,
          targetTopic: 'society_${societyId}_admins',
          data: {'bookingId': bookingId, 'resourceId': resourceId},
        );
      }

      return bookingId;
    });
  }

  @override
  Future<void> updateBookingStatus({
    required String societyId,
    required String bookingId,
    required String status,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Authentication is required.');
    }

    final bookingRef =
        FirestorePaths.bookings(_firestore, societyId).doc(bookingId);

    await _firestore.runTransaction((tx) async {
      final snap = await tx.get(bookingRef);
      if (!snap.exists) {
        throw StateError('Booking not found.');
      }
      final bData = snap.data()!;
      tx.update(bookingRef, {
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (status == 'confirmed') {
        _notificationQueue.enqueueInTransaction(
          tx,
          societyId: societyId,
          eventType: NotificationEventTypes.bookingConfirmed,
          title: 'Booking confirmed',
          body: '${bData['resourceTitle'] ?? 'Booking'} has been confirmed.',
          createdByUid: user.uid,
          targetUid: bData['memberId'] as String?,
          data: {'bookingId': bookingId},
        );
      } else if (status == 'cancelled') {
        final lockIds = (bData['slotLockIds'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const <String>[];
        for (final id in lockIds) {
          tx.delete(
            FirestorePaths.bookingSlotLocks(_firestore, societyId).doc(id),
          );
        }

        _notificationQueue.enqueueInTransaction(
          tx,
          societyId: societyId,
          eventType: NotificationEventTypes.bookingCancelled,
          title: 'Booking cancelled',
          body: '${bData['resourceTitle'] ?? 'Booking'} was cancelled.',
          createdByUid: user.uid,
          targetUid: bData['memberId'] as String?,
          data: {'bookingId': bookingId},
        );
      }
    });
  }
}
