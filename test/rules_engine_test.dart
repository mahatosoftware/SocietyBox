import 'package:flutter_test/flutter_test.dart';
import 'package:societybox/core/shared_engines/rules_engine.dart';

void main() {
  const engine = RulesEngine();

  test('RulesEngine resolves Society -> Module -> Category -> Resource hierarchy', () {
    final policyDoc = {
      'version': 3,
      'societyDefault': {
        'maxConcurrentItems': 2,
        'issueDurationDays': 7,
        'latePenaltyPerDay': 10,
      },
      'modulePolicies': {
        'library': {
          'issueDurationDays': 14,
        },
      },
      'categoryPolicies': {
        'library:Academic': {
          'maxConcurrentItems': 4,
        },
      },
    };

    final resolved = engine.resolve(
      policySettingsDoc: policyDoc,
      moduleId: 'library',
      category: 'Academic',
      resourceOverride: const {'latePenaltyPerDay': 25},
    );

    expect(resolved.version, 3);
    expect(resolved.issueDurationDays, 14);
    expect(resolved.maxConcurrentItems, 4);
    expect(resolved.latePenaltyPerDay, 25);
  });
}
