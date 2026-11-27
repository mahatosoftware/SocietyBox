import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';
import 'package:societybox/core/authorization/permissions.dart';
import 'package:societybox/core/configuration/subscription_plan.dart';

enum SocietyApprovalStatus {
  pending('pending', 'Pending Approval'),
  approved('approved', 'Approved'),
  rejected('rejected', 'Rejected'),
  suspended('suspended', 'Suspended');

  const SocietyApprovalStatus(this.id, this.label);
  final String id;
  final String label;

  static SocietyApprovalStatus fromId(String? id) {
    return SocietyApprovalStatus.values.firstWhere(
      (s) => s.id == id,
      orElse: () => SocietyApprovalStatus.pending,
    );
  }
}

class SocietyEntity extends Equatable {
  const SocietyEntity({
    required this.id,
    required this.name,
    required this.registrationNumber,
    required this.address,
    required this.city,
    required this.pinCode,
    required this.totalFlats,
    required this.joinCode,
    required this.approvalStatus,
    required this.subscriptionPlan,
    required this.createdByUid,
    this.rejectionReason,
    this.createdAt,
    this.approvedAt,
  });

  final String id;
  final String name;
  final String registrationNumber;
  final String address;
  final String city;
  final String pinCode;
  final int totalFlats;
  final String joinCode;
  final SocietyApprovalStatus approvalStatus;
  final SubscriptionPlan subscriptionPlan;
  final String createdByUid;
  final String? rejectionReason;
  final DateTime? createdAt;
  final DateTime? approvedAt;

  factory SocietyEntity.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const <String, dynamic>{};
    return SocietyEntity(
      id: doc.id,
      name: d['name'] as String? ?? '',
      registrationNumber: d['registrationNumber'] as String? ?? '',
      address: d['address'] as String? ?? '',
      city: d['city'] as String? ?? '',
      pinCode: d['pinCode'] as String? ?? '',
      totalFlats: (d['totalFlats'] as num?)?.toInt() ?? 0,
      joinCode: d['joinCode'] as String? ?? '',
      approvalStatus:
          SocietyApprovalStatus.fromId(d['approvalStatus'] as String?),
      subscriptionPlan:
          SubscriptionPlan.fromId(d['subscriptionPlan'] as String?),
      createdByUid: d['createdByUid'] as String? ?? '',
      rejectionReason: d['rejectionReason'] as String?,
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
      approvedAt: (d['approvedAt'] as Timestamp?)?.toDate(),
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        approvalStatus,
        subscriptionPlan,
        joinCode,
        rejectionReason,
      ];
}

class SocietyMember extends Equatable {
  const SocietyMember({
    required this.uid,
    required this.societyId,
    required this.displayName,
    required this.email,
    required this.flatNumber,
    required this.role,
    required this.membershipStatus,
    this.permissions = const [],
    this.joinedAt,
    this.updatedAt,
  });

  final String uid;
  final String societyId;
  final String displayName;
  final String email;
  final String flatNumber;
  final SocietyRole role;
  final String membershipStatus; // pending | active | suspended
  final List<String> permissions;
  final DateTime? joinedAt;
  final DateTime? updatedAt;

  /// Alias retained for existing UI callers.
  String get status => membershipStatus;

  /// Alias retained for existing UI callers.
  List<String> get customPermissions => permissions;

  bool get isActive => membershipStatus == 'active';

  factory SocietyMember.fromDoc(
    String societyId,
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final d = doc.data() ?? const <String, dynamic>{};
    final rawRole = d['role'] as String? ?? d['roleId'] as String? ?? 'resident';
    final rawStatus =
        d['membershipStatus'] as String? ?? d['status'] as String? ?? 'pending';
    final rawPermissions =
        (d['permissions'] as List<dynamic>?) ?? (d['customPermissions'] as List<dynamic>?);
    return SocietyMember(
      uid: doc.id,
      societyId: societyId,
      displayName: d['displayName'] as String? ?? '',
      email: d['email'] as String? ?? '',
      flatNumber: d['flatNumber'] as String? ?? '',
      role: SocietyRole.fromId(rawRole),
      membershipStatus: rawStatus,
      permissions:
          rawPermissions?.map((e) => e.toString()).toList() ?? const [],
      joinedAt: (d['joinedAt'] as Timestamp?)?.toDate(),
      updatedAt: (d['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  @override
  List<Object?> get props =>
      [uid, societyId, flatNumber, role, membershipStatus, permissions];
}

class UserSession extends Equatable {
  const UserSession({
    required this.uid,
    required this.email,
    required this.displayName,
    required this.isSuperAdmin,
    this.activeSocietyId,
    this.activeSociety,
    this.member,
  });

  final String uid;
  final String email;
  final String displayName;
  final bool isSuperAdmin;
  final String? activeSocietyId;
  final SocietyEntity? activeSociety;
  final SocietyMember? member;

  bool get hasSociety => activeSocietyId != null && activeSociety != null;
  bool get isSocietyApproved =>
      activeSociety?.approvalStatus == SocietyApprovalStatus.approved;
  bool get isMemberActive => member?.isActive ?? false;

  @override
  List<Object?> get props => [
        uid,
        email,
        displayName,
        isSuperAdmin,
        activeSocietyId,
        activeSociety,
        member,
      ];
}
