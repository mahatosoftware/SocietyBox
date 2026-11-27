# Society Box — Architecture Documentation

**Package:** `in.mahato.societybox`  
**Tagline:** *Everything Your Society Shares, One Box.*

## 1. Architectural Principles

Society Box is a **multi-tenant, modular SaaS platform** built with **Flutter**, **Riverpod**, **GoRouter**, and **Firebase** using **Clean Architecture** and a **feature-first** layout.

- **Zero Monolithic Coupling:** Feature modules (`library`, `sports_equipment`, `amenity_booking`, `group_buy`, `community_pools`, `community_sharing`, `event_equipment`, `community_activities`) never import each other directly.
- **Event-Driven Cross-Module Integration:** Cross-module workflows communicate via `DomainEventBus` (e.g., `PurchaseCompletedEvent` from `group_buy` is optionally consumed by `community_pools` if enabled).
- **3-Gate Module Availability:** A module is visible/accessible to a user **only if**:
  1. **Commercial Entitlement:** The society's subscription plan permits the module (`SubscriptionEntitlement`).
  2. **Society Activation:** The Society Administrator has enabled the module (`societies/{societyId}/settings/modules`).
  3. **User Permission:** The member's role/custom permissions grant at least the module's entry permission (`societies/{societyId}/settings/permissions` + custom claims).
- **Personalization vs. Activation:** Residents can pin or hide enabled modules on their personal dashboard (`users/{uid}/preferences/{societyId}`). Hiding a module does **not** disable it for the society.
- **Server-Side Authority:** Sensitive operations (society approval, custom claims sync, concurrency-safe bookings/borrowings, Group Buy voting/finalization, payment verification, audit logs) are executed and verified in Cloud Functions and enforced by Firestore Security Rules.

## 2. Society Registration & Approval Lifecycle

1. **Society Signup:** Any authenticated user can submit a society registration request (`societies/{societyId}` with `approvalStatus: "pending"`), including society name, registration number, address, city, pin code, total flats, and applicant details.
2. **Pending State:** While `pending`, the applicant sees a dedicated **Registration Status** screen; society modules and resident onboarding are locked.
3. **Platform Review (Super Administrator):** A Super Administrator reviews pending societies in the **Platform Admin** console and either:
   - **Approves** (`approveSociety` Cloud Function): sets `approvalStatus: "approved"`, initializes `settings/modules`, `settings/permissions`, `settings/policies`, assigns `society_admin` role to the applicant, updates Firebase Auth custom claims (`societyId`, `role`, `memberStatus: "active"`), and writes an immutable audit log.
   - **Rejects** (`rejectSociety` Cloud Function): sets `approvalStatus: "rejected"` with `rejectionReason` and notifies the applicant.
4. **Resident Onboarding:** Once approved, residents can join the society via society code/invite and wait for Society Admin approval if required by society policy.

## 3. Project Structure

```text
lib/
  core/
    analytics/         # Firebase Analytics & Crashlytics wrappers
    authentication/    # Firebase Auth + session + claims refresh
    authorization/     # RBAC roles, permissions, PermissionEvaluator
    configuration/     # App config, SaaS subscription entitlements
    database/          # Firestore client, Hive local cache, pagination helpers
    design_system/     # Material 3 light/dark themes, cards, skeletons, empty/error states
    events/            # DomainEventBus + cross-module domain events
    navigation/        # GoRouter dynamic route builder + configurable bottom nav
    notifications/     # FCM + per-module notification preferences
    payments/          # Payment gateway abstraction + server verification contract
    qr/                # QR code generation & mobile_scanner integration
    shared_engines/    # Generic BookingEngine, BorrowingEngine, Rules/PolicyEngine, AuditLogger
  features/
    auth/              # Login, signup, session bootstrap
    society_onboarding/# Society registration, pending status, Super Admin approval, resident join
    module_registry/   # Central ModuleRegistry, ModuleDefinition, dependency resolver
    home/              # Resident Dashboard, Explore, My Activities, Notifications, Profile
    admin_dashboard/   # Society Admin: module activation, resident approvals, roles, analytics, audit logs
    library/           # Module 1: Society Library
    sports_equipment/  # Module 2: Sports Equipment
    amenity_booking/   # Module 3: Amenity Booking
    group_buy/         # Module 4: Group Buy (full workflow + cost splitting + voting)
    community_pools/   # Module 5: Community Pools (shared asset lifecycle)
    community_sharing/ # Module 6: Community Sharing (P2P resident sharing)
    event_equipment/   # Module 7: Event Equipment
    community_activities/ # Module 8: Community Activities
```

Each feature follows:
`data/` (models, datasources, repository impl) → `domain/` (entities, repository interfaces, use cases) → `presentation/` (screens, widgets) → `providers/` (Riverpod) → `routes/` (module `GoRoute`s).
