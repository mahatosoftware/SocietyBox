import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:societybox/core/authorization/permissions.dart';
import 'package:societybox/core/configuration/subscription_plan.dart';
import 'package:societybox/core/design_system/app_theme.dart';
import 'package:societybox/core/providers/core_providers.dart';
import 'package:societybox/core/shared_engines/booking_engine.dart';
import 'package:societybox/core/shared_engines/resource_repository.dart';
import 'package:societybox/core/shared_engines/widgets/shared_booking_module_view.dart';
import 'package:societybox/features/auth/domain/user_session.dart';
import 'package:societybox/features/auth/providers/auth_providers.dart';
import 'package:societybox/features/group_buy/domain/group_buy_entities.dart';
import 'package:societybox/features/group_buy/presentation/group_buy_list_screen.dart';
import 'package:societybox/features/group_buy/providers/group_buy_providers.dart';
import 'package:societybox/features/module_registry/providers/module_registry_providers.dart';

class _MockPermissionEvaluator extends Mock implements PermissionEvaluator {}

class _MockResourceRepository extends Mock implements ResourceRepository {}

class _MockBookingRepository extends Mock implements BookingRepository {}

void main() {
  testWidgets(
      'dismissing GroupBuyListScreen create dialog via back button does not throw',
      (tester) async {
    final mockEvaluator = _MockPermissionEvaluator();
    when(() => mockEvaluator.hasPermission(any())).thenReturn(true);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          groupBuyCampaignsProvider
              .overrideWith((ref) => Stream.value(const <PurchaseCampaign>[])),
          permissionEvaluatorProvider.overrideWithValue(mockEvaluator),
        ],
        child: MaterialApp(
          theme: SbTheme.light(),
          home: const GroupBuyListScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('New Campaign'));
    await tester.pumpAndSettle();
    expect(find.text('New Group Buy Campaign'), findsOneWidget);

    // Simulate system back button while dialog is open.
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();

    expect(find.text('New Group Buy Campaign'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'dismissing SharedBookingModuleView add dialog via back button does not throw',
      (tester) async {
    final mockEvaluator = _MockPermissionEvaluator();
    final mockResourceRepo = _MockResourceRepository();
    final mockBookingRepo = _MockBookingRepository();
    when(() => mockEvaluator.hasPermission(any())).thenReturn(true);
    when(() => mockResourceRepo.watchResources(
          societyId: any(named: 'societyId'),
          moduleId: any(named: 'moduleId'),
        )).thenAnswer((_) => Stream.value(const <SharedResource>[]));
    when(() => mockBookingRepo.watchModuleBookings(
          societyId: any(named: 'societyId'),
          moduleId: any(named: 'moduleId'),
        )).thenAnswer((_) => Stream.value(const <BookingRecord>[]));

    const session = UserSession(
      uid: 'u1',
      email: 'admin@example.com',
      displayName: 'Admin',
      isSuperAdmin: false,
      activeSocietyId: 'soc_1',
      activeSociety: SocietyEntity(
        id: 'soc_1',
        name: 'Sunrise Residency',
        registrationNumber: 'REG-01',
        address: '123 Main St',
        city: 'Pune',
        pinCode: '411001',
        totalFlats: 50,
        joinCode: 'SUN123',
        approvalStatus: SocietyApprovalStatus.approved,
        subscriptionPlan: SubscriptionPlan.premium,
        createdByUid: 'u1',
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          activeSessionProvider.overrideWith((ref) => Stream.value(session)),
          permissionEvaluatorProvider.overrideWithValue(mockEvaluator),
          resourceRepositoryProvider.overrideWithValue(mockResourceRepo),
          bookingRepositoryProvider.overrideWithValue(mockBookingRepo),
        ],
        child: MaterialApp(
          theme: SbTheme.light(),
          home: const SharedBookingModuleView(
            moduleId: 'amenity_booking',
            title: 'Amenity Booking',
            emptyIcon: Icons.event_available,
            categories: ['Clubhouse'],
            managePermission: AppPermissions.amenityManage,
            bookActionLabel: 'Book Slot',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(find.text('Add to Amenity Booking'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();

    expect(find.text('Add to Amenity Booking'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
