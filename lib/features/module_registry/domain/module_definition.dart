import 'package:equatable/equatable.dart';
import 'package:societybox/core/configuration/subscription_plan.dart';

/// Canonical module identifiers.
class ModuleIds {
  ModuleIds._();

  static const String library = 'library';
  static const String sportsEquipment = 'sports_equipment';
  static const String amenityBooking = 'amenity_booking';
  static const String groupBuy = 'group_buy';
}

/// Static metadata registered in the central ModuleRegistry.
class ModuleDefinition extends Equatable {
  const ModuleDefinition({
    required this.moduleId,
    required this.name,
    required this.description,
    required this.iconName,
    required this.version,
    required this.routePath,
    required this.entryPermission,
    required this.requiredPermissions,
    required this.optionalDependencies,
    required this.minimumPlan,
    required this.availableFeatures,
    this.defaultConfig = const {},
  });

  final String moduleId;
  final String name;
  final String description;
  final String iconName;
  final int version;
  final String routePath;
  final String entryPermission;
  final List<String> requiredPermissions;
  final List<String> optionalDependencies;
  final SubscriptionPlan minimumPlan;
  final List<String> availableFeatures;
  final Map<String, dynamic> defaultConfig;

  @override
  List<Object?> get props => [moduleId, version, routePath, minimumPlan];
}

/// Society-level runtime module configuration stored at
/// `societies/{societyId}/settings/modules`.
class SocietyModuleConfig extends Equatable {
  const SocietyModuleConfig({
    required this.moduleId,
    required this.enabled,
    required this.displayOrder,
    this.settings = const {},
  });

  final String moduleId;
  final bool enabled;
  final int displayOrder;
  final Map<String, dynamic> settings;

  factory SocietyModuleConfig.fromMap(String moduleId, Map<String, dynamic> map) {
    return SocietyModuleConfig(
      moduleId: moduleId,
      enabled: map['enabled'] as bool? ?? false,
      displayOrder: (map['displayOrder'] as num?)?.toInt() ?? 99,
      settings: (map['settings'] as Map<String, dynamic>?) ?? const {},
    );
  }

  Map<String, dynamic> toMap() => {
        'enabled': enabled,
        'displayOrder': displayOrder,
        'settings': settings,
      };

  SocietyModuleConfig copyWith({
    bool? enabled,
    int? displayOrder,
    Map<String, dynamic>? settings,
  }) {
    return SocietyModuleConfig(
      moduleId: moduleId,
      enabled: enabled ?? this.enabled,
      displayOrder: displayOrder ?? this.displayOrder,
      settings: settings ?? this.settings,
    );
  }

  @override
  List<Object?> get props => [moduleId, enabled, displayOrder, settings];
}

/// Individual resident preferences stored at
/// `users/{uid}/preferences/{societyId}`.
/// Hiding a module here never disables it for the society.
class ResidentPreferences extends Equatable {
  const ResidentPreferences({
    this.pinnedModuleIds = const [],
    this.hiddenModuleIds = const [],
    this.favoriteCategories = const [],
    this.moduleNotifications = const {},
  });

  final List<String> pinnedModuleIds;
  final List<String> hiddenModuleIds;
  final List<String> favoriteCategories;
  final Map<String, bool> moduleNotifications;

  factory ResidentPreferences.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const ResidentPreferences();
    final rawNotifs = map['moduleNotifications'] as Map<String, dynamic>? ?? {};
    return ResidentPreferences(
      pinnedModuleIds: (map['pinnedModuleIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      hiddenModuleIds: (map['hiddenModuleIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      favoriteCategories: (map['favoriteCategories'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      moduleNotifications: rawNotifs.map(
        (k, v) => MapEntry(k, v as bool? ?? true),
      ),
    );
  }

  Map<String, dynamic> toMap() => {
        'pinnedModuleIds': pinnedModuleIds,
        'hiddenModuleIds': hiddenModuleIds,
        'favoriteCategories': favoriteCategories,
        'moduleNotifications': moduleNotifications,
      };

  ResidentPreferences copyWith({
    List<String>? pinnedModuleIds,
    List<String>? hiddenModuleIds,
    List<String>? favoriteCategories,
    Map<String, bool>? moduleNotifications,
  }) {
    return ResidentPreferences(
      pinnedModuleIds: pinnedModuleIds ?? this.pinnedModuleIds,
      hiddenModuleIds: hiddenModuleIds ?? this.hiddenModuleIds,
      favoriteCategories: favoriteCategories ?? this.favoriteCategories,
      moduleNotifications: moduleNotifications ?? this.moduleNotifications,
    );
  }

  @override
  List<Object?> get props => [
        pinnedModuleIds,
        hiddenModuleIds,
        favoriteCategories,
        moduleNotifications,
      ];
}

/// Resolved module ready for navigation and UI rendering.
class ResolvedModule extends Equatable {
  const ResolvedModule({
    required this.definition,
    required this.config,
    required this.isPinned,
    required this.isHiddenByResident,
  });

  final ModuleDefinition definition;
  final SocietyModuleConfig config;
  final bool isPinned;
  final bool isHiddenByResident;

  @override
  List<Object?> get props => [definition, config, isPinned, isHiddenByResident];
}
