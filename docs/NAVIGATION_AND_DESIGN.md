# Society Box — Navigation & Shared Design System

## 1. Navigation Architecture (GoRouter)

- **Unauthenticated:** `/auth/login`, `/auth/signup`
- **Society Onboarding:** `/onboarding/choice`, `/onboarding/register-society`, `/onboarding/join-society`, `/onboarding/pending-approval`
- **Platform Super Admin:** `/super-admin/approvals`
- **Main Shell (Bottom Navigation — Configurable):**
  1. `/home` — Personalized Resident Dashboard (pinned modules, active borrowings, upcoming bookings, pending payments, open Group Buy polls)
  2. `/explore` — Only society-enabled & user-permitted modules
  3. `/activities` — My Activities (borrowings, bookings, Group Buy participations, sharing requests)
  4. `/notifications` — Per-module notifications & preference toggles
  5. `/profile` — Profile, Dashboard Customization (pin/hide modules), Society Admin entry (if authorized), Logout
- **Lazy Module Routes (`/modules/...`):**
  - Guarded by `ModuleAccessGuard(moduleId)` checking all 3 gates (Subscription + Society Enabled + User Permission).
  - `/modules/library`, `/modules/sports`, `/modules/amenities`, `/modules/group-buy`, `/modules/community-pools`, `/modules/sharing`, `/modules/events`, `/modules/activities`, `/admin`.

## 2. Shared Design System (Material 3)

- **Themes:** Light & Dark `ThemeData` with `ColorScheme.fromSeed(seedColor: Color(0xFF1B5E20))` (deep emerald/forest green + warm amber/slate accents), clean typography, 16px rounded cards, consistent 4/8/12/16/24px spacing scale.
- **Reusable Components (`lib/core/design_system/`):**
  - `SbCard`, `SbModuleTile`, `SbStatusBadge`
  - `SbSkeletonList` (shimmer-free clean animated placeholder skeletons)
  - `SbEmptyState`, `SbErrorState` (with retry callback)
  - `SbOfflineBanner` (offline-aware indicator)
  - `SbConfirmDialog`, `SbQrDisplaySheet`, `SbQrScannerScreen`
