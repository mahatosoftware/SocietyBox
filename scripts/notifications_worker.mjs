import admin from 'firebase-admin';

// Uses Application Default Credentials (Google Cloud Workload Identity Federation
// in GitHub Actions) or GOOGLE_APPLICATION_CREDENTIALS. Never embed secrets in code.
if (!admin.apps.length) {
  admin.initializeApp({
    credential: admin.credential.applicationDefault(),
  });
}

const db = admin.firestore();
const messaging = admin.messaging();

const MAX_ATTEMPTS = 3;
const BATCH_LIMIT = 100;

async function resolveUserTokens(societyId, uid) {
  const userSnap = await db.collection('users').doc(uid).get();
  const tokens = userSnap.data()?.fcmTokens;
  if (Array.isArray(tokens)) {
    return tokens.filter((t) => typeof t === 'string' && t.length > 0);
  }
  const single = userSnap.data()?.fcmToken;
  return typeof single === 'string' && single.length > 0 ? [single] : [];
}

async function processNotificationQueue() {
  const snap = await db
    .collection('notificationEvents')
    .where('status', '==', 'pending')
    .orderBy('createdAt', 'asc')
    .limit(BATCH_LIMIT)
    .get();

  if (snap.empty) {
    console.log('No pending notification events.');
    return;
  }

  for (const doc of snap.docs) {
    const event = doc.data();
    const attempts = Number(event.attempts ?? 0);
    const dataPayload = Object.fromEntries(
      Object.entries({
        eventType: String(event.eventType ?? ''),
        societyId: String(event.societyId ?? ''),
        ...(event.data ?? {}),
      }).map(([k, v]) => [k, String(v ?? '')]),
    );

    try {
      if (event.targetUid) {
        const tokens = await resolveUserTokens(event.societyId, event.targetUid);
        if (tokens.length > 0) {
          await messaging.sendEachForMulticast({
            tokens,
            notification: {
              title: String(event.title ?? 'SocietyBox'),
              body: String(event.body ?? ''),
            },
            data: dataPayload,
          });
        }
      } else {
        const topic = String(event.targetTopic ?? `society_${event.societyId}`);
        await messaging.send({
          topic,
          notification: {
            title: String(event.title ?? 'SocietyBox'),
            body: String(event.body ?? ''),
          },
          data: dataPayload,
        });
      }

      await doc.ref.update({
        status: 'sent',
        sentAt: admin.firestore.FieldValue.serverTimestamp(),
        attempts: attempts + 1,
      });
    } catch (err) {
      const nextAttempts = attempts + 1;
      await doc.ref.update({
        status: nextAttempts >= MAX_ATTEMPTS ? 'failed' : 'pending',
        attempts: nextAttempts,
        lastError: String(err?.message ?? err),
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
      console.error(`Failed event ${doc.id}:`, err);
    }
  }
}

async function enqueueScheduledReminders() {
  const now = new Date();
  const in24Hours = new Date(now.getTime() + 24 * 60 * 60 * 1000);

  const societiesSnap = await db
    .collection('societies')
    .where('approvalStatus', '==', 'approved')
    .get();

  for (const socDoc of societiesSnap.docs) {
    const dueSoonSnap = await socDoc.ref
      .collection('borrowings')
      .where('status', '==', 'issued')
      .where('dueAt', '<=', admin.firestore.Timestamp.fromDate(in24Hours))
      .limit(50)
      .get();

    for (const bDoc of dueSoonSnap.docs) {
      const b = bDoc.data();
      if (b.reminderQueued === true) continue;
      const batch = db.batch();
      const eventRef = db.collection('notificationEvents').doc();
      batch.set(eventRef, {
        societyId: socDoc.id,
        eventType: 'scheduled_reminder',
        title: 'Return reminder',
        body: `${b.resourceTitle ?? 'Borrowed item'} is due soon.`,
        createdByUid: 'system_scheduler',
        targetUid: b.memberId,
        data: { borrowingId: bDoc.id, resourceId: b.resourceId ?? '' },
        status: 'pending',
        attempts: 0,
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
      });
      batch.update(bDoc.ref, { reminderQueued: true });
      await batch.commit();
    }
  }
}

await enqueueScheduledReminders();
await processNotificationQueue();
