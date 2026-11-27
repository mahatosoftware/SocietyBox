import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:societybox/core/audit/audit_log_helper.dart';
import 'package:societybox/core/database/firestore_paths.dart';
import 'package:societybox/core/events/domain_event_bus.dart';
import 'package:societybox/core/notifications/notification_queue_service.dart';
import 'package:societybox/features/group_buy/domain/group_buy_entities.dart';

class GroupBuyRepository {
  GroupBuyRepository({
    required this._firestore,
    required this._auth,
    required this._eventBus,
    required this._notificationQueue,
  });

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final DomainEventBus _eventBus;
  final NotificationQueueService _notificationQueue;

  Stream<List<PurchaseCampaign>> watchCampaigns(String societyId) {
    return FirestorePaths.purchaseCampaigns(_firestore, societyId)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map((snap) => snap.docs.map(PurchaseCampaign.fromDoc).toList());
  }

  Stream<List<VendorQuotation>> watchQuotations(
    String societyId,
    String campaignId,
  ) {
    return FirestorePaths.vendorQuotations(_firestore, societyId)
        .where('campaignId', isEqualTo: campaignId)
        .snapshots()
        .map((snap) => snap.docs.map(VendorQuotation.fromDoc).toList());
  }

  Stream<List<PurchaseParticipant>> watchParticipants(
    String societyId,
    String campaignId,
  ) {
    return FirestorePaths.purchaseParticipants(_firestore, societyId)
        .where('campaignId', isEqualTo: campaignId)
        .snapshots()
        .map((snap) => snap.docs.map(PurchaseParticipant.fromDoc).toList());
  }

  Stream<Map<String, String>> watchInterests(
    String societyId,
    String campaignId,
  ) {
    return FirestorePaths.purchaseCampaigns(_firestore, societyId)
        .doc(campaignId)
        .collection('interests')
        .snapshots()
        .map((snap) => {
              for (final doc in snap.docs)
                doc.id: doc.data()['response'] as String? ?? 'interested',
            });
  }

