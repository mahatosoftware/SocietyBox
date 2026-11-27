import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:societybox/core/providers/core_providers.dart';
import 'package:societybox/features/auth/providers/auth_providers.dart';
import 'package:societybox/features/group_buy/data/group_buy_repository.dart';
import 'package:societybox/features/group_buy/domain/cost_splitting_engine.dart';
import 'package:societybox/features/group_buy/domain/group_buy_entities.dart';

final groupBuyRepositoryProvider = Provider<GroupBuyRepository>((ref) {
  return GroupBuyRepository(
    firestore: ref.watch(firestoreProvider),
    auth: ref.watch(firebaseAuthProvider),
    eventBus: ref.watch(domainEventBusProvider),
    notificationQueue: ref.watch(notificationQueueServiceProvider),
  );
});

final costSplittingEngineProvider = Provider<CostSplittingEngine>((ref) {
  return const CostSplittingEngine();
});

final groupBuyCampaignsProvider = StreamProvider<List<PurchaseCampaign>>((ref) {
  final session = ref.watch(activeSessionProvider).value;
  if (session == null || session.activeSocietyId == null) {
    return Stream.value(const []);
  }
  return ref
      .watch(groupBuyRepositoryProvider)
      .watchCampaigns(session.activeSocietyId!);
});

final groupBuyQuotationsProvider =
    StreamProvider.family<List<VendorQuotation>, String>((ref, campaignId) {
  final session = ref.watch(activeSessionProvider).value;
  if (session == null || session.activeSocietyId == null) {
    return Stream.value(const []);
  }
  return ref
      .watch(groupBuyRepositoryProvider)
      .watchQuotations(session.activeSocietyId!, campaignId);
});

final groupBuyParticipantsProvider =
    StreamProvider.family<List<PurchaseParticipant>, String>((ref, campaignId) {
  final session = ref.watch(activeSessionProvider).value;
  if (session == null || session.activeSocietyId == null) {
    return Stream.value(const []);
  }
  return ref
      .watch(groupBuyRepositoryProvider)
      .watchParticipants(session.activeSocietyId!, campaignId);
});

final groupBuyInterestsProvider =
    StreamProvider.family<Map<String, String>, String>((ref, campaignId) {
  final session = ref.watch(activeSessionProvider).value;
  if (session == null || session.activeSocietyId == null) {
    return Stream.value(const {});
  }
  return ref
      .watch(groupBuyRepositoryProvider)
      .watchInterests(session.activeSocietyId!, campaignId);
});

final shareCampaignDataProvider =
    Provider<Future<ShareResult> Function(ShareParams)>((ref) {
  return SharePlus.instance.share;
});
