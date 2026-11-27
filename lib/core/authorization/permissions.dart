/// All 10 standard RBAC roles in Society Box.
enum SocietyRole {
  superAdmin('super_admin', 'Super Administrator'),
  societyAdmin('society_admin', 'Society Administrator'),
  moduleAdmin('module_admin', 'Module Administrator'),
  resourceManager('resource_manager', 'Resource Manager'),
  facilityManager('facility_manager', 'Facility Manager'),
  groupOrganizer('group_organizer', 'Group Organizer'),
  securityDesk('security_desk', 'Security Desk Staff'),
  resident('resident', 'Resident'),
  familyMember('family_member', 'Family Member'),
  accountant('accountant', 'Accountant');

  const SocietyRole(this.id, this.label);

  final String id;
  final String label;

  static SocietyRole fromId(String id) {
    return SocietyRole.values.firstWhere(
      (r) => r.id == id,
      orElse: () => SocietyRole.resident,
    );
  }
}

/// Granular module-specific permission constants.
class AppPermissions {
  AppPermissions._();

  // Society Admin
  static const String societyManageModules = 'society.manage_modules';
  static const String societyManageMembers = 'society.manage_members';
  static const String societyManageRoles = 'society.manage_roles';
  static const String societyManagePolicies = 'society.manage_policies';
  static const String societyViewAuditLogs = 'society.view_audit_logs';

  // Library
  static const String libraryView = 'library.view';
  static const String libraryManageBooks = 'library.manage_books';
  static const String libraryIssue = 'library.issue';
  static const String libraryReturn = 'library.return';
  static const String libraryApproveReservation = 'library.approve_reservation';

  // Sports Equipment
  static const String sportsView = 'sports.view';
  static const String sportsBorrow = 'sports.borrow';
  static const String sportsManage = 'sports.manage';
  static const String sportsIssue = 'sports.issue';
  static const String sportsReturn = 'sports.return';

  // Amenity Booking
  static const String amenityView = 'amenity.view';
  static const String amenityBook = 'amenity.book';
  static const String amenityManage = 'amenity.manage';
  static const String amenityApprove = 'amenity.approve';

  // Group Buy
  static const String groupBuyView = 'group_buy.view';
  static const String groupBuyCreate = 'group_buy.create';
  static const String groupBuyManage = 'group_buy.manage';
  static const String groupBuyInvite = 'group_buy.invite';
  static const String groupBuyVote = 'group_buy.vote';
  static const String groupBuyApprovePurchase = 'group_buy.approve_purchase';
  static const String groupBuyRecordPayment = 'group_buy.record_payment';
  static const String groupBuyManageRefunds = 'group_buy.manage_refunds';
}

/// Default permission sets mapped to each standard role.
class RoleCatalog {
  RoleCatalog._();

  static const Set<String> _residentDefaults = {
    AppPermissions.libraryView,
    AppPermissions.sportsView,
    AppPermissions.sportsBorrow,
    AppPermissions.amenityView,
    AppPermissions.amenityBook,
    AppPermissions.groupBuyView,
    AppPermissions.groupBuyCreate,
    AppPermissions.groupBuyVote,
  };

  static final Map<SocietyRole, Set<String>> defaultPermissions = {
    SocietyRole.superAdmin: {'*'},
    SocietyRole.societyAdmin: {'*'},
    SocietyRole.moduleAdmin: {
      ..._residentDefaults,
      AppPermissions.libraryManageBooks,
      AppPermissions.libraryIssue,
      AppPermissions.libraryReturn,
      AppPermissions.libraryApproveReservation,
      AppPermissions.sportsManage,
      AppPermissions.sportsIssue,
      AppPermissions.sportsReturn,
      AppPermissions.amenityManage,
      AppPermissions.amenityApprove,
    },
    SocietyRole.resourceManager: {
      ..._residentDefaults,
      AppPermissions.libraryManageBooks,
      AppPermissions.libraryIssue,
      AppPermissions.libraryReturn,
      AppPermissions.sportsManage,
      AppPermissions.sportsIssue,
      AppPermissions.sportsReturn,
    },
    SocietyRole.facilityManager: {
      ..._residentDefaults,
      AppPermissions.amenityManage,
      AppPermissions.amenityApprove,
    },
    SocietyRole.groupOrganizer: {
      ..._residentDefaults,
      AppPermissions.groupBuyManage,
      AppPermissions.groupBuyInvite,
      AppPermissions.groupBuyApprovePurchase,
    },
    SocietyRole.securityDesk: {
      AppPermissions.libraryView,
      AppPermissions.libraryIssue,
      AppPermissions.libraryReturn,
      AppPermissions.sportsView,
      AppPermissions.sportsIssue,
      AppPermissions.sportsReturn,
      AppPermissions.amenityView,
    },
    SocietyRole.resident: _residentDefaults,
    SocietyRole.familyMember: {
      AppPermissions.libraryView,
      AppPermissions.sportsView,
      AppPermissions.sportsBorrow,
      AppPermissions.amenityView,
      AppPermissions.amenityBook,
    },
    SocietyRole.accountant: {
      ..._residentDefaults,
      AppPermissions.groupBuyRecordPayment,
      AppPermissions.groupBuyManageRefunds,
      AppPermissions.societyViewAuditLogs,
    },
  };
}

/// Evaluates whether a user has a given permission based on role, custom roles,
/// and per-member permission overrides.
class PermissionEvaluator {
  const PermissionEvaluator({
    required this.role,
    this.customPermissions = const [],
    this.rolePermissionOverrides = const {},
    this.isSuperAdmin = false,
  });

  final SocietyRole role;
  final List<String> customPermissions;
  final Map<String, List<String>> rolePermissionOverrides;
  final bool isSuperAdmin;

  bool hasPermission(String permission) {
    if (isSuperAdmin) return true;
    final base = rolePermissionOverrides[role.id]?.toSet() ??
        RoleCatalog.defaultPermissions[role] ??
        const <String>{};
    if (base.contains('*')) return true;
    return base.contains(permission) || customPermissions.contains(permission);
  }

  bool hasAny(Iterable<String> permissions) =>
      permissions.any((p) => hasPermission(p));

  bool get canAccessAdminDashboard => hasAny(const [
        AppPermissions.societyManageModules,
        AppPermissions.societyManageMembers,
        AppPermissions.societyManageRoles,
        AppPermissions.societyManagePolicies,
        AppPermissions.societyViewAuditLogs,
        AppPermissions.libraryManageBooks,
        AppPermissions.sportsManage,
        AppPermissions.amenityManage,
        AppPermissions.groupBuyManage,
      ]);
}
