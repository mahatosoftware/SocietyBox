import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';
import 'package:societybox/core/database/firestore_paths.dart';

class SharedResource extends Equatable {
  const SharedResource({
    required this.id,
    required this.moduleId,
    required this.category,
    required this.title,
    required this.description,
    required this.totalQuantity,
    required this.availableQuantity,
    required this.status,
    required this.qrCode,
    this.ownerUid,
    this.metadata = const {},
  });

  final String id;
  final String moduleId;
  final String category;
  final String title;
  final String description;
  final int totalQuantity;
  final int availableQuantity;
  final String status; // available | unavailable | maintenance
  final String qrCode;
  final String? ownerUid;
  final Map<String, dynamic> metadata;

  factory SharedResource.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const <String, dynamic>{};
    return SharedResource(
      id: doc.id,
      moduleId: d['moduleId'] as String? ?? '',
      category: d['category'] as String? ?? 'general',
      title: d['title'] as String? ?? '',
      description: d['description'] as String? ?? '',
      totalQuantity: (d['totalQuantity'] as num?)?.toInt() ?? 1,
      availableQuantity: (d['availableQuantity'] as num?)?.toInt() ?? 1,
      status: d['status'] as String? ?? 'available',
      qrCode: d['qrCode'] as String? ?? doc.id,
      ownerUid: d['ownerUid'] as String?,
      metadata: (d['metadata'] as Map<String, dynamic>?) ?? const {},
    );
  }

  Map<String, dynamic> toMap() => {
        'moduleId': moduleId,
        'category': category,
        'title': title,
        'description': description,
        'totalQuantity': totalQuantity,
        'availableQuantity': availableQuantity,
        'status': status,
        'qrCode': qrCode,
        'ownerUid': ownerUid,
        'metadata': metadata,
        'updatedAt': FieldValue.serverTimestamp(),
      };

  @override
  List<Object?> get props => [
        id,
        moduleId,
        category,
        title,
        totalQuantity,
        availableQuantity,
        status,
      ];
}

abstract class ResourceRepository {
  Stream<List<SharedResource>> watchResources({
    required String societyId,
    required String moduleId,
  });

  Future<String> addResource({
    required String societyId,
    required SharedResource resource,
  });

  Future<void> updateResource({
    required String societyId,
    required SharedResource resource,
  });
}

class FirebaseResourceRepository implements ResourceRepository {
  FirebaseResourceRepository({required this._firestore});

  final FirebaseFirestore _firestore;

  @override
  Stream<List<SharedResource>> watchResources({
    required String societyId,
    required String moduleId,
  }) {
    return FirestorePaths.resources(_firestore, societyId)
        .where('moduleId', isEqualTo: moduleId)
        .orderBy('title')
        .limit(100)
        .snapshots()
        .map((snap) => snap.docs.map(SharedResource.fromDoc).toList());
  }

  @override
  Future<String> addResource({
    required String societyId,
    required SharedResource resource,
  }) async {
    final doc = FirestorePaths.resources(_firestore, societyId).doc();
    await doc.set({
      ...resource.toMap(),
      'qrCode': resource.qrCode.isEmpty ? doc.id : resource.qrCode,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return doc.id;
  }

  @override
  Future<void> updateResource({
    required String societyId,
    required SharedResource resource,
  }) async {
    await FirestorePaths.resources(_firestore, societyId)
        .doc(resource.id)
        .update(resource.toMap());
  }
}
