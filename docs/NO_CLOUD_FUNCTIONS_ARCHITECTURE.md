# SocietyBox – No-Cloud-Functions Architecture, Security Audit & Migration Plan

## 1. Existing Cloud Functions Inventory & Classification

All 15 existing `onCall` functions in `functions/src/index.ts` are classified below into:
- **A**: Replaceable with Firestore transactions
- **B**: Replaceable with Firestore Security Rules
- **C**: Replaceable with GitHub Actions
- **D**: Require a small trusted external backend (or Admin SDK)

| # | Function (`functions/src/index.ts`) | Classification | Replacement in SocietyBox |
|---|---|---|---|
| 1 | `registerSociety` | **A + B** | `SocietyOnboardingRepository.registerSociety` (Firestore batch: `societies/{id}`, `societyJoinCodes/{joinCode}`, `users/{uid}.activeSocietyId`) + Rules |
| 2 | `reviewSocietyRegistration` | **A + B (+ D for Super Admin provisioning)** | `SocietyOnboardingRepository.approveSociety` / `rejectSociety` (Firestore transaction + Rules checking `users/{uid}.isSuperAdmin == true`); granting `isSuperAdmin: true` itself requires **D** (Console/Admin SDK) |
| 3 | `joinSocietyByCode` | **A + B + C** | `SocietyOnboardingRepository.joinSociety` (`societyJoinCodes/{joinCode}` lookup + transaction creating `members/{uid}` with `role: 'resident'`, `membershipStatus: 'pending'`) + `notificationEvents` -> GitHub Actions |
| 4 | `updateSocietyModuleConfig` | **A + B** | `AdminRepository.setModuleEnabled` (transaction updating `settings/modules` + immutable `auditLogs`) + Rules |
| 5 | `updateMemberRoleAndStatus` | **A + B** | `AdminRepository.updateMemberStatusAndRole` (transaction updating `members/{uid}` + immutable `auditLogs`) + Rules |
| 6 | `createBorrowing` | **A + B** | `FirebaseBorrowingRepository.requestOrIssueBorrowing` (transaction with `activeBorrowingLocks/{resourceId}_{uid}` + `resources/{id}.availableQuantity` decrement) + Rules |
| 7 | `returnBorrowing` | **A + B** | `FirebaseBorrowingRepository.returnBorrowing` (transaction updating `status: 'returned'`, restoring `availableQuantity`, deleting lock) + Rules |
| 8 | `renewBorrowing` | **A + B** | `FirebaseBorrowingRepository.renewBorrowing` (transaction enforcing `renewalCount < 2`) + Rules |
| 9 | `createBooking` | **A + B** | `FirebaseBookingRepository.createBooking` (transaction with deterministic 30-min `bookingSlotLocks/{resourceId}_{bucket}` + `notificationEvents`) + Rules |
| 10 | `updateBookingStatus` | **A + B + C** | `FirebaseBookingRepository.updateBookingStatus` (transaction updating status, releasing `bookingSlotLocks` on cancel + `notificationEvents`) + Rules |
| 11 | `confirmGroupBuyParticipation` | **A + B** | `GroupBuyRepository.confirmParticipation` (transaction creating `purchaseParticipants/{campaignId}_{uid}` with `paymentStatus: 'pending'`) + Rules |
| 12 | `castGroupBuyVote` | **A + B** | `GroupBuyRepository.castVendorVote` (transaction creating `votes/{uid}` + incrementing `vendorQuotations/{id}.voteCount`) + Rules |
| 13 | `finalizeGroupBuyPurchase` | **A + B + C (+ D optional)** | `GroupBuyRepository.finalizeCampaign` (transaction reading authoritative `vendorQuotations/{id}`, splitting cost in paise, updating `purchaseParticipants`, `auditLogs`, `notificationEvents`). See Section 5 for organizer-tampering note. |
| 14 | `completeGroupBuyPurchase` | **A + B + C** | `GroupBuyRepository.completeCampaign` (transaction creating `purchaseOrders/{id}`, updating campaign `status: 'completed'`, `auditLogs`, `notificationEvents`) + Rules |
| 15 | `verifyAndRecordPayment` | **A + B + C + D** | Client submits `pending_verification` claim via `PaymentService.submitAndVerifyPayment` (with `paymentTransactionLocks/{ref}` for idempotency). Actual gateway signature verification & marking `verifiedByServer: true` / `status: 'paid'` requires **D** (trusted payment webhook or scheduled GitHub Actions reconciliation). |

---

## 2. Replacement Architecture Overview

- **Authorization without Custom Claims**:
  - `societies/{societyId}/members/{uid}` stores `role`, `membershipStatus`, `permissions`, `joinedAt`, and `updatedAt`.
  - `firestore.rules` evaluates `get(/databases/$(database)/documents/societies/$(societyId)/members/$(request.auth.uid))` and `societies/$(societyId).approvalStatus == 'approved'`.
