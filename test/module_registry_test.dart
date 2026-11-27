import 'package:flutter_test/flutter_test.dart';
import 'package:societybox/core/authorization/permissions.dart';
import 'package:societybox/core/configuration/subscription_plan.dart';
import 'package:societybox/features/module_registry/data/module_registry.dart';
import 'package:societybox/features/module_registry/domain/module_definition.dart';

void main() {
  group('ModuleRegistry 3-gate resolution', () {
    test('free plan excludes basic-tier modules even if enabled', () {
      final resolved = ModuleRegistry.resolveActiveModules(
        entitlement: const SubscriptionEntitlement(plan: SubscriptionPlan.free),
        societyConfigs: const {
          ModuleIds.library: SocietyModuleConfig(
            moduleId: ModuleIds.library,
            enabled: true,
            displayOrder: 0,
          ),
          ModuleIds.groupBuy: SocietyModuleConfig(
            moduleId: ModuleIds.groupBuy,
            enabled: true,
            displayOrder: 1,
          ),
        },
        permissions: const PermissionEvaluator(role: SocietyRole.resident),
        residentPrefs: const ResidentPreferences(),
      );

      expect(resolved.map((m) => m.definition.moduleId), [ModuleIds.library]);
    });

    test('group_buy works independently when disabled in society config', () {
      final resolved = ModuleRegistry.resolveActiveModules(
        entitlement: const SubscriptionEntitlement(plan: SubscriptionPlan.basic),
        societyConfigs: const {
          ModuleIds.groupBuy: SocietyModuleConfig(
            moduleId: ModuleIds.groupBuy,
            enabled: true,
            displayOrder: 0,
          ),
          ModuleIds.amenityBooking: SocietyModuleConfig(
            moduleId: ModuleIds.amenityBooking,
            enabled: false,
            displayOrder: 1,
          ),
        },
        permissions: const PermissionEvaluator(role: SocietyRole.resident),
        residentPrefs: const ResidentPreferences(),
      );

      expect(resolved.map((m) => m.definition.moduleId), [ModuleIds.groupBuy]);
    });

    test('resident hiding a module marks isHiddenByResident without disabling', () {
      final resolved = ModuleRegistry.resolveActiveModules(
        entitlement: const SubscriptionEntitlement(plan: SubscriptionPlan.basic),
        societyConfigs: const {
          ModuleIds.library: SocietyModuleConfig(
            moduleId: ModuleIds.library,
            enabled: true,
            displayOrder: 0,
          ),
        },
        permissions: const PermissionEvaluator(role: SocietyRole.resident),
        residentPrefs: const ResidentPreferences(
          hiddenModuleIds: [ModuleIds.library],
        ),
      );

      expect(resolved.length, 1);
      expect(resolved.first.config.enabled, isTrue);
      expect(resolved.first.isHiddenByResident, isTrue);
    });
  });
}
