# Society Box — Domain Model & Module Registry

## 1. Core Entities

- **Society (`SocietyEntity`):** `id`, `name`, `registrationNumber`, `address`, `city`, `pinCode`, `totalFlats`, `approvalStatus` (`pending | approved | rejected | suspended`), `subscriptionPlan` (`free | basic | premium | enterprise`), `createdByUid`, `reviewedByUid`, `rejectionReason`, `createdAt`, `approvedAt`.
- **Member (`SocietyMember`):** `uid`, `societyId`, `displayName`, `email`, `phone`, `flatNumber`, `block`, `roleId`, `customPermissions`, `status` (`pending | active | suspended`), `joinedAt`.
- **ModuleDefinition (`ModuleDefinition`):** `moduleId`, `name`, `description`, `iconName`, `version`, `routePath`, `entryPermission`, `requiredPermissions`, `optionalDependencies`, `minimumPlan`, `availableFeatures`, `defaultConfig`.
- **SocietyModuleConfig (`SocietyModuleConfig`):** `moduleId`, `enabled`, `displayOrder`, `settings` (Map), `updatedAt`, `updatedBy`.
- **ResidentPreferences (`ResidentPreferences`):** `pinnedModuleIds`, `hiddenModuleIds`, `favoriteCategories`, `moduleNotifications` (Map<String, bool>), `bottomNavOrder`.

## 2. Central Module Registry & Dependency Rules

| Module ID | Name | Route | Min Plan | Optional Dependencies |
| :--- | :--- | :--- | :--- | :--- |
| `library` | Society Library | `/modules/library` | `free` | `borrowing_engine` (core) |
| `sports_equipment` | Sports Equipment | `/modules/sports` | `free` | `borrowing_engine` (core) |
| `amenity_booking` | Amenity Booking | `/modules/amenities` | `free` | `booking_engine` (core) |
| `group_buy` | Group Buy | `/modules/group-buy` | `basic` | `community_pools` (optional asset handoff) |
| `community_pools` | Community Pools | `/modules/community-pools` | `basic` | `borrowing_engine` (core) |
| `community_sharing` | Community Sharing | `/modules/sharing` | `free` | `borrowing_engine` (core) |
| `event_equipment` | Event Equipment | `/modules/events` | `basic` | `booking_engine` (core) |
| `community_activities` | Community Activities | `/modules/activities` | `free` | `booking_engine` (core) |

### Dependency Resolution Rules
1. Core engines (`booking_engine`, `borrowing_engine`, `rules_engine`, `audit_logger`, `payment_service`) are **always available** in `lib/core/` and are not toggleable modules.
2. **Optional cross-module dependencies** (e.g., `group_buy` → `community_pools`) are resolved at runtime via `ModuleRegistry.isModuleEnabled('community_pools')` and `DomainEventBus`.
3. Disabling `community_pools` **never** blocks `group_buy` from completing a purchase; the asset transfer step is simply omitted.
4. Adding a new module requires only:
   - Creating `lib/features/<new_module>/` implementing `FeatureModule`.
   - Registering its `ModuleDefinition` in `ModuleRegistry`.
   - Adding its permissions to `PermissionCatalog`.
