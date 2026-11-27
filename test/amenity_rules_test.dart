import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:societybox/core/design_system/app_theme.dart';
import 'package:societybox/core/shared_engines/amenity_rules.dart';
import 'package:societybox/core/shared_engines/booking_engine.dart';
import 'package:societybox/core/shared_engines/resource_repository.dart';
import 'package:societybox/core/shared_engines/widgets/amenity_rules_editor_dialog.dart';

void main() {
  group('AmenityRules serialization', () {
    test('round-trips all 5 rule categories through metadata map', () {
      const rules = AmenityRules(
        activeResidentsOnly: true,
        preventOverlapping: true,
        requiresConfirmation: true,
        allowMaintenanceBlock: true,
        window: BookingWindowRules(
          advanceBookingDays: 3,
          minAdvanceMinutes: 45,
          maxAdvanceDays: 30,
          allowSameDayBooking: false,
          bookingOpeningHour: 7,
          bookingClosingHour: 22,
          allowedWeekdays: [1, 2, 3, 4, 5],
          allowHolidays: false,
          bookingPeriodType: 'fixed_calendar',
        ),
        limits: BookingLimitRules(
          maxBookingsPerDay: 2,
          maxBookingsPerWeek: 4,
          maxBookingsPerMonth: 12,
          maxActiveFutureBookings: 3,
          maxDurationMinutes: 120,
          maxTotalHoursPerWeek: 6,
          maxBookingsPerHousehold: 3,
          allowConsecutiveSlots: true,
          minGapMinutes: 60,
          limitScope: 'household',
        ),
        slot: SlotDurationRules(
          slotDurationMinutes: 30,
          minDurationMinutes: 30,
          maxDurationMinutes: 120,
          allowCustomDuration: true,
          allowConsecutiveSlots: true,
          bufferMinutes: 15,
          weekdayStartHour: 6,
          weekdayEndHour: 22,
          weekendStartHour: 7,
          weekendEndHour: 23,
          seasonalSchedule: 'summer',
          allowRecurringBookings: true,
        ),
        eligibility: EligibilityRules(
          approvedResidentsOnly: true,
          residentType: 'owners_only',
          eligibleBlocks: ['A', 'B'],
          minAge: 16,
          allowFamilyMembers: true,
          allowGuests: true,
          maxGuestsPerBooking: 3,
          requireDuesPaid: true,
          restrictOutstandingPenalties: true,
          requireAdminApprovalForExceptions: true,
        ),
        cancellation: CancellationNoShowRules(
          cancellationCutoffHours: 6,
          cancellationFee: 50,
          maxCancellationsPerMonth: 2,
          noShowGraceMinutes: 15,
          noShowPenalty: 100,
          autoCancelIfNotCheckedIn: true,
          noShowRestrictionThreshold: 2,
          noShowRestrictionDays: 14,
          refundPolicy: 'partial',
          allowAdminOverride: true,
        ),
      );

      final restored = AmenityRules.fromResourceMetadata({
        'amenityRules': rules.toMap(),
      });
      expect(restored, rules);
    });
  });

  group('AmenityRulesValidator', () {
    const validator = AmenityRulesValidator();
    // Wednesday 10:00 AM
    final baseNow = DateTime(2026, 11, 25, 10, 0);

    test('rejects inactive or unapproved residents and ineligible blocks', () {
      const rules = AmenityRules(
        eligibility: EligibilityRules(
          residentType: 'owners_only',
          eligibleBlocks: ['Tower A'],
          requireDuesPaid: true,
          restrictOutstandingPenalties: true,
          allowGuests: true,
          maxGuestsPerBooking: 2,
        ),
      );

      expect(
        validator.validateBooking(
          rules: rules,
          resourceId: 'r1',
          memberId: 'u1',
          startTime: baseNow.add(const Duration(hours: 2)),
          endTime: baseNow.add(const Duration(hours: 3)),
          existingBookings: const [],
          now: baseNow,
          isMemberActive: false,
        ),
        'Only active residents can book this amenity.',
      );

      expect(
        validator.validateBooking(
          rules: rules,
          resourceId: 'r1',
          memberId: 'u1',
          startTime: baseNow.add(const Duration(hours: 2)),
          endTime: baseNow.add(const Duration(hours: 3)),
          existingBookings: const [],
          now: baseNow,
          residentType: 'tenant',
        ),
        'This amenity is restricted to owners only.',
      );

      expect(
        validator.validateBooking(
          rules: rules,
          resourceId: 'r1',
          memberId: 'u1',
          startTime: baseNow.add(const Duration(hours: 2)),
          endTime: baseNow.add(const Duration(hours: 3)),
          existingBookings: const [],
          now: baseNow,
          memberBlock: 'Tower B',
        ),
        'Your block/tower is not eligible for this amenity.',
      );

      expect(
        validator.validateBooking(
          rules: rules,
          resourceId: 'r1',
          memberId: 'u1',
          startTime: baseNow.add(const Duration(hours: 2)),
          endTime: baseNow.add(const Duration(hours: 3)),
          existingBookings: const [],
          now: baseNow,
          memberBlock: 'Tower A',
          guestCount: 4,
        ),
        'Maximum 2 guests allowed per booking.',
      );
    });

    test('enforces booking window, maintenance blocks, and daily limits', () {
      const rules = AmenityRules(
        window: BookingWindowRules(
          minAdvanceMinutes: 30,
          maxAdvanceDays: 7,
          allowSameDayBooking: false,
        ),
        limits: BookingLimitRules(maxBookingsPerDay: 1),
      );

      // Same-day rejected
      expect(
        validator.validateBooking(
          rules: rules,
          resourceId: 'r1',
          memberId: 'u1',
          startTime: baseNow.add(const Duration(hours: 2)),
          endTime: baseNow.add(const Duration(hours: 3)),
          existingBookings: const [],
          now: baseNow,
        ),
        'Same-day bookings are not allowed for this amenity.',
      );

      // Maintenance block rejected
      final tomorrowStart = DateTime(2026, 11, 26, 11, 0);
      final tomorrowEnd = DateTime(2026, 11, 26, 12, 0);
      final maintenance = BookingRecord(
        id: 'm1',
        resourceId: 'r1',
        resourceTitle: 'Tennis Court',
        moduleId: 'amenity_booking',
        memberId: 'admin',
        memberName: 'Admin',
        startTime: tomorrowStart,
        endTime: tomorrowEnd,
        status: 'maintenance',
      );
      expect(
        validator.validateBooking(
          rules: rules,
          resourceId: 'r1',
          memberId: 'u1',
          startTime: tomorrowStart,
          endTime: tomorrowEnd,
          existingBookings: [maintenance],
          now: baseNow,
        ),
        'Selected slot is blocked for maintenance.',
      );
    });

    test('enforces cancellation cutoff unless admin override is allowed', () {
      const rules = AmenityRules(
        cancellation: CancellationNoShowRules(
          cancellationCutoffHours: 4,
          allowAdminOverride: true,
        ),
      );
      final booking = BookingRecord(
        id: 'b1',
        resourceId: 'r1',
        resourceTitle: 'Clubhouse',
        moduleId: 'amenity_booking',
        memberId: 'u1',
        memberName: 'Asha',
        startTime: baseNow.add(const Duration(hours: 2)),
        endTime: baseNow.add(const Duration(hours: 3)),
        status: 'confirmed',
      );

      expect(
        validator.validateCancellation(
          rules: rules,
          booking: booking,
          memberBookings: [booking],
          now: baseNow,
          isAdmin: false,
        ),
        'Cancellations must be made at least 4 hours before the slot.',
      );

      expect(
        validator.validateCancellation(
          rules: rules,
          booking: booking,
          memberBookings: [booking],
          now: baseNow,
          isAdmin: true,
        ),
        isNull,
      );
    });
  });

  group('AmenityRulesEditorDialog', () {
    testWidgets('edits and returns updated AmenityRules on Save', (tester) async {
      AmenityRules? result;
      const resource = SharedResource(
        id: 'r1',
        moduleId: 'amenity_booking',
        category: 'Clubhouse',
        title: 'Main Clubhouse',
        description: 'Party hall',
        totalQuantity: 1,
        availableQuantity: 1,
        status: 'available',
        qrCode: 'r1',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: SbTheme.light(),
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  result = await showDialog<AmenityRules>(
                    context: context,
                    builder: (_) =>
                        const AmenityRulesEditorDialog(resource: resource),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('rule_requires_confirmation')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('save_amenity_rules_button')));
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      expect(result!.requiresConfirmation, isTrue);
    });
  });
}
