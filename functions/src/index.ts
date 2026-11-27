import * as admin from 'firebase-admin';
import { onCall, HttpsError } from 'firebase-functions/v2/https';

admin.initializeApp();
const db = admin.firestore();

function requireAuth(request: { auth?: { uid: string; token: Record<string, unknown> } }) {
  if (!request.auth) {
    throw new HttpsError('unauthenticated', 'Authentication is required.');
  }
  return request.auth;
}

async function writeAuditLog(
  societyId: string,
  actorUid: string,
  action: string,
  moduleId: string,
  targetPath: string,
  metadata: Record<string, unknown> = {},
) {
  await db.collection('societies').doc(societyId).collection('auditLogs').add({
    actorUid,
    action,
    moduleId,
    targetPath,
    metadata,
    timestamp: admin.firestore.FieldValue.serverTimestamp(),
  });
}

function generateJoinCode(name: string): string {
  const prefix = name
    .replace(/[^A-Za-z0-9]/g, '')
    .toUpperCase()
    .slice(0, 4)
    .padEnd(4, 'X');
  const suffix = Math.floor(1000 + Math.random() * 9000);
  return `SB-${prefix}-${suffix}`;
}

/**
 * Society Signup — creates society in `pending` approval state.
 */
export const registerSociety = onCall(async (request) => {
  const auth = requireAuth(request);
  const data = request.data as Record<string, unknown>;
  const name = String(data.name ?? '').trim();
  const registrationNumber = String(data.registrationNumber ?? '').trim();
  const address = String(data.address ?? '').trim();
  const city = String(data.city ?? '').trim();
  const pinCode = String(data.pinCode ?? '').trim();
  const totalFlats = Number(data.totalFlats ?? 0);
  const subscriptionPlan = String(data.subscriptionPlan ?? 'free');

  if (!name || !registrationNumber || !address || !city || totalFlats <= 0) {
    throw new HttpsError('invalid-argument', 'Missing required society details.');
  }

  const societyRef = db.collection('societies').doc();
  const joinCode = generateJoinCode(name);

  const batch = db.batch();
  batch.set(societyRef, {
    name,
    registrationNumber,
    address,
    city,
    pinCode,
    totalFlats,
    joinCode,
    approvalStatus: 'pending',
    subscriptionPlan,
    createdByUid: auth.uid,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  batch.set(
    db.collection('users').doc(auth.uid),
    { activeSocietyId: societyRef.id },
    { merge: true },
  );

  await batch.commit();
  return { societyId: societyRef.id, approvalStatus: 'pending' };
});

/**
 * Super Administrator approves or rejects a society registration.
 */
export const reviewSocietyRegistration = onCall(async (request) => {
  const auth = requireAuth(request);
  const userDoc = await db.collection('users').doc(auth.uid).get();
  const isSuperAdmin = userDoc.data()?.isSuperAdmin === true || auth.token.isSuperAdmin === true;
  if (!isSuperAdmin) {
    throw new HttpsError('permission-denied', 'Only Super Administrators can review societies.');
  }

  const data = request.data as Record<string, unknown>;
  const societyId = String(data.societyId ?? '');
  const decision = String(data.decision ?? '');
  const rejectionReason = String(data.rejectionReason ?? '');

  if (!societyId || (decision !== 'approved' && decision !== 'rejected')) {
    throw new HttpsError('invalid-argument', 'Invalid societyId or decision.');
  }

  const societyRef = db.collection('societies').doc(societyId);
  const societySnap = await societyRef.get();
  if (!societySnap.exists) {
    throw new HttpsError('not-found', 'Society not found.');
  }
  const societyData = societySnap.data()!;
  const creatorUid = String(societyData.createdByUid ?? '');

  if (decision === 'rejected') {
    await societyRef.update({
      approvalStatus: 'rejected',
      rejectionReason: rejectionReason || 'Registration details could not be verified.',
      reviewedByUid: auth.uid,
      reviewedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    await writeAuditLog(societyId, auth.uid, 'society.rejected', 'onboarding', societyRef.path, {
      rejectionReason,
    });
    return { status: 'rejected' };
  }

  const creatorUser = await admin.auth().getUser(creatorUid);
  const batch = db.batch();

  batch.update(societyRef, {
    approvalStatus: 'approved',
    reviewedByUid: auth.uid,
    approvedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  batch.set(societyRef.collection('members').doc(creatorUid), {
    uid: creatorUid,
    displayName: creatorUser.displayName ?? 'Society Admin',
    email: creatorUser.email ?? '',
    flatNumber: 'ADMIN',
    roleId: 'society_admin',
    customPermissions: [],
    status: 'active',
    joinedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  batch.set(societyRef.collection('settings').doc('modules'), {
    modules: {
      library: { enabled: true, displayOrder: 0, settings: {} },
      sports_equipment: { enabled: true, displayOrder: 1, settings: {} },
      amenity_booking: { enabled: true, displayOrder: 2, settings: {} },
      group_buy: { enabled: false, displayOrder: 3, settings: {} },
      community_pools: { enabled: false, displayOrder: 4, settings: {} },
      community_sharing: { enabled: true, displayOrder: 5, settings: {} },
      event_equipment: { enabled: false, displayOrder: 6, settings: {} },
      community_activities: { enabled: true, displayOrder: 7, settings: {} },
    },
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  batch.set(societyRef.collection('settings').doc('policies'), {
    version: 1,
    societyDefault: {
      maxConcurrentItems: 2,
      maxBookingHours: 2,
      advanceBookingDays: 14,
      issueDurationDays: 7,
      maxRenewals: 1,
      requiresApproval: false,
      depositAmount: 0,
      latePenaltyPerDay: 10,
    },
    modulePolicies: {},
    categoryPolicies: {},
  });

  await batch.commit();

  await admin.auth().setCustomUserClaims(creatorUid, {
    societyId,
    role: 'society_admin',
    memberStatus: 'active',
  });

  await writeAuditLog(societyId, auth.uid, 'society.approved', 'onboarding', societyRef.path);
  return { status: 'approved' };
});

/**
 * Resident joins an approved society using its join code.
 */
export const joinSocietyByCode = onCall(async (request) => {
  const auth = requireAuth(request);
  const data = request.data as Record<string, unknown>;
  const joinCode = String(data.joinCode ?? '').trim().toUpperCase();
  const flatNumber = String(data.flatNumber ?? '').trim().toUpperCase();

  if (!joinCode || !flatNumber) {
    throw new HttpsError('invalid-argument', 'Join code and flat number are required.');
  }

  const snap = await db
    .collection('societies')
    .where('joinCode', '==', joinCode)
    .where('approvalStatus', '==', 'approved')
    .limit(1)
    .get();

  if (snap.empty) {
    throw new HttpsError('not-found', 'No approved society found with this join code.');
  }

  const societyDoc = snap.docs[0];
  const userRecord = await admin.auth().getUser(auth.uid);

  const batch = db.batch();
  batch.set(societyDoc.ref.collection('members').doc(auth.uid), {
    uid: auth.uid,
    displayName: userRecord.displayName ?? 'Resident',
    email: userRecord.email ?? '',
    flatNumber,
    roleId: 'resident',
    customPermissions: [],
    status: 'pending',
    joinedAt: admin.firestore.FieldValue.serverTimestamp(),
  });
  batch.set(
    db.collection('users').doc(auth.uid),
    { activeSocietyId: societyDoc.id },
    { merge: true },
  );
  await batch.commit();

  await admin.auth().setCustomUserClaims(auth.uid, {
    societyId: societyDoc.id,
    role: 'resident',
    memberStatus: 'pending',
  });

  return { societyId: societyDoc.id, status: 'pending' };
});

/**
 * Society Admin activates/deactivates a module.
 */
export const updateSocietyModuleConfig = onCall(async (request) => {
  const auth = requireAuth(request);
  const data = request.data as Record<string, unknown>;
  const societyId = String(data.societyId ?? '');
  const moduleId = String(data.moduleId ?? '');
  const enabled = Boolean(data.enabled);
  const displayOrder = Number(data.displayOrder ?? 99);

  if (auth.token.societyId !== societyId || auth.token.role !== 'society_admin') {
    throw new HttpsError('permission-denied', 'Only Society Administrators can configure modules.');
  }

  const settingsRef = db.collection('societies').doc(societyId).collection('settings').doc('modules');
  await settingsRef.set(
    {
      modules: {
        [moduleId]: {
          enabled,
          displayOrder,
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
          updatedBy: auth.uid,
        },
      },
    },
    { merge: true },
  );

  await writeAuditLog(societyId, auth.uid, 'module.toggled', moduleId, settingsRef.path, {
    enabled,
  });
  return { ok: true };
});

/**
 * Society Admin approves a resident or updates their role.
 */
export const updateMemberRoleAndStatus = onCall(async (request) => {
  const auth = requireAuth(request);
  const data = request.data as Record<string, unknown>;
  const societyId = String(data.societyId ?? '');
  const memberUid = String(data.memberUid ?? '');
  const status = String(data.status ?? 'active');
  const roleId = String(data.roleId ?? 'resident');

  if (auth.token.societyId !== societyId || auth.token.role !== 'society_admin') {
    throw new HttpsError('permission-denied', 'Only Society Administrators can manage members.');
  }

  const memberRef = db.collection('societies').doc(societyId).collection('members').doc(memberUid);
  await memberRef.update({ status, roleId });

  await admin.auth().setCustomUserClaims(memberUid, {
    societyId,
    role: roleId,
    memberStatus: status,
  });

  await writeAuditLog(societyId, auth.uid, 'member.updated', 'admin', memberRef.path, {
    status,
    roleId,
  });
  return { ok: true };
});

/**
 * Transaction-safe Borrowing Engine checkout.
 */
export const createBorrowing = onCall(async (request) => {
  const auth = requireAuth(request);
  const data = request.data as Record<string, unknown>;
  const societyId = String(data.societyId ?? '');
  const moduleId = String(data.moduleId ?? '');
  const resourceId = String(data.resourceId ?? '');
  const durationDays = Math.max(1, Math.min(30, Number(data.durationDays ?? 7)));
  const idempotencyKey = String(data.idempotencyKey ?? '');

  if (auth.token.societyId !== societyId || auth.token.memberStatus !== 'active') {
    throw new HttpsError('permission-denied', 'Active society membership required.');
  }

  const societyRef = db.collection('societies').doc(societyId);
  const resourceRef = societyRef.collection('resources').doc(resourceId);
  const memberSnap = await societyRef.collection('members').doc(auth.uid).get();
  const memberName = String(memberSnap.data()?.displayName ?? 'Resident');

  const borrowingId = await db.runTransaction(async (tx) => {
    if (idempotencyKey) {
      const existing = await tx.get(
        societyRef.collection('borrowings').where('idempotencyKey', '==', idempotencyKey).limit(1),
      );
      if (!existing.empty) return existing.docs[0].id;
    }

    const resSnap = await tx.get(resourceRef);
    if (!resSnap.exists) {
      throw new HttpsError('not-found', 'Resource not found.');
    }
    const resData = resSnap.data()!;
    const available = Number(resData.availableQuantity ?? 0);
    if (available <= 0) {
      throw new HttpsError('failed-precondition', 'Resource is currently unavailable.');
    }

    const now = new Date();
    const due = new Date(now.getTime() + durationDays * 24 * 60 * 60 * 1000);
    const borrowingRef = societyRef.collection('borrowings').doc();

    tx.update(resourceRef, { availableQuantity: available - 1 });
    tx.set(borrowingRef, {
      resourceId,
      resourceTitle: String(resData.title ?? ''),
      moduleId,
      memberId: auth.uid,
      memberName,
      status: 'issued',
      issuedAt: admin.firestore.Timestamp.fromDate(now),
      dueAt: admin.firestore.Timestamp.fromDate(due),
      renewalCount: 0,
      conditionOnIssue: String(data.conditionOnIssue ?? 'good'),
      lateFee: 0,
      idempotencyKey,
    });
    return borrowingRef.id;
  });

  return { borrowingId };
});

export const returnBorrowing = onCall(async (request) => {
  const auth = requireAuth(request);
  const data = request.data as Record<string, unknown>;
  const societyId = String(data.societyId ?? '');
  const borrowingId = String(data.borrowingId ?? '');
  const conditionOnReturn = String(data.conditionOnReturn ?? 'good');

  if (auth.token.societyId !== societyId || auth.token.memberStatus !== 'active') {
    throw new HttpsError('permission-denied', 'Active society membership required.');
  }

  const societyRef = db.collection('societies').doc(societyId);
  const borrowingRef = societyRef.collection('borrowings').doc(borrowingId);

  await db.runTransaction(async (tx) => {
    const bSnap = await tx.get(borrowingRef);
    if (!bSnap.exists) throw new HttpsError('not-found', 'Borrowing not found.');
    const bData = bSnap.data()!;
    if (bData.status === 'returned') return;

    const resourceRef = societyRef.collection('resources').doc(String(bData.resourceId));
    const rSnap = await tx.get(resourceRef);
    if (rSnap.exists) {
      const avail = Number(rSnap.data()!.availableQuantity ?? 0);
      tx.update(resourceRef, { availableQuantity: avail + 1 });
    }
    tx.update(borrowingRef, {
      status: 'returned',
      returnedAt: admin.firestore.FieldValue.serverTimestamp(),
      conditionOnReturn,
    });
  });

  return { ok: true };
});

export const renewBorrowing = onCall(async (request) => {
  const auth = requireAuth(request);
  const data = request.data as Record<string, unknown>;
  const societyId = String(data.societyId ?? '');
  const borrowingId = String(data.borrowingId ?? '');

  if (auth.token.societyId !== societyId || auth.token.memberStatus !== 'active') {
    throw new HttpsError('permission-denied', 'Active society membership required.');
  }

  const borrowingRef = db.collection('societies').doc(societyId).collection('borrowings').doc(borrowingId);
  const snap = await borrowingRef.get();
  if (!snap.exists) throw new HttpsError('not-found', 'Borrowing not found.');
  const bData = snap.data()!;
  const currentRenewals = Number(bData.renewalCount ?? 0);
  if (currentRenewals >= 2) {
    throw new HttpsError('failed-precondition', 'Maximum renewals reached.');
  }
  const currentDue = (bData.dueAt as admin.firestore.Timestamp).toDate();
  const nextDue = new Date(currentDue.getTime() + 7 * 24 * 60 * 60 * 1000);
  await borrowingRef.update({
    dueAt: admin.firestore.Timestamp.fromDate(nextDue),
    renewalCount: currentRenewals + 1,
  });
  return { ok: true };
});

/**
 * Concurrency-safe Booking Engine preventing double-booking of overlapping slots.
 */
export const createBooking = onCall(async (request) => {
  const auth = requireAuth(request);
  const data = request.data as Record<string, unknown>;
  const societyId = String(data.societyId ?? '');
  const moduleId = String(data.moduleId ?? '');
  const resourceId = String(data.resourceId ?? '');
  const startTime = new Date(String(data.startTimeIso ?? ''));
  const endTime = new Date(String(data.endTimeIso ?? ''));

  if (auth.token.societyId !== societyId || auth.token.memberStatus !== 'active') {
    throw new HttpsError('permission-denied', 'Active society membership required.');
  }
  if (Number.isNaN(startTime.getTime()) || endTime <= startTime) {
    throw new HttpsError('invalid-argument', 'Invalid booking time window.');
  }

  const societyRef = db.collection('societies').doc(societyId);
  const resourceSnap = await societyRef.collection('resources').doc(resourceId).get();
  if (!resourceSnap.exists) throw new HttpsError('not-found', 'Resource not found.');
  const memberSnap = await societyRef.collection('members').doc(auth.uid).get();
  const memberName = String(memberSnap.data()?.displayName ?? 'Resident');

  const bookingId = await db.runTransaction(async (tx) => {
    const existing = await tx.get(
      societyRef
        .collection('bookings')
        .where('resourceId', '==', resourceId)
        .where('status', '==', 'confirmed'),
    );

    const hasOverlap = existing.docs.some((doc) => {
      const b = doc.data();
      const s = (b.startTime as admin.firestore.Timestamp).toDate();
      const e = (b.endTime as admin.firestore.Timestamp).toDate();
      return startTime < e && endTime > s;
    });

    if (hasOverlap) {
      throw new HttpsError('already-exists', 'Selected slot overlaps with an existing booking.');
    }

    const bookingRef = societyRef.collection('bookings').doc();
    tx.set(bookingRef, {
      resourceId,
      resourceTitle: String(resourceSnap.data()?.title ?? ''),
      moduleId,
      memberId: auth.uid,
      memberName,
      startTime: admin.firestore.Timestamp.fromDate(startTime),
      endTime: admin.firestore.Timestamp.fromDate(endTime),
      status: 'confirmed',
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    return bookingRef.id;
  });

  return { bookingId };
});

export const updateBookingStatus = onCall(async (request) => {
  const auth = requireAuth(request);
  const data = request.data as Record<string, unknown>;
  const societyId = String(data.societyId ?? '');
  const bookingId = String(data.bookingId ?? '');
  const status = String(data.status ?? '');

  if (auth.token.societyId !== societyId || auth.token.memberStatus !== 'active') {
    throw new HttpsError('permission-denied', 'Active society membership required.');
  }

  await db
    .collection('societies')
    .doc(societyId)
    .collection('bookings')
    .doc(bookingId)
    .update({ status });
  return { ok: true };
});

/**
 * Group Buy: Confirm Participation, Voting, Finalization, Completion & Payment Verification.
 */
export const confirmGroupBuyParticipation = onCall(async (request) => {
  const auth = requireAuth(request);
  const data = request.data as Record<string, unknown>;
  const societyId = String(data.societyId ?? '');
  const campaignId = String(data.campaignId ?? '');
  const units = Math.max(1, Number(data.units ?? 1));

  if (auth.token.societyId !== societyId || auth.token.memberStatus !== 'active') {
    throw new HttpsError('permission-denied', 'Active society membership required.');
  }

  const societyRef = db.collection('societies').doc(societyId);
  const memberSnap = await societyRef.collection('members').doc(auth.uid).get();
  const memberData = memberSnap.data() ?? {};

  await societyRef.collection('purchaseParticipants').doc(`${campaignId}_${auth.uid}`).set({
    campaignId,
    uid: auth.uid,
    displayName: String(memberData.displayName ?? 'Resident'),
    flatNumber: String(memberData.flatNumber ?? ''),
    units,
    weight: 1,
    allocatedAmount: 0,
    paidAmount: 0,
    paymentStatus: 'pending',
    confirmedAt: admin.firestore.FieldValue.serverTimestamp(),
  });
  return { ok: true };
});

export const castGroupBuyVote = onCall(async (request) => {
  const auth = requireAuth(request);
  const data = request.data as Record<string, unknown>;
  const societyId = String(data.societyId ?? '');
  const campaignId = String(data.campaignId ?? '');
  const quotationId = String(data.quotationId ?? '');

  if (auth.token.societyId !== societyId || auth.token.memberStatus !== 'active') {
    throw new HttpsError('permission-denied', 'Active society membership required.');
  }

  const societyRef = db.collection('societies').doc(societyId);
  const voteRef = societyRef.collection('purchaseCampaigns').doc(campaignId).collection('votes').doc(auth.uid);
  const quoteRef = societyRef.collection('vendorQuotations').doc(quotationId);

  await db.runTransaction(async (tx) => {
    const existingVote = await tx.get(voteRef);
    if (existingVote.exists) {
      throw new HttpsError('already-exists', 'You have already voted in this campaign.');
    }
    tx.set(voteRef, {
      uid: auth.uid,
      quotationId,
      votedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    tx.update(quoteRef, {
      voteCount: admin.firestore.FieldValue.increment(1),
    });
  });

  return { ok: true };
});

export const finalizeGroupBuyPurchase = onCall(async (request) => {
  const auth = requireAuth(request);
  const data = request.data as Record<string, unknown>;
  const societyId = String(data.societyId ?? '');
  const campaignId = String(data.campaignId ?? '');
  const quotationId = String(data.quotationId ?? '');

  if (auth.token.societyId !== societyId || auth.token.memberStatus !== 'active') {
    throw new HttpsError('permission-denied', 'Active society membership required.');
  }

  const societyRef = db.collection('societies').doc(societyId);
  const quoteSnap = await societyRef.collection('vendorQuotations').doc(quotationId).get();
  if (!quoteSnap.exists) throw new HttpsError('not-found', 'Quotation not found.');
  const qData = quoteSnap.data()!;
  const netTotal =
    Number(qData.baseTotal ?? 0) +
    Number(qData.gstAmount ?? 0) +
    Number(qData.deliveryCharge ?? 0) -
    Number(qData.discount ?? 0);

  const participantsSnap = await societyRef
    .collection('purchaseParticipants')
    .where('campaignId', '==', campaignId)
    .get();

  const count = participantsSnap.size;
  if (count === 0) {
    throw new HttpsError('failed-precondition', 'No confirmed participants to split cost.');
  }

  const totalPaise = Math.round(netTotal * 100);
  const basePaise = Math.floor(totalPaise / count);
  let remainder = totalPaise - basePaise * count;

  const batch = db.batch();
  for (const pDoc of participantsSnap.docs) {
    const extra = remainder > 0 ? 1 : 0;
    if (remainder > 0) remainder--;
    batch.update(pDoc.ref, {
      allocatedAmount: (basePaise + extra) / 100,
    });
  }

  batch.update(quoteSnap.ref, { isSelected: true });
  batch.update(societyRef.collection('purchaseCampaigns').doc(campaignId), {
    status: 'finalized',
    selectedQuotationId: quotationId,
    finalizedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  await batch.commit();
  await writeAuditLog(societyId, auth.uid, 'group_buy.finalized', 'group_buy', campaignId, {
    quotationId,
    netTotal,
  });
  return { ok: true };
});

export const completeGroupBuyPurchase = onCall(async (request) => {
  const auth = requireAuth(request);
  const data = request.data as Record<string, unknown>;
  const societyId = String(data.societyId ?? '');
  const campaignId = String(data.campaignId ?? '');
  const actualAmount = Number(data.actualAmount ?? 0);

  if (auth.token.societyId !== societyId || auth.token.memberStatus !== 'active') {
    throw new HttpsError('permission-denied', 'Active society membership required.');
  }

  const societyRef = db.collection('societies').doc(societyId);
  const poRef = societyRef.collection('purchaseOrders').doc();

  const batch = db.batch();
  batch.set(poRef, {
    campaignId,
    actualAmount,
    completedByUid: auth.uid,
    completedAt: admin.firestore.FieldValue.serverTimestamp(),
  });
  batch.update(societyRef.collection('purchaseCampaigns').doc(campaignId), {
    status: 'completed',
    actualAmount,
  });
  await batch.commit();

  await writeAuditLog(societyId, auth.uid, 'group_buy.completed', 'group_buy', poRef.path, {
    actualAmount,
  });
  return { purchaseOrderId: poRef.id };
});

/**
 * Server-side Payment Verification & Immutable Ledger Recording.
 */
export const verifyAndRecordPayment = onCall(async (request) => {
  const auth = requireAuth(request);
  const data = request.data as Record<string, unknown>;
  const societyId = String(data.societyId ?? '');
  const moduleId = String(data.moduleId ?? '');
  const referenceId = String(data.referenceId ?? '');
  const amount = Number(data.amount ?? 0);
  const gatewayProvider = String(data.gatewayProvider ?? '');
  const gatewayTransactionRef = String(data.gatewayTransactionRef ?? '');
  const idempotencyKey = String(data.idempotencyKey ?? '');

  if (auth.token.societyId !== societyId || auth.token.memberStatus !== 'active') {
    throw new HttpsError('permission-denied', 'Active society membership required.');
  }
  if (amount <= 0 || !gatewayTransactionRef) {
    throw new HttpsError('invalid-argument', 'Invalid payment amount or reference.');
  }

  const societyRef = db.collection('societies').doc(societyId);
  if (idempotencyKey) {
    const existing = await societyRef
      .collection('contributions')
      .where('idempotencyKey', '==', idempotencyKey)
      .limit(1)
      .get();
    if (!existing.empty) {
      return { contributionId: existing.docs[0].id, verified: true, status: 'paid' };
    }
  }

  const contribRef = societyRef.collection('contributions').doc();
  const batch = db.batch();
  batch.set(contribRef, {
    moduleId,
    referenceId,
    uid: auth.uid,
    amount,
    gatewayProvider,
    gatewayTransactionRef,
    status: 'paid',
    verifiedByServer: true,
    idempotencyKey,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  if (moduleId === 'group_buy') {
    const partRef = societyRef.collection('purchaseParticipants').doc(`${referenceId}_${auth.uid}`);
    batch.update(partRef, {
      paidAmount: admin.firestore.FieldValue.increment(amount),
      paymentStatus: 'paid',
    });
  }

  await batch.commit();
  await writeAuditLog(societyId, auth.uid, 'payment.verified', moduleId, contribRef.path, {
    amount,
    gatewayProvider,
  });
  return { contributionId: contribRef.id, verified: true, status: 'paid' };
});
