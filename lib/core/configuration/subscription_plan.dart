/// SaaS commercial subscription tiers, kept separate from operational society
/// module activation settings.
enum SubscriptionPlan {
  free('free', 'Free Plan', 0),
  basic('basic', 'Basic Plan', 1),
  premium('premium', 'Premium Plan', 2),
  enterprise('enterprise', 'Enterprise Plan', 3);

  const SubscriptionPlan(this.id, this.label, this.tierOrder);

  final String id;
  final String label;
  final int tierOrder;

  static SubscriptionPlan fromId(String? id) {
    return SubscriptionPlan.values.firstWhere(
      (p) => p.id == id,
      orElse: () => SubscriptionPlan.free,
    );
  }

  bool satisfies(SubscriptionPlan minimumRequired) {
    return tierOrder >= minimumRequired.tierOrder;
  }
}

/// Evaluates commercial module entitlements for a society.
class SubscriptionEntitlement {
  const SubscriptionEntitlement({
    required this.plan,
    this.explicitlyEntitledModuleIds = const [],
  });

  final SubscriptionPlan plan;
  final List<String> explicitlyEntitledModuleIds;

  bool isModuleEntitled({
    required String moduleId,
    required SubscriptionPlan minimumPlan,
  }) {
    if (explicitlyEntitledModuleIds.contains(moduleId)) {
      return true;
    }
    return plan.satisfies(minimumPlan);
  }
}
