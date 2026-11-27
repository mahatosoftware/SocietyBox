import 'package:flutter_test/flutter_test.dart';
import 'package:societybox/features/group_buy/domain/cost_splitting_engine.dart';
import 'package:societybox/features/group_buy/domain/group_buy_entities.dart';

void main() {
  const engine = CostSplittingEngine();

  group('CostSplittingEngine', () {
    test('equal split reconciles exact paise remainder', () {
      final shares = engine.allocate(
        model: CostAllocationModel.equal,
        totalAmount: 100.0,
        sponsorshipAmount: 0,
        discountAmount: 0,
        participants: const [
          ParticipantShareInput(participantId: 'p1'),
          ParticipantShareInput(participantId: 'p2'),
          ParticipantShareInput(participantId: 'p3'),
        ],
      );

      final sum = shares.values.fold<double>(0, (a, b) => a + b);
      expect((sum * 100).round(), 10000);
      expect(shares['p1'], 33.34);
      expect(shares['p2'], 33.33);
      expect(shares['p3'], 33.33);
    });

    test('item-based split allocates proportionally to units', () {
      final shares = engine.allocate(
        model: CostAllocationModel.itemBased,
        totalAmount: 400.0,
        sponsorshipAmount: 50.0,
        discountAmount: 50.0,
        participants: const [
          ParticipantShareInput(participantId: 'p1', units: 1),
          ParticipantShareInput(participantId: 'p2', units: 2),
        ],
      );

      expect(shares['p1'], 100.0);
      expect(shares['p2'], 200.0);
    });

    test('flat-based split divides per flat even with multiple members', () {
      final shares = engine.allocate(
        model: CostAllocationModel.flatBased,
        totalAmount: 200.0,
        sponsorshipAmount: 0,
        discountAmount: 0,
        participants: const [
          ParticipantShareInput(participantId: 'p1', flatNumber: 'A-101'),
          ParticipantShareInput(participantId: 'p2', flatNumber: 'A-101'),
          ParticipantShareInput(participantId: 'p3', flatNumber: 'B-202'),
        ],
      );

      expect(shares['p1'], 50.0);
      expect(shares['p2'], 50.0);
      expect(shares['p3'], 100.0);
    });

    test('sponsor model sets resident contributions to 0', () {
      final shares = engine.allocate(
        model: CostAllocationModel.sponsor,
        totalAmount: 5000.0,
        sponsorshipAmount: 0,
        discountAmount: 0,
        participants: const [
          ParticipantShareInput(participantId: 'p1'),
        ],
      );

      expect(shares['p1'], 0.0);
    });
  });
}