  Future<String> createCampaign({
    required String societyId,
    required String organizerUid,
    required String title,
    required String description,
    required String category,
    required double estimatedBudget,
    required int minParticipants,
    required int maxParticipants,
    required CostAllocationModel allocationModel,
    String? payeeUid,
    String? payeeName,
    String? payeePaymentDetails,
  }) async {
    final doc = FirestorePaths.purchaseCampaigns(_firestore, societyId).doc();
    final trimmedPayeeUid = payeeUid?.trim() ?? '';
    final trimmedPayeeName = payeeName?.trim() ?? '';
    final trimmedDetails = payeePaymentDetails?.trim() ?? '';
    await doc.set({
      'title': title.trim(),
      'description': description.trim(),
      'category': category.trim(),
      'estimatedBudget': estimatedBudget,
      'minParticipants': minParticipants,
      'maxParticipants': maxParticipants,
      'status': 'interest',
      'organizerUid': organizerUid,
      'allocationModel': allocationModel.id,
      'votingPolicy': 'simple_majority',
      if (trimmedPayeeUid.isNotEmpty) 'payeeUid': trimmedPayeeUid,
      if (trimmedPayeeName.isNotEmpty) 'payeeName': trimmedPayeeName,
      if (trimmedDetails.isNotEmpty) 'payeePaymentDetails': trimmedDetails,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return doc.id;
  }

  /// Sets or updates the designated "Whom to Pay" person for a campaign.
  Future<void> setCampaignPayee({
    required String societyId,
    required String campaignId,
    required String payeeUid,
    required String payeeName,
    String? payeePaymentDetails,
  }) async {
    final actorUid = _auth.currentUser?.uid;
    if (actorUid == null) {
      throw StateError('Authentication is required.');
    }
    final campaignRef =
        FirestorePaths.purchaseCampaigns(_firestore, societyId).doc(campaignId);
    final trimmedDetails = payeePaymentDetails?.trim() ?? '';
    await campaignRef.update({
      'payeeUid': payeeUid.trim(),
      'payeeName': payeeName.trim(),
      'payeePaymentDetails': trimmedDetails,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Marks a participant's payment as verified (`paid`) by the designated payee.
  Future<void> verifyParticipantPayment({
    required String societyId,
    required String campaignId,
    required PurchaseParticipant participant,
  }) async {
    final actorUid = _auth.currentUser?.uid;
    if (actorUid == null) {
      throw StateError('Authentication is required.');
    }

    final campaignRef =
        FirestorePaths.purchaseCampaigns(_firestore, societyId).doc(campaignId);
    final partRef = FirestorePaths.purchaseParticipants(_firestore, societyId)
        .doc(participant.id);

    await _firestore.runTransaction((tx) async {
      final campaignSnap = await tx.get(campaignRef);
      if (!campaignSnap.exists) {
        throw StateError('Campaign not found.');
      }
      final cData = campaignSnap.data() ?? const <String, dynamic>{};
      if (cData['payeeUid'] != actorUid) {
        throw StateError('Only the designated payee can verify payments.');
      }

      final partSnap = await tx.get(partRef);
      if (!partSnap.exists) {
        throw StateError('Participant record not found.');
      }
      final pData = partSnap.data() ?? const <String, dynamic>{};
      if (pData['paymentStatus'] == 'paid') {
        return;
      }

      tx.update(partRef, {
        'paidAmount': participant.allocatedAmount,
        'paymentStatus': 'paid',
        'verifiedByUid': actorUid,
        'verifiedAt': FieldValue.serverTimestamp(),
      });

      AuditLogHelper.enqueueInTransaction(
        tx,
        _firestore,
        actorUid: actorUid,
        societyId: societyId,
        action: 'payment.verified',
        moduleId: 'group_buy',
        targetEntity: partRef.path,
        previousValue: {'paymentStatus': pData['paymentStatus']},
        newValue: {
          'paymentStatus': 'paid',
          'paidAmount': participant.allocatedAmount,
          'verifiedByUid': actorUid,
        },
      );

      _notificationQueue.enqueueInTransaction(
        tx,
        societyId: societyId,
        eventType: NotificationEventTypes.groupBuyUpdate,
        title: 'Payment verified',
        body:
            'Payment of ₹${participant.allocatedAmount.toStringAsFixed(2)} for ${cData['title'] ?? 'Campaign'} has been verified.',
        createdByUid: actorUid,
        data: {
          'campaignId': campaignId,
          'participantUid': participant.uid,
        },
      );
    });
  }

  Future<void> submitInterest({
    required String societyId,
    required String campaignId,
    required String uid,
    required String response, // interested | maybe | not_interested
    required int quantity,
    String? comment,
  }) async {
    await FirestorePaths.purchaseCampaigns(_firestore, societyId)
        .doc(campaignId)
        .collection('interests')
        .doc(uid)
        .set({
      'uid': uid,
      'response': response,
      'quantity': quantity,
      'comment': comment ?? '',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> confirmParticipation({
    required String societyId,
    required String campaignId,
    required int units,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Authentication is required.');
    }
    final clampedUnits = units < 1 ? 1 : units;
    final memberRef = FirestorePaths.members(_firestore, societyId).doc(user.uid);
    final partRef = FirestorePaths.purchaseParticipants(_firestore, societyId)
        .doc('${campaignId}_${user.uid}');

    await _firestore.runTransaction((tx) async {
      final memberSnap = await tx.get(memberRef);
      final mData = memberSnap.data() ?? const <String, dynamic>{};
      final status = mData['membershipStatus'] ?? mData['status'];
      if (!memberSnap.exists || status != 'active') {
        throw StateError('Active society membership is required.');
      }

      tx.set(partRef, {
        'campaignId': campaignId,
        'uid': user.uid,
        'displayName': mData['displayName'] as String? ?? 'Resident',
        'flatNumber': mData['flatNumber'] as String? ?? '',
        'units': clampedUnits,
        'weight': 1,
        'allocatedAmount': 0,
        'paidAmount': 0,
        'paymentStatus': 'pending',
        'confirmedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> addVendorQuotation({
    required String societyId,
    required String campaignId,
    required String vendorName,
    required double baseTotal,
    required double gstAmount,
    required double deliveryCharge,
    required double discount,
    required String warranty,
    required int deliveryDays,
  }) async {
    await FirestorePaths.vendorQuotations(_firestore, societyId).add({
      'campaignId': campaignId,
      'vendorName': vendorName.trim(),
      'baseTotal': baseTotal,
      'gstAmount': gstAmount,
      'deliveryCharge': deliveryCharge,
      'discount': discount,
      'warranty': warranty.trim(),
      'deliveryDays': deliveryDays,
      'isSelected': false,
      'voteCount': 0,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> castVendorVote({
    required String societyId,
    required String campaignId,
    required String quotationId,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Authentication is required.');
    }

    final voteRef = FirestorePaths.purchaseCampaigns(_firestore, societyId)
        .doc(campaignId)
        .collection('votes')
        .doc(user.uid);
    final quoteRef =
        FirestorePaths.vendorQuotations(_firestore, societyId).doc(quotationId);

    await _firestore.runTransaction((tx) async {
      final existingVote = await tx.get(voteRef);
      if (existingVote.exists) {
        throw StateError('You have already voted in this campaign.');
      }
      final quoteSnap = await tx.get(quoteRef);
      if (!quoteSnap.exists) {
        throw StateError('Quotation not found.');
      }
      final currentVotes = (quoteSnap.data()?['voteCount'] as num?)?.toInt() ?? 0;

      tx.set(voteRef, {
        'uid': user.uid,
        'quotationId': quotationId,
        'votedAt': FieldValue.serverTimestamp(),
      });
      tx.update(quoteRef, {
        'voteCount': currentVotes + 1,
      });
    });
  }

  /// Atomically finalizes a group-buy campaign from authoritative quotation
  /// totals, splits the cost in paise across confirmed participants, and
  /// queues contribution/group-buy notifications.
  Future<void> finalizeCampaign({
    required String societyId,
    required String campaignId,
    required String quotationId,
  }) async {
    final actorUid = _auth.currentUser?.uid;
    if (actorUid == null) {
      throw StateError('Authentication is required.');
    }

    final campaignRef =
        FirestorePaths.purchaseCampaigns(_firestore, societyId).doc(campaignId);
    final quoteRef =
        FirestorePaths.vendorQuotations(_firestore, societyId).doc(quotationId);
    final participantsSnap =
        await FirestorePaths.purchaseParticipants(_firestore, societyId)
            .where('campaignId', isEqualTo: campaignId)
            .get();

    if (participantsSnap.docs.isEmpty) {
      throw StateError('No confirmed participants to split cost.');
    }

    await _firestore.runTransaction((tx) async {
      final campaignSnap = await tx.get(campaignRef);
      if (!campaignSnap.exists) {
        throw StateError('Campaign not found.');
      }
      final cData = campaignSnap.data()!;
      if (cData['status'] == 'finalized' || cData['status'] == 'completed') {
        throw StateError('Campaign has already been finalized.');
      }

      final quoteSnap = await tx.get(quoteRef);
      if (!quoteSnap.exists) {
        throw StateError('Quotation not found.');
      }
      final qData = quoteSnap.data()!;
      final netTotal = ((qData['baseTotal'] as num?)?.toDouble() ?? 0) +
          ((qData['gstAmount'] as num?)?.toDouble() ?? 0) +
          ((qData['deliveryCharge'] as num?)?.toDouble() ?? 0) -
          ((qData['discount'] as num?)?.toDouble() ?? 0);

      final count = participantsSnap.docs.length;
      final totalPaise = (netTotal * 100).round();
      final basePaise = totalPaise ~/ count;
      var remainder = totalPaise - basePaise * count;

      for (final pDoc in participantsSnap.docs) {
        final extra = remainder > 0 ? 1 : 0;
        if (remainder > 0) remainder--;
        final allocated = (basePaise + extra) / 100.0;
        tx.update(pDoc.reference, {
          'allocatedAmount': allocated,
          'paymentStatus': 'due',
        });
      }

      tx.update(quoteRef, {'isSelected': true});
      tx.update(campaignRef, {
        'status': 'finalized',
        'selectedQuotationId': quotationId,
        'finalizedNetTotal': netTotal,
        'finalizedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      AuditLogHelper.enqueueInTransaction(
        tx,
        _firestore,
        actorUid: actorUid,
        societyId: societyId,
        action: 'group_buy.finalized',
        moduleId: 'group_buy',
        targetEntity: campaignRef.path,
        previousValue: {'status': cData['status']},
        newValue: {
          'status': 'finalized',
          'quotationId': quotationId,
          'netTotal': netTotal,
        },
      );

      _notificationQueue.enqueueInTransaction(
        tx,
        societyId: societyId,
        eventType: NotificationEventTypes.contributionRequest,
        title: 'Group buy finalized: ${cData['title'] ?? 'Campaign'}',
        body: 'Vendor selected. Please review your allocated contribution.',
        createdByUid: actorUid,
        data: {'campaignId': campaignId, 'quotationId': quotationId},
      );
    });
  }

  Future<void> completeCampaign({
    required String societyId,
    required PurchaseCampaign campaign,
    required double actualAmount,
  }) async {
    final actorUid = _auth.currentUser?.uid;
    if (actorUid == null) {
      throw StateError('Authentication is required.');
    }

    final participantsSnap =
        await FirestorePaths.purchaseParticipants(_firestore, societyId)
            .where('campaignId', isEqualTo: campaign.id)
            .get();
    if (participantsSnap.docs.isEmpty) {
      throw StateError('No confirmed participants found.');
    }
    final unverifiedCount = participantsSnap.docs.where((doc) {
      final data = doc.data();
      final allocated = (data['allocatedAmount'] as num?)?.toDouble() ?? 0;
      final status = data['paymentStatus'] as String? ?? 'pending';
      return allocated > 0 && status != 'paid';
    }).length;
    if (unverifiedCount > 0) {
      throw StateError(
        'All participant payments must be verified before completing the campaign ($unverifiedCount remaining).',
      );
    }

    final campaignRef = FirestorePaths.purchaseCampaigns(_firestore, societyId)
        .doc(campaign.id);
    final poRef = FirestorePaths.purchaseOrders(_firestore, societyId).doc();

    await _firestore.runTransaction((tx) async {
      final campaignSnap = await tx.get(campaignRef);
      if (!campaignSnap.exists) {
        throw StateError('Campaign not found.');
      }

      tx.set(poRef, {
        'campaignId': campaign.id,
        'actualAmount': actualAmount,
        'completedByUid': actorUid,
        'completedAt': FieldValue.serverTimestamp(),
      });
      tx.update(campaignRef, {
        'status': 'completed',
        'actualAmount': actualAmount,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      AuditLogHelper.enqueueInTransaction(
        tx,
        _firestore,
        actorUid: actorUid,
        societyId: societyId,
        action: 'group_buy.completed',
        moduleId: 'group_buy',
        targetEntity: poRef.path,
        previousValue: {'status': campaignSnap.data()?['status']},
        newValue: {'status': 'completed', 'actualAmount': actualAmount},
      );

      _notificationQueue.enqueueInTransaction(
        tx,
        societyId: societyId,
        eventType: NotificationEventTypes.groupBuyUpdate,
        title: 'Group buy completed: ${campaign.title}',
        body: 'Purchase order recorded.',
        createdByUid: actorUid,
        data: {'campaignId': campaign.id, 'purchaseOrderId': poRef.id},
      );
    });

    _eventBus.publish(
      PurchaseCompletedEvent(
        societyId: societyId,
        occurredAt: DateTime.now(),
        campaignId: campaign.id,
        purchaseOrderId: poRef.id,
        title: campaign.title,
        actualAmount: actualAmount,
        items: [
          PurchasedAssetItem(
            name: campaign.title,
            quantity: 1,
            unitCost: actualAmount,
          ),
        ],
      ),
    );
  }
}
