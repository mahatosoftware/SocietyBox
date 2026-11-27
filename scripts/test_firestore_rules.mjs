import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import test from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  Timestamp,
  deleteDoc,
  doc,
  getDoc,
  runTransaction,
  serverTimestamp,
  setDoc,
  updateDoc,
} from 'firebase/firestore';

const rulesPath = path.resolve(process.cwd(), '..', 'firestore.rules');
const rules = fs.readFileSync(rulesPath, 'utf8');

let testEnv;

test.before(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: 'societybox-test',
    firestore: {
      rules,
    },
  });
});

test.after(async () => {
  await testEnv?.cleanup();
});

test.beforeEach(async () => {
  await testEnv.clearFirestore();
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, 'users', 'super_1'), {
      uid: 'super_1',
      email: 'super@societybox.in',
      displayName: 'Super Admin',
      isSuperAdmin: true,
      createdAt: serverTimestamp(),
    });
    await setDoc(doc(db, 'users', 'res_a1'), {
      uid: 'res_a1',
      email: 'a1@societybox.in',
      displayName: 'Resident A1',
      isSuperAdmin: false,
      createdAt: serverTimestamp(),
    });
    await setDoc(doc(db, 'users', 'res_a2'), {
      uid: 'res_a2',
      email: 'a2@societybox.in',
      displayName: 'Resident A2',
      isSuperAdmin: false,
      createdAt: serverTimestamp(),
    });
    await setDoc(doc(db, 'users', 'res_b1'), {
      uid: 'res_b1',
      email: 'b1@societybox.in',
      displayName: 'Resident B1',
      isSuperAdmin: false,
      createdAt: serverTimestamp(),
    });

    await setDoc(doc(db, 'societies', 'soc_a'), {
      name: 'Society A',
      approvalStatus: 'approved',
      createdByUid: 'admin_a',
    });
    await setDoc(doc(db, 'societies', 'soc_b'), {
      name: 'Society B',
      approvalStatus: 'approved',
      createdByUid: 'admin_b',
    });

    await setDoc(doc(db, 'societies/soc_a/members', 'res_a1'), {
      uid: 'res_a1',
      displayName: 'Resident A1',
      email: 'a1@societybox.in',
      flatNumber: 'A-101',
      role: 'resident',
      membershipStatus: 'active',
      permissions: [],
    });
    await setDoc(doc(db, 'societies/soc_a/members', 'res_a2'), {
      uid: 'res_a2',
      displayName: 'Resident A2',
      email: 'a2@societybox.in',
      flatNumber: 'A-102',
      role: 'resident',
      membershipStatus: 'active',
      permissions: [],
    });
    await setDoc(doc(db, 'societies/soc_a/members', 'org_a'), {
      uid: 'org_a',
      displayName: 'Organizer A',
      email: 'org@societybox.in',
      flatNumber: 'A-103',
      role: 'group_organizer',
      membershipStatus: 'active',
      permissions: [],
    });
    await setDoc(doc(db, 'societies/soc_b/members', 'res_b1'), {
      uid: 'res_b1',
      displayName: 'Resident B1',
      email: 'b1@societybox.in',
      flatNumber: 'B-101',
      role: 'resident',
      membershipStatus: 'active',
      permissions: [],
    });

    await setDoc(doc(db, 'societies/soc_a/resources', 'clubhouse'), {
      moduleId: 'amenity_booking',
      category: 'amenity',
      title: 'Clubhouse',
      description: 'Main hall',
      totalQuantity: 1,
      availableQuantity: 1,
      status: 'available',
      qrCode: 'QR-CLUB',
    });
    await setDoc(doc(db, 'societies/soc_a/resources', 'book_1'), {
      moduleId: 'library',
      category: 'book',
      title: 'Clean Architecture',
      description: 'Book',
      totalQuantity: 1,
      availableQuantity: 1,
      status: 'available',
      qrCode: 'QR-BOOK-1',
    });
  });
});