- **Atomic Concurrency Control**:
  - **Lending**: `societies/{societyId}/activeBorrowingLocks/{resourceId}_{uid}` prevents duplicate active borrowings; `resources/{id}.availableQuantity` is decremented/restored inside `runTransaction`.
  - **Booking**: Deterministic 30-minute UTC bucket locks `societies/{societyId}/bookingSlotLocks/{resourceId}_{bucket}` prevent overlapping and duplicate bookings inside `runTransaction`, and are deleted atomically on cancellation.
  - **Payments**: `societies/{societyId}/paymentTransactionLocks/{sanitizedGatewayRef}` guarantees idempotency and blocks duplicate transaction references.
- **Notifications (No Cloud Functions)**:
  - Flutter transactions enqueue events into `notificationEvents/{eventId}` (`status: 'pending'`).
  - `.github/workflows/notifications-worker.yml` runs `scripts/notifications_worker.mjs` every 15 minutes via Google Cloud Workload Identity Federation (`google-github-actions/auth@v2`) and sends push notifications using **FCM HTTP v1** (`firebase-admin` `messaging()`), plus generates scheduled return reminders.
- **DEV and PROD Separation**:
  - `.github/workflows/ci-deploy.yml` deploys `develop` -> `dev` GitHub Environment (`FIREBASE_PROJECT_ID` for dev) and `main` -> `prod` GitHub Environment (`FIREBASE_PROJECT_ID` for prod).

---

## 3. Firestore Security Rules Audit Matrix

> **Important**: The Firebase Admin SDK (used by `scripts/notifications_worker.mjs` and any trusted backend) **bypasses** Firestore Security Rules.

| Collection / Path | Read | Create | Update | Delete | Mutable Fields / Permitted Transitions |
|---|---|---|---|---|---|
| `users/{userId}` | Owner or Super Admin | Owner (`uid == userId`, no `isSuperAdmin`) | Owner (`uid`, `isSuperAdmin`, `createdAt` immutable; `activeSocietyId` only to valid society) | `false` | `displayName`, `photoUrl`, `email`, `activeSocietyId`, `updatedAt` |
| `users/{userId}/preferences/{societyId}` | Owner | Owner | Owner | Owner | `pinnedModuleIds`, `hiddenModuleIds`, `favoriteCategories`, `moduleNotifications`, `updatedAt` |
| `societyJoinCodes/{joinCode}` | `get` if authenticated; `list: false` | Authenticated (`createdByUid == auth.uid`, `approvalStatus == 'pending'`) | Super Admin only (`approved` / `rejected`) | `false` | `approvalStatus` (Super Admin only) |
| `societies/{societyId}` | Super Admin, member, or `createdByUid` | Authenticated (`createdByUid == auth.uid`, `approvalStatus == 'pending'`) | Super Admin only | `false` | `approvalStatus`, `reviewedByUid`, `approvedAt`, `reviewedAt`, `rejectionReason` |
| `societies/{societyId}/members/{memberId}` | Active society member, owner, or Super Admin | Super Admin (initial `society_admin`), or owner self-joining (`role: 'resident'`, `membershipStatus: 'pending'`, `permissions: []`) | Society Admin only (`uid`, `joinedAt` immutable) | `false` | `role`, `membershipStatus`, `permissions`, `updatedAt` |
| `societies/{societyId}/settings/modules` | Active society member or Super Admin | Super Admin or Society Admin | Society Admin | `false` | `modules`, `updatedAt` |
| `societies/{societyId}/settings/policies` | Active society member or Super Admin | Super Admin or Society Admin | Society Admin | `false` | `societyDefault`, `modulePolicies`, `categoryPolicies`, `resourceOverrides`, `version`, `updatedAt`, `updatedBy` |
| `societies/{societyId}/settings/permissions` | Active society member or Super Admin | Society Admin | Society Admin | `false` | `roles`, `roleOverrides`, `customRoles`, `updatedAt`, `updatedBy` |
| `societies/{societyId}/settings/subscription` | Active society member or Super Admin | `false` | `false` | `false` | Server-only |
| `societies/{societyId}/resources/{resourceId}` | Active society member | Resource Manager/Admin (or owner for `community_sharing`) | Resource Manager/Admin, owner (`community_sharing`), or active member updating `availableQuantity` by `±1` within `[0, totalQuantity]` | Resource Manager/Admin or `community_sharing` owner | `availableQuantity`, `updatedAt` for borrowing/return |
| `societies/{societyId}/borrowings/{borrowingId}` | Active society member | Active member (`memberId == auth.uid`, `status == 'issued'`, `renewalCount == 0`) | Borrower or Resource Manager/Admin | `false` | `issued -> returned` or `issued -> issued` with `renewalCount + 1 <= 2` |
| `societies/{societyId}/activeBorrowingLocks/{lockId}` | Active society member | Active member (`memberId == auth.uid`) | `false` | Borrower or Resource Manager/Admin | Lock lifecycle only |
| `societies/{societyId}/bookings/{bookingId}` | Active society member | Active member (`memberId == auth.uid`, `status == 'confirmed'`, `startTime < endTime`) | Booking owner or Resource Manager/Admin (`resourceId`, `memberId`, `startTime`, `endTime`, `createdAt` immutable) | `false` | `status` in `['confirmed', 'checked_in', 'cancelled', 'no_show']` |
| `societies/{societyId}/bookingSlotLocks/{lockId}` | Active society member | Active member (`memberId == auth.uid`) | `false` | Booking owner or Resource Manager/Admin | Lock lifecycle only |
| `societies/{societyId}/purchaseCampaigns/{campaignId}` | Active society member | Organizer or Admin (`status == 'interest'`, `organizerUid == auth.uid`) | Organizer/Admin (`organizerUid`, `createdAt` immutable) | `false` | `interest -> confirmation -> quoting -> voting -> finalized -> approved -> ordered -> completed -> cancelled` |
| `societies/{societyId}/purchaseCampaigns/{campaignId}/votes/{uid}` | Active society member | Active member (`uid == auth.uid`) | `false` | `false` | Immutable once cast |
| `societies/{societyId}/vendorQuotations/{quotationId}` | Active society member | Organizer or Admin (`isSelected == false`, `voteCount == 0`) | Active member (`voteCount + 1` only) or Organizer/Admin (`isSelected: true`) | `false` | `voteCount`, `isSelected` |
| `societies/{societyId}/purchaseParticipants/{participantId}` | Active society member | Active member (`uid == auth.uid`, `allocatedAmount == 0`, `paidAmount == 0`, `paymentStatus == 'pending'`) | Organizer/Admin (`allocatedAmount`, `paymentStatus: 'due'`) or owner (`paymentStatus: 'pending_verification'`, `lastClaimContributionId` only) | `false` | Client cannot set `paymentStatus: 'paid'` or `paidAmount` |
| `societies/{societyId}/purchaseOrders/{purchaseId}` | Active society member | Organizer or Admin | `false` | `false` | Immutable |
| `societies/{societyId}/contributions/{contributionId}` | Active society member | Active member (`uid == auth.uid`, `status == 'pending_verification'`, `verifiedByServer == false`, `amount > 0`) | `false` | `false` | Only Admin SDK / trusted backend may set `verifiedByServer: true` or `status: 'paid'` |
| `societies/{societyId}/paymentTransactionLocks/{lockId}` | Active society member | Active member (`uid == auth.uid`) | `false` | `false` | Immutable idempotency lock |
| `societies/{societyId}/auditLogs/{auditId}` | Active society member or Super Admin | Super Admin or active member (`actorUid == auth.uid`, `societyId == societyId`, `timestamp == request.time`) | `false` | `false` | Strictly immutable |
| `notificationEvents/{eventId}` | `false` | Active member of `societyId` (`createdByUid == auth.uid`, `status == 'pending'`, `attempts == 0`) | `false` | `false` | Worker-only via Admin SDK |

