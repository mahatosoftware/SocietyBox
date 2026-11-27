# Society Box — Permission & RBAC Architecture

## 1. Roles

1. `super_admin` — Platform operator (approves/rejects society registrations, manages SaaS plans).
2. `society_admin` — Full control within their society (module activation, resident approval, role assignment, policies).
3. `module_admin` — Administrative access scoped to specific assigned modules.
4. `resource_manager` — Manages catalogues, inventory, issue/return, and condition checks.
5. `facility_manager` — Manages amenities, time slots, bookings, and maintenance.
6. `group_organizer` — Creates and manages Group Buy campaigns and Community Pools.
7. `security_desk` — Verifies QR check-ins, asset gate passes, and issue/return handoffs.
8. `resident` — Standard resident permissions (view, borrow, book, participate, vote, pay).
9. `family_member` — Linked household member with configurable borrowing/booking limits.
10. `accountant` — Verifies invoices, payment reconciliations, refunds, and financial audit trails.

## 2. Granular Module Permissions

- **Library:** `library.view`, `library.manage_books`, `library.issue`, `library.return`, `library.approve_reservation`
- **Sports Equipment:** `sports.view`, `sports.borrow`, `sports.manage`, `sports.issue`, `sports.return`
- **Amenity Booking:** `amenity.view`, `amenity.book`, `amenity.manage`, `amenity.approve`
- **Group Buy:** `group_buy.view`, `group_buy.create`, `group_buy.manage`, `group_buy.invite`, `group_buy.vote`, `group_buy.approve_purchase`, `group_buy.record_payment`, `group_buy.manage_refunds`
- **Community Pools:** `community_pool.view`, `community_pool.create`, `community_pool.manage_members`, `community_pool.manage_funds`, `community_pool.manage_assets`, `community_pool.manage_damage`
- **Community Sharing:** `sharing.view`, `sharing.list_item`, `sharing.borrow`, `sharing.manage`
- **Event Equipment:** `event_equipment.view`, `event_equipment.book`, `event_equipment.manage`, `event_equipment.issue`
- **Community Activities:** `activities.view`, `activities.join`, `activities.manage`
- **Society Admin:** `society.manage_modules`, `society.manage_members`, `society.manage_roles`, `society.manage_policies`, `society.view_audit_logs`

## 3. Enforcement Layers

1. **Client UI & GoRouter Guards:** `PermissionEvaluator` hides unauthorized modules/actions and blocks unauthorized routes.
2. **Cloud Functions:** Every callable function verifies `context.auth.token` claims (`societyId`, `role`, `memberStatus`) and Firestore member permissions before mutating state.
3. **Firestore Security Rules:** Enforces tenant isolation (`societyId` claim == path `societyId`), active membership, and immutable financial/audit records.
