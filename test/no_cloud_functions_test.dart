import 'package:flutter_test/flutter_test.dart';
import 'package:societybox/core/audit/audit_log_helper.dart';
import 'package:societybox/core/payments/payment_service.dart';
import 'package:societybox/core/shared_engines/booking_engine.dart';
import 'package:societybox/core/shared_engines/borrowing_engine.dart';

void main() {
  group('No-Cloud-Functions deterministic IDs & helpers', () {
    test('Booking slot lock IDs detect overlapping windows', () {
      final slotAStart = DateTime.utc(2026, 11, 26, 10, 0);
      final slotAEnd = DateTime.utc(2026, 11, 26, 11, 0);
      final slotBStart = DateTime.utc(2026, 11, 26, 10, 30);
      final slotBEnd = DateTime.utc(2026, 11, 26, 11, 30);

      final locksA = FirebaseBookingRepository.computeSlotLockIds(
        'clubhouse_1',
        slotAStart,
        slotAEnd,
      );
      final locksB = FirebaseBookingRepository.computeSlotLockIds(
        'clubhouse_1',
        slotBStart,
        slotBEnd,
      );

      expect(locksA.length, 2);
      expect(locksB.length, 2);
      expect(locksA.toSet().intersection(locksB.toSet()), isNotEmpty);
    });

    test('Booking slot lock IDs do not collide for adjacent slots', () {
      final slotAStart = DateTime.utc(2026, 11, 26, 10, 0);
      final slotAEnd = DateTime.utc(2026, 11, 26, 11, 0);
      final slotBStart = DateTime.utc(2026, 11, 26, 11, 0);
      final slotBEnd = DateTime.utc(2026, 11, 26, 12, 0);

      final locksA = FirebaseBookingRepository.computeSlotLockIds(
        'clubhouse_1',
        slotAStart,
        slotAEnd,
      );
      final locksB = FirebaseBookingRepository.computeSlotLockIds(
        'clubhouse_1',
        slotBStart,
        slotBEnd,
      );

      expect(locksA.toSet().intersection(locksB.toSet()), isEmpty);
    });

    test('Borrowing active lock ID is deterministic per resource and member', () {
      expect(
        FirebaseBorrowingRepository.activeLockId('book_1', 'user_1'),
        'book_1_user_1',
      );
    });

    test('Payment transaction reference sanitization normalizes unsafe chars', () {
      expect(
        PaymentService.sanitizeTransactionRef('UPI/1234/abc-99 '),
        'UPI_1234_abc-99',
      );
    });

    test('AuditLogHelper builds immutable payload with required fields', () {
      final entry = AuditLogHelper.buildEntry(
        actorUid: 'admin_1',
        societyId: 'soc_1',
        action: 'member.updated',
        moduleId: 'admin',
        targetEntity: 'societies/soc_1/members/u_2',
        previousValue: {'role': 'resident'},
        newValue: {'role': 'module_admin'},
      );

      expect(entry['actorUid'], 'admin_1');
      expect(entry['societyId'], 'soc_1');
      expect(entry['action'], 'member.updated');
      expect(entry['targetEntity'], 'societies/soc_1/members/u_2');
      expect(entry['previousValue'], {'role': 'resident'});
      expect(entry['newValue'], {'role': 'module_admin'});
      expect(entry.containsKey('timestamp'), isTrue);
    });
  });
}
