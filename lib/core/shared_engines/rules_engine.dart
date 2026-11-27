import 'package:equatable/equatable.dart';

/// Configurable policy parameters shared across Library, Sports, Amenities,
/// Community Pools, Event Equipment, and Community Sharing.
class ResourcePolicy extends Equatable {
  const ResourcePolicy({
    this.version = 1,
    this.maxConcurrentItems = 2,
    this.maxBookingHours = 2,
    this.advanceBookingDays = 14,
    this.issueDurationDays = 7,
    this.maxRenewals = 1,
    this.requiresApproval = false,
    this.depositAmount = 0,
    this.latePenaltyPerDay = 10,
    this.cancellationWindowHours = 4,
    this.noShowPenalty = 0,
    this.allowedRoles = const [],
  });

  final int version;
  final int maxConcurrentItems;
  final int maxBookingHours;
  final int advanceBookingDays;
  final int issueDurationDays;
  final int maxRenewals;
  final bool requiresApproval;
  final double depositAmount;
  final double latePenaltyPerDay;
  final int cancellationWindowHours;
  final double noShowPenalty;
  final List<String> allowedRoles;

  factory ResourcePolicy.fromMap(Map<String, dynamic>? map, {int version = 1}) {
    if (map == null) return ResourcePolicy(version: version);
    return ResourcePolicy(
      version: (map['version'] as num?)?.toInt() ?? version,
      maxConcurrentItems: (map['maxConcurrentItems'] as num?)?.toInt() ?? 2,
      maxBookingHours: (map['maxBookingHours'] as num?)?.toInt() ?? 2,
      advanceBookingDays: (map['advanceBookingDays'] as num?)?.toInt() ?? 14,
      issueDurationDays: (map['issueDurationDays'] as num?)?.toInt() ?? 7,
      maxRenewals: (map['maxRenewals'] as num?)?.toInt() ?? 1,
      requiresApproval: map['requiresApproval'] as bool? ?? false,
      depositAmount: (map['depositAmount'] as num?)?.toDouble() ?? 0,
      latePenaltyPerDay: (map['latePenaltyPerDay'] as num?)?.toDouble() ?? 10,
      cancellationWindowHours:
          (map['cancellationWindowHours'] as num?)?.toInt() ?? 4,
      noShowPenalty: (map['noShowPenalty'] as num?)?.toDouble() ?? 0,
      allowedRoles: (map['allowedRoles'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
    );
  }

  Map<String, dynamic> toMap() => {
        'version': version,
        'maxConcurrentItems': maxConcurrentItems,
        'maxBookingHours': maxBookingHours,
        'advanceBookingDays': advanceBookingDays,
        'issueDurationDays': issueDurationDays,
        'maxRenewals': maxRenewals,
        'requiresApproval': requiresApproval,
        'depositAmount': depositAmount,
        'latePenaltyPerDay': latePenaltyPerDay,
        'cancellationWindowHours': cancellationWindowHours,
        'noShowPenalty': noShowPenalty,
        'allowedRoles': allowedRoles,
      };

  ResourcePolicy mergeOverride(Map<String, dynamic>? override) {
    if (override == null || override.isEmpty) return this;
    return ResourcePolicy(
      version: (override['version'] as num?)?.toInt() ?? version,
      maxConcurrentItems:
          (override['maxConcurrentItems'] as num?)?.toInt() ?? maxConcurrentItems,
      maxBookingHours:
          (override['maxBookingHours'] as num?)?.toInt() ?? maxBookingHours,
      advanceBookingDays:
          (override['advanceBookingDays'] as num?)?.toInt() ?? advanceBookingDays,
      issueDurationDays:
          (override['issueDurationDays'] as num?)?.toInt() ?? issueDurationDays,
      maxRenewals: (override['maxRenewals'] as num?)?.toInt() ?? maxRenewals,
      requiresApproval:
          override['requiresApproval'] as bool? ?? requiresApproval,
      depositAmount:
          (override['depositAmount'] as num?)?.toDouble() ?? depositAmount,
      latePenaltyPerDay:
          (override['latePenaltyPerDay'] as num?)?.toDouble() ?? latePenaltyPerDay,
      cancellationWindowHours:
          (override['cancellationWindowHours'] as num?)?.toInt() ??
              cancellationWindowHours,
      noShowPenalty:
          (override['noShowPenalty'] as num?)?.toDouble() ?? noShowPenalty,
      allowedRoles: (override['allowedRoles'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          allowedRoles,
    );
  }

  @override
  List<Object?> get props => [
        version,
        maxConcurrentItems,
        maxBookingHours,
        advanceBookingDays,
        issueDurationDays,
        maxRenewals,
        requiresApproval,
        depositAmount,
        latePenaltyPerDay,
        cancellationWindowHours,
        noShowPenalty,
        allowedRoles,
      ];
}

/// Evaluates policy inheritance:
/// Society Default -> Module Policy -> Category Policy -> Resource Override.
class RulesEngine {
  const RulesEngine();

  ResourcePolicy resolve({
    required Map<String, dynamic> policySettingsDoc,
    required String moduleId,
    String? category,
    Map<String, dynamic>? resourceOverride,
  }) {
    final version = (policySettingsDoc['version'] as num?)?.toInt() ?? 1;
    var resolved = ResourcePolicy.fromMap(
      policySettingsDoc['societyDefault'] as Map<String, dynamic>?,
      version: version,
    );

    final modulePolicies =
        policySettingsDoc['modulePolicies'] as Map<String, dynamic>?;
    if (modulePolicies != null && modulePolicies[moduleId] is Map<String, dynamic>) {
      resolved = resolved.mergeOverride(
        modulePolicies[moduleId] as Map<String, dynamic>,
      );
    }

    if (category != null) {
      final categoryPolicies =
          policySettingsDoc['categoryPolicies'] as Map<String, dynamic>?;
      final key = '$moduleId:$category';
      if (categoryPolicies != null &&
          categoryPolicies[key] is Map<String, dynamic>) {
        resolved = resolved.mergeOverride(
          categoryPolicies[key] as Map<String, dynamic>,
        );
      }
    }

    if (resourceOverride != null) {
      resolved = resolved.mergeOverride(resourceOverride);
    }

    return resolved;
  }
}
