import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

enum CostAllocationModel {
  equal('equal', 'Equal Contribution'),
  custom('custom', 'Custom Contribution'),
  itemBased('item_based', 'Item-Based'),
  weighted('weighted', 'Weighted'),
  flatBased('flat_based', 'Flat-Based'),
  sponsor('sponsor', 'Sponsor Funded'),
  partialSponsor('partial_sponsor', 'Partial Sponsorship');

  const CostAllocationModel(this.id, this.label);
  final String id;
  final String label;

  static CostAllocationModel fromId(String? id) {
    return CostAllocationModel.values.firstWhere(
      (e) => e.id == id,
      orElse: () => CostAllocationModel.equal,
    );
  }
}

class PurchaseCampaign extends Equatable {
  const PurchaseCampaign({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.estimatedBudget,
    required this.minParticipants,
    required this.maxParticipants,
    required this.status,
    required this.organizerUid,
    required this.allocationModel,
    this.votingPolicy = 'simple_majority',
    this.selectedQuotationId,
    this.actualAmount,
    this.payeeUid,
    this.payeeName,
    this.payeePaymentDetails,
    this.createdAt,
  });

  final String id;
  final String title;
  final String description;
  final String category;
  final double estimatedBudget;
  final int minParticipants;
  final int maxParticipants;
  final String status; // interest | confirmation | voting | finalized | completed
  final String organizerUid;
  final CostAllocationModel allocationModel;
  final String votingPolicy;
  final String? selectedQuotationId;
  final double? actualAmount;
  final String? payeeUid;
  final String? payeeName;
  final String? payeePaymentDetails;
  final DateTime? createdAt;

  factory PurchaseCampaign.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const <String, dynamic>{};
    return PurchaseCampaign(
      id: doc.id,
      title: d['title'] as String? ?? '',
      description: d['description'] as String? ?? '',
      category: d['category'] as String? ?? 'General',
      estimatedBudget: (d['estimatedBudget'] as num?)?.toDouble() ?? 0,
      minParticipants: (d['minParticipants'] as num?)?.toInt() ?? 2,
      maxParticipants: (d['maxParticipants'] as num?)?.toInt() ?? 100,
      status: d['status'] as String? ?? 'interest',
      organizerUid: d['organizerUid'] as String? ?? '',
      allocationModel: CostAllocationModel.fromId(d['allocationModel'] as String?),
      votingPolicy: d['votingPolicy'] as String? ?? 'simple_majority',
      selectedQuotationId: d['selectedQuotationId'] as String?,
      actualAmount: (d['actualAmount'] as num?)?.toDouble(),
      payeeUid: d['payeeUid'] as String?,
      payeeName: d['payeeName'] as String?,
      payeePaymentDetails: d['payeePaymentDetails'] as String?,
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  @override
  List<Object?> get props => [
        id,
        title,
        status,
        estimatedBudget,
        allocationModel,
        payeeUid,
        payeeName,
        payeePaymentDetails,
      ];
}

class VendorQuotation extends Equatable {
  const VendorQuotation({
    required this.id,
    required this.campaignId,
    required this.vendorName,
    required this.baseTotal,
    required this.gstAmount,
    required this.deliveryCharge,
    required this.discount,
    required this.warranty,
    required this.deliveryDays,
    required this.isSelected,
    this.voteCount = 0,
  });

  final String id;
  final String campaignId;
  final String vendorName;
  final double baseTotal;
  final double gstAmount;
  final double deliveryCharge;
  final double discount;
  final String warranty;
  final int deliveryDays;
  final bool isSelected;
  final int voteCount;

  double get netTotal => baseTotal + gstAmount + deliveryCharge - discount;

  factory VendorQuotation.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const <String, dynamic>{};
    return VendorQuotation(
      id: doc.id,
      campaignId: d['campaignId'] as String? ?? '',
      vendorName: d['vendorName'] as String? ?? '',
      baseTotal: (d['baseTotal'] as num?)?.toDouble() ?? 0,
      gstAmount: (d['gstAmount'] as num?)?.toDouble() ?? 0,
      deliveryCharge: (d['deliveryCharge'] as num?)?.toDouble() ?? 0,
      discount: (d['discount'] as num?)?.toDouble() ?? 0,
      warranty: d['warranty'] as String? ?? 'Standard',
      deliveryDays: (d['deliveryDays'] as num?)?.toInt() ?? 7,
      isSelected: d['isSelected'] as bool? ?? false,
      voteCount: (d['voteCount'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  List<Object?> get props => [id, campaignId, vendorName, netTotal, isSelected, voteCount];
}

class PurchaseParticipant extends Equatable {
  const PurchaseParticipant({
    required this.id,
    required this.campaignId,
    required this.uid,
    required this.displayName,
    required this.flatNumber,
    required this.units,
    required this.weight,
    required this.allocatedAmount,
    required this.paidAmount,
    required this.paymentStatus,
  });

  final String id;
  final String campaignId;
  final String uid;
  final String displayName;
  final String flatNumber;
  final int units;
  final double weight;
  final double allocatedAmount;
  final double paidAmount;
  final String paymentStatus; // pending | partial | paid | refunded

  factory PurchaseParticipant.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const <String, dynamic>{};
    return PurchaseParticipant(
      id: doc.id,
      campaignId: d['campaignId'] as String? ?? '',
      uid: d['uid'] as String? ?? '',
      displayName: d['displayName'] as String? ?? '',
      flatNumber: d['flatNumber'] as String? ?? '',
      units: (d['units'] as num?)?.toInt() ?? 1,
      weight: (d['weight'] as num?)?.toDouble() ?? 1,
      allocatedAmount: (d['allocatedAmount'] as num?)?.toDouble() ?? 0,
      paidAmount: (d['paidAmount'] as num?)?.toDouble() ?? 0,
      paymentStatus: d['paymentStatus'] as String? ?? 'pending',
    );
  }

  @override
  List<Object?> get props => [id, uid, allocatedAmount, paidAmount, paymentStatus];
}