test('1. Simultaneous bookings for the same slot: only one succeeds', async () => {
  const db1 = testEnv.authenticatedContext('res_a1').firestore();
  const db2 = testEnv.authenticatedContext('res_a2').firestore();

  const start = Timestamp.fromDate(new Date('2026-12-01T10:00:00Z'));
  const end = Timestamp.fromDate(new Date('2026-12-01T11:00:00Z'));
  const lockId = 'clubhouse_999999';

  const book = (db, uid, bookingId) =>
    runTransaction(db, async (tx) => {
      const lockRef = doc(db, 'societies/soc_a/bookingSlotLocks', lockId);
      const lockSnap = await tx.get(lockRef);
      if (lockSnap.exists()) throw new Error('SLOT_TAKEN');
      tx.set(doc(db, 'societies/soc_a/bookings', bookingId), {
        resourceId: 'clubhouse',
        resourceTitle: 'Clubhouse',
        moduleId: 'amenity_booking',
        memberId: uid,
        memberName: uid,
        startTime: start,
        endTime: end,
        status: 'confirmed',
        slotLockIds: [lockId],
        createdAt: serverTimestamp(),
      });
      tx.set(lockRef, {
        bookingId,
        resourceId: 'clubhouse',
        memberId: uid,
        createdAt: serverTimestamp(),
      });
    });

  const results = await Promise.allSettled([
    book(db1, 'res_a1', 'b1'),
    book(db2, 'res_a2', 'b2'),
  ]);

  const fulfilled = results.filter((r) => r.status === 'fulfilled');
  const rejected = results.filter((r) => r.status === 'rejected');
  assert.equal(fulfilled.length, 1);
  assert.equal(rejected.length, 1);
});

test('2. Two residents borrowing the last available item: only one succeeds', async () => {
  const db1 = testEnv.authenticatedContext('res_a1').firestore();
  const db2 = testEnv.authenticatedContext('res_a2').firestore();

  const borrow = (db, uid, borrowingId) =>
    runTransaction(db, async (tx) => {
      const resRef = doc(db, 'societies/soc_a/resources', 'book_1');
      const resSnap = await tx.get(resRef);
      const avail = resSnap.data().availableQuantity;
      if (avail <= 0) throw new Error('OUT_OF_STOCK');
      tx.update(resRef, {
        availableQuantity: avail - 1,
        updatedAt: serverTimestamp(),
      });
      tx.set(doc(db, 'societies/soc_a/borrowings', borrowingId), {
        resourceId: 'book_1',
        resourceTitle: 'Clean Architecture',
        moduleId: 'library',
        memberId: uid,
        memberName: uid,
        status: 'issued',
        issuedAt: Timestamp.fromDate(new Date('2026-12-01T10:00:00Z')),
        dueAt: Timestamp.fromDate(new Date('2026-12-08T10:00:00Z')),
        renewalCount: 0,
        conditionOnIssue: 'good',
        lateFee: 0,
        idempotencyKey: `key_${borrowingId}`,
      });
      tx.set(doc(db, 'societies/soc_a/activeBorrowingLocks', `book_1_${uid}`), {
        borrowingId,
        resourceId: 'book_1',
        memberId: uid,
        createdAt: serverTimestamp(),
      });
    });

  const results = await Promise.allSettled([
    borrow(db1, 'res_a1', 'bor_1'),
    borrow(db2, 'res_a2', 'bor_2'),
  ]);

  assert.equal(results.filter((r) => r.status === 'fulfilled').length, 1);
  assert.equal(results.filter((r) => r.status === 'rejected').length, 1);
});

test('3. Unauthorized role escalation & self-approval are denied', async () => {
  const db = testEnv.authenticatedContext('res_a1').firestore();

  await assertFails(
    updateDoc(doc(db, 'societies/soc_a/members', 'res_a1'), {
      role: 'society_admin',
    }),
  );
  await assertFails(
    setDoc(doc(db, 'societies/soc_a/members', 'new_user'), {
      uid: 'res_a1',
      role: 'society_admin',
      membershipStatus: 'active',
      permissions: ['*'],
    }),
  );
  await assertFails(
    updateDoc(doc(db, 'societies', 'soc_a'), {
      approvalStatus: 'approved',
    }),
  );
  await assertFails(
    updateDoc(doc(db, 'users', 'res_a1'), {
      isSuperAdmin: true,
    }),
  );
});

