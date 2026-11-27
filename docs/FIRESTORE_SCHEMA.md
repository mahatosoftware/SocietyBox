# Society Box — Firestore Schema

## Top-Level Collections

- `users/{userId}` — User profile (`uid`, `email`, `displayName`, `activeSocietyId`, `isSuperAdmin`, `createdAt`).
  - `users/{userId}/preferences/{societyId}` — Personal dashboard preferences (`pinnedModuleIds`, `hiddenModuleIds`, `favoriteCategories`, `moduleNotifications`).
- `societies/{societyId}` — Society registration & status (`name`, `registrationNumber`, `address`, `city`, `pinCode`, `totalFlats`, `joinCode`, `approvalStatus`, `subscriptionPlan`, `createdByUid`, `reviewedByUid`, `rejectionReason`, `createdAt`, `approvedAt`).

## Multi-Tenant Society Subcollections (`societies/{societyId}/...`)

- `members/{memberId}` — `uid`, `displayName`, `flatNumber`, `roleId`, `customPermissions[]`, `status` (`pending|active|suspended`), `joinedAt`.
- `settings/modules` — Map of `moduleId -> { enabled, displayOrder, settings, updatedAt, updatedBy }`.
- `settings/permissions` — Custom role definitions & permission overrides.
- `settings/policies` — Policy hierarchy (`societyDefault`, `modulePolicies`, `categoryPolicies`, `resourceOverrides`, `version`).
- `settings/subscription` — Commercial plan & entitled module IDs.
- `resources/{resourceId}` — Shared catalogue for Library, Sports, Amenities, Event Equipment, Activities (`moduleId`, `category`, `title`, `description`, `totalQuantity`, `availableQuantity`, `status`, `qrCode`, `metadata`).
- `bookings/{bookingId}` — Amenity & Event reservations (`resourceId`, `moduleId`, `memberId`, `flatNumber`, `startTime`, `endTime`, `status`, `policySnapshot`, `idempotencyKey`).
- `borrowings/{borrowingId}` — Library, Sports, Pool, Sharing loans (`resourceId`, `moduleId`, `memberId`, `status`, `issuedAt`, `dueAt`, `returnedAt`, `conditionOnIssue`, `conditionOnReturn`, `lateFee`, `policySnapshot`).
- `groups/{groupId}` — Community Pools (`name`, `description`, `ownershipType`, `poolBalance`, `memberIds[]`, `policy`, `status`).
- `purchaseCampaigns/{campaignId}` — Group Buy campaigns (`title`, `category`, `estimatedBudget`, `minParticipants`, `maxParticipants`, `interestDeadline`, `confirmationDeadline`, `status`, `organizerUid`, `votingPolicy`, `allocationModel`, `finalizedSnapshot`).
  - `purchaseCampaigns/{campaignId}/interests/{uid}` — `response` (`interested|maybe|not_interested`), `quantity`, `preferredProduct`, `comment`.
  - `purchaseCampaigns/{campaignId}/votes/{uid}` — Immutable vote record.
- `purchaseParticipants/{participantId}` — Confirmed participants (`campaignId`, `uid`, `flatNumber`, `units`, `weight`, `allocatedAmount`, `paidAmount`, `paymentStatus`).
- `vendorQuotations/{quotationId}` — Vendor quotes (`campaignId`, `vendorName`, `items[]`, `gstAmount`, `deliveryCharge`, `discount`, `warranty`, `deliveryDays`, `pdfUrl`, `isSelected`).
- `purchaseOrders/{purchaseId}` — Locked finalized purchase order & invoice reconciliation.
- `contributions/{contributionId}` — Immutable payment/contribution ledger (`moduleId`, `referenceId`, `uid`, `amount`, `gatewayRef`, `status`, `verifiedByServer`, `createdAt`).
- `assets/{assetId}` — Registered shared assets (`poolId`, `name`, `ownershipType`, `condition`, `status`, `qrCode`, `purchaseValue`, `depreciationRate`).
- `damageReports/{reportId}` — Damage/loss/dispute reports (`assetId`, `moduleId`, `reportedByUid`, `severity`, `description`, `repairCost`, `status`).
- `maintenance/{maintenanceId}` — Repair & maintenance logs.
- `auditLogs/{auditId}` — Immutable server-written audit trail (`actorUid`, `action`, `moduleId`, `targetPath`, `metadata`, `timestamp`).
