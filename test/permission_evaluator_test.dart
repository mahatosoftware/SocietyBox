import 'package:flutter_test/flutter_test.dart';
import 'package:societybox/core/authorization/permissions.dart';

void main() {
  group('PermissionEvaluator', () {
    test('resident does not receive admin dashboard access by default', () {
      const evaluator = PermissionEvaluator(role: SocietyRole.resident);
      expect(evaluator.hasPermission(AppPermissions.groupBuyView), isTrue);
      expect(evaluator.hasPermission(AppPermissions.societyManageModules), isFalse);
      expect(evaluator.canAccessAdminDashboard, isFalse);
    });

    test('custom permission grants specific access without full admin', () {
      const evaluator = PermissionEvaluator(
        role: SocietyRole.resident,
        customPermissions: [AppPermissions.libraryManageBooks],
      );
      expect(evaluator.hasPermission(AppPermissions.libraryManageBooks), isTrue);
      expect(evaluator.hasPermission(AppPermissions.societyManageModules), isFalse);
      expect(evaluator.canAccessAdminDashboard, isTrue);
    });
  });
}