---

## 4. Operations That Still Require a Small Trusted Backend

1. **Super Admin Provisioning (`users/{uid}.isSuperAdmin = true`)**: Clients can never grant themselves `isSuperAdmin`; must be set via Firebase Console or a one-off Admin SDK script.
2. **Authoritative Payment Gateway Verification & Reconciliation**: Clients can only create `pending_verification` payment claims. Verifying Razorpay/Stripe/UPI webhook signatures and updating `contributions/{id}` to `verifiedByServer: true, status: 'paid'` (and `purchaseParticipants.paidAmount`) requires a small trusted webhook endpoint (e.g., Cloud Run) or a scheduled GitHub Actions reconciliation script querying the payment gateway API.
3. **Cloud Storage Per-Society Read Isolation**: Cloud Storage Security Rules cannot read Firestore documents (`get()`). Without custom claims, `storage.rules` enforces `request.auth != null`, file size, and MIME types; strict per-society download authorization requires signed URLs from a trusted backend.
4. **Real-Time (< 1 minute) Push Notifications**: GitHub Actions cron runs on a schedule (e.g. every 15 minutes); sub-second push notifications on event creation would require a small event listener or backend trigger.

---

## 5. Migration Plan

1. **Phase 1 (Completed in code)**: Implement Firestore transactions, deterministic lock collections, `notificationEvents` queue, updated `firestore.rules`, `storage.rules`, `firestore.indexes.json`, and GitHub Actions workflows.
2. **Phase 2 (Data & Rules Rollout)**:
   - Deploy `firestore.rules`, `firestore.indexes.json`, and `storage.rules` to `DEV`.
   - Backfill existing `members/{uid}` docs with `role`, `membershipStatus`, `permissions` (rules and `SocietyMember.fromDoc` support both legacy and canonical fields during transition).
   - Configure GitHub Environments (`dev`, `prod`) with Workload Identity Federation (`GCP_WORKLOAD_IDENTITY_PROVIDER`, `GCP_SERVICE_ACCOUNT`, `FIREBASE_PROJECT_ID`).
3. **Phase 3 (Validation & Cleanup)**:
   - Run security rules & concurrency tests against Firebase Emulator Suite.
   - Verify `notifications-worker.yml` dispatches FCM HTTP v1 notifications in `DEV`.
   - Deploy to `PROD` and only then remove `functions/` and `cloud_functions` from `pubspec.yaml` (note: `functions/src/index.ts` is intentionally retained until `DEV`/`PROD` validation completes).
