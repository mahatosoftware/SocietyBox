import 'package:societybox/core/authorization/permissions.dart';
import 'package:societybox/core/configuration/subscription_plan.dart';
import 'package:societybox/features/module_registry/domain/module_definition.dart';

/// Central Module Registry holding all 8 Society Box feature modules and
/// resolving 3-gate availability (Entitlement + Society Activation + RBAC).
class ModuleRegistry {
  ModuleRegistry._();

  static const List<ModuleDefinition> allModules = [
    ModuleDefinition(
      moduleId: ModuleIds.library,
      name: 'Society Library',
      description: 'Book catalogue, reservations, issue/return, renewals & exchanges.',
      iconName: 'menu_book',
      version: 1,
      routePath: '/modules/library',
      entryPermission: AppPermissions.libraryView,
      requiredPermissions: [
        AppPermissions.libraryView,
        AppPermissions.libraryManageBooks,
        AppPermissions.libraryIssue,
        AppPermissions.libraryReturn,
        AppPermissions.libraryApproveReservation,
      ],
      optionalDependencies: [],
      minimumPlan: SubscriptionPlan.free,
      availableFeatures: [
        'catalogue',
        'reservations',
        'renewals',
        'waiting_list',
        'late_fees',
        'book_exchange',
      ],
    ),
    ModuleDefinition(
      moduleId: ModuleIds.sportsEquipment,
      name: 'Sports Equipment',
      description: 'Borrow rackets, balls, bats, board games with QR tracking.',
      iconName: 'sports_tennis',
      version: 1,
      routePath: '/modules/sports',
      entryPermission: AppPermissions.sportsView,
      requiredPermissions: [
        AppPermissions.sportsView,
        AppPermissions.sportsBorrow,
        AppPermissions.sportsManage,
        AppPermissions.sportsIssue,
        AppPermissions.sportsReturn,
      ],
      optionalDependencies: [],
      minimumPlan: SubscriptionPlan.free,
      availableFeatures: [
        'catalogue',
        'borrowing',
        'qr_checkout',
        'condition_tracking',
      ],
    ),
    ModuleDefinition(
      moduleId: ModuleIds.amenityBooking,
      name: 'Amenity Booking',
      description: 'Reserve clubhouse, courts, pool, gym, party & community halls.',
      iconName: 'event_available',
      version: 1,
      routePath: '/modules/amenities',
      entryPermission: AppPermissions.amenityView,
      requiredPermissions: [
        AppPermissions.amenityView,
        AppPermissions.amenityBook,
        AppPermissions.amenityManage,
        AppPermissions.amenityApprove,
      ],
      optionalDependencies: [],
      minimumPlan: SubscriptionPlan.free,
      availableFeatures: [
        'calendar',
        'time_slots',
        'approvals',
        'qr_checkin',
        'no_show_tracking',
      ],
    ),
    ModuleDefinition(
      moduleId: ModuleIds.groupBuy,
      name: 'Group Buy',
      description: 'Collective purchases, vendor quotes, voting & cost splitting.',
      iconName: 'shopping_bag',
      version: 1,
      routePath: '/modules/group-buy',
      entryPermission: AppPermissions.groupBuyView,
      requiredPermissions: [
        AppPermissions.groupBuyView,
        AppPermissions.groupBuyCreate,
        AppPermissions.groupBuyManage,
        AppPermissions.groupBuyVote,
        AppPermissions.groupBuyApprovePurchase,
        AppPermissions.groupBuyRecordPayment,
        AppPermissions.groupBuyManageRefunds,
      ],
      optionalDependencies: [],
      minimumPlan: SubscriptionPlan.basic,
      availableFeatures: [
        'campaigns',
        'interest_polls',
        'vendor_quotations',
        'voting',
        'cost_splitting',
        'payment_tracking',
        'reconciliation',
      ],
    ),
  ];

  static ModuleDefinition? byId(String moduleId) {
    for (final module in allModules) {
      if (module.moduleId == moduleId) return module;
    }
    return null;
  }

  /// Resolves modules that pass all 3 gates:
  /// 1. Subscription plan entitlement
  /// 2. Society activation (`enabled == true`)
  /// 3. Resident permission (`entryPermission`)
  static List<ResolvedModule> resolveActiveModules({
    required SubscriptionEntitlement entitlement,
    required Map<String, SocietyModuleConfig> societyConfigs,
    required PermissionEvaluator permissions,
    required ResidentPreferences residentPrefs,
  }) {
    final resolved = <ResolvedModule>[];
    for (var i = 0; i < allModules.length; i++) {
      final def = allModules[i];
      final entitled = entitlement.isModuleEntitled(
        moduleId: def.moduleId,
        minimumPlan: def.minimumPlan,
      );
      if (!entitled) continue;

      final config = societyConfigs[def.moduleId] ??
          SocietyModuleConfig(
            moduleId: def.moduleId,
            enabled: false,
            displayOrder: i,
          );
      if (!config.enabled) continue;

      if (!permissions.hasPermission(def.entryPermission)) continue;

      resolved.add(
        ResolvedModule(
          definition: def,
          config: config,
          isPinned: residentPrefs.pinnedModuleIds.contains(def.moduleId),
          isHiddenByResident:
              residentPrefs.hiddenModuleIds.contains(def.moduleId),
        ),
      );
    }

    resolved.sort(
      (a, b) => a.config.displayOrder.compareTo(b.config.displayOrder),
    );
    return resolved;
  }
}