test('4. Cross-society data access is denied', async () => {
  const dbB = testEnv.authenticatedContext('res_b1').firestore();
  await assertFails(getDoc(doc(dbB, 'societies/soc_a/resources', 'book_1')));
  await assertFails(getDoc(doc(dbB, 'societies/soc_a/members', 'res_a1')));
});

test('5. Payment claims cannot be marked verified by client & duplicate ref fails', async () => {
  const db = testEnv.authenticatedContext('res_a1').firestore();

  await assertFails(
    setDoc(doc(db, 'societies/soc_a/contributions', 'c_bad'), {
      moduleId: 'group_buy',
      referenceId: 'camp_1',
      uid: 'res_a1',
      amount: 500,
      status: 'paid',
      verifiedByServer: true,
    }),
  );

  await assertSucceeds(
    setDoc(doc(db, 'societies/soc_a/paymentTransactionLocks', 'TXN123'), {
      contributionId: 'c_1',
      uid: 'res_a1',
      referenceId: 'camp_1',
      gatewayTransactionRef: 'TXN123',
      createdAt: serverTimestamp(),
    }),
  );

  const db2 = testEnv.authenticatedContext('res_a2').firestore();
  await assertFails(
    setDoc(doc(db2, 'societies/soc_a/paymentTransactionLocks', 'TXN123'), {
      contributionId: 'c_2',
      uid: 'res_a2',
      referenceId: 'camp_1',
      gatewayTransactionRef: 'TXN123',
      createdAt: serverTimestamp(),
    }),
  );
});

test('6. Resident cannot tamper with group-buy allocatedAmount or paymentStatus=paid', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, 'societies/soc_a/purchaseParticipants', 'camp_1_res_a1'), {
      campaignId: 'camp_1',
      uid: 'res_a1',
      units: 1,
      allocatedAmount: 500,
      paidAmount: 0,
      paymentStatus: 'due',
    });
  });

  const db = testEnv.authenticatedContext('res_a1').firestore();
  await assertFails(
    updateDoc(doc(db, 'societies/soc_a/purchaseParticipants', 'camp_1_res_a1'), {
      allocatedAmount: 1,
      paymentStatus: 'paid',
    }),
  );
});

test('8. registerSociety batch write succeeds for authenticated user', async () => {
  const db = testEnv.authenticatedContext('res_a1').firestore();
  const { writeBatch } = await import('firebase/firestore');
  const batch = writeBatch(db);
  batch.set(doc(db, 'societies', 'new_soc_1'), {
    name: 'Green Valley',
    registrationNumber: 'REG-123',
    address: '123 Main St',
    city: 'Pune',
    pinCode: '411001',
    totalFlats: 50,
    joinCode: 'SB-GREE-1234',
    approvalStatus: 'pending',
    subscriptionPlan: 'basic',
    createdByUid: 'res_a1',
    createdAt: serverTimestamp(),
  });
  batch.set(doc(db, 'societyJoinCodes', 'SB-GREE-1234'), {
    societyId: 'new_soc_1',
    societyName: 'Green Valley',
    approvalStatus: 'pending',
    createdByUid: 'res_a1',
    createdAt: serverTimestamp(),
  });
  batch.update(doc(db, 'users', 'res_a1'), {
    activeSocietyId: 'new_soc_1',
    updatedAt: serverTimestamp(),
  });
  await assertSucceeds(batch.commit());
});

test('7. Audit logs are strictly immutable (update and delete denied)', async () => {
  const db = testEnv.authenticatedContext('res_a1').firestore();
  await assertSucceeds(
    setDoc(doc(db, 'societies/soc_a/auditLogs', 'log_1'), {
      actorUid: 'res_a1',
      societyId: 'soc_a',
      action: 'test.action',
      moduleId: 'admin',
      targetEntity: 'societies/soc_a',
      timestamp: serverTimestamp(),
    }),
  );
  await assertFails(
    updateDoc(doc(db, 'societies/soc_a/auditLogs', 'log_1'), {
      action: 'tampered',
    }),
  );
  await assertFails(deleteDoc(doc(db, 'societies/soc_a/auditLogs', 'log_1')));
});
