import 'package:societybox/features/group_buy/domain/group_buy_entities.dart';

class ParticipantShareInput {
  const ParticipantShareInput({
    required this.participantId,
    this.flatNumber = '',
    this.units = 1,
    this.weight = 1.0,
    this.customAmount = 0.0,
  });

  final String participantId;
  final String flatNumber;
  final int units;
  final double weight;
  final double customAmount;
}

/// Deterministic cost-splitting engine ensuring exact reconciliation
/// (sum of allocated shares == net amount to allocate) down to 2 decimals.
class CostSplittingEngine {
  const CostSplittingEngine();

  Map<String, double> allocate({
    required CostAllocationModel model,
    required double totalAmount,
    required double sponsorshipAmount,
    required double discountAmount,
    required List<ParticipantShareInput> participants,
  }) {
    if (participants.isEmpty) return const {};

    final netPaise =
        ((totalAmount - sponsorshipAmount - discountAmount) * 100).round();
    if (netPaise <= 0 || model == CostAllocationModel.sponsor) {
      return {for (final p in participants) p.participantId: 0.0};
    }

    final rawWeights = <String, double>{};

    switch (model) {
      case CostAllocationModel.equal:
      case CostAllocationModel.partialSponsor:
        for (final p in participants) {
          rawWeights[p.participantId] = 1.0;
        }
      case CostAllocationModel.itemBased:
        for (final p in participants) {
          rawWeights[p.participantId] = (p.units > 0 ? p.units : 1).toDouble();
        }
      case CostAllocationModel.weighted:
        for (final p in participants) {
          rawWeights[p.participantId] = p.weight > 0 ? p.weight : 1.0;
        }
      case CostAllocationModel.custom:
        for (final p in participants) {
          rawWeights[p.participantId] =
              p.customAmount > 0 ? p.customAmount : 0.0;
        }
      case CostAllocationModel.flatBased:
        final flatCounts = <String, int>{};
        for (final p in participants) {
          final flatKey =
              p.flatNumber.isEmpty ? p.participantId : p.flatNumber;
          flatCounts[flatKey] = (flatCounts[flatKey] ?? 0) + 1;
        }
        for (final p in participants) {
          final flatKey =
              p.flatNumber.isEmpty ? p.participantId : p.flatNumber;
          rawWeights[p.participantId] = 1.0 / flatCounts[flatKey]!;
        }
      case CostAllocationModel.sponsor:
        break;
    }

    final weightSum = rawWeights.values.fold<double>(0, (a, b) => a + b);
    if (weightSum <= 0) {
      return {for (final p in participants) p.participantId: 0.0};
    }

    final paiseShares = <String, int>{};
    var allocatedSum = 0;

    for (final p in participants) {
      final share = ((netPaise * (rawWeights[p.participantId] ?? 0)) / weightSum)
          .floor();
      paiseShares[p.participantId] = share;
      allocatedSum += share;
    }

    // Reconcile rounding remainder 1 paisa at a time so total matches exactly.
    var remainder = netPaise - allocatedSum;
    var idx = 0;
    while (remainder > 0) {
      final pid = participants[idx % participants.length].participantId;
      paiseShares[pid] = (paiseShares[pid] ?? 0) + 1;
      remainder--;
      idx++;
    }

    return paiseShares.map((k, v) => MapEntry(k, v / 100.0));
  }
}
