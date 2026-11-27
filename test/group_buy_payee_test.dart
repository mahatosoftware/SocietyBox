import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:societybox/core/authorization/permissions.dart';
import 'package:societybox/core/configuration/subscription_plan.dart';
import 'package:societybox/core/design_system/app_theme.dart';
import 'package:societybox/features/admin_dashboard/data/admin_repository.dart';
import 'package:societybox/features/auth/domain/user_session.dart';
import 'package:societybox/features/auth/providers/auth_providers.dart';
import 'package:societybox/features/group_buy/data/group_buy_repository.dart';
import 'package:societybox/features/group_buy/domain/group_buy_entities.dart';
import 'package:societybox/features/group_buy/presentation/group_buy_detail_screen.dart';
import 'package:societybox/features/group_buy/providers/group_buy_providers.dart';
import 'package:societybox/features/module_registry/providers/module_registry_providers.dart';

class _MockGroupBuyRepository extends Mock implements GroupBuyRepository {}

class _MockPermissionEvaluator extends Mock implements PermissionEvaluator {}

class _FakePurchaseParticipant extends Fake implements PurchaseParticipant {}

class _FakePurchaseCampaign extends Fake implements PurchaseCampaign {}

void main() {
  setUpAll(() {
    registerFallbackValue(_FakePurchaseParticipant());
    registerFallbackValue(_FakePurchaseCampaign());
  });

  group('GroupBuyDetailScreen Whom to Pay & verification', () {
    late _MockGroupBuyRepository mockRepo;
    late _MockPermissionEvaluator mockEvaluator;
    late List<SocietyMember> members;
    late List<PurchaseParticipant> participants;

    setUp(() {
      mockRepo = _MockGroupBuyRepository();
      mockEvaluator = _MockPermissionEvaluator();
      when(() => mockEvaluator.hasPermission(any())).thenReturn(false);

      members = const [
        SocietyMember(
          uid: 'org_1',
          societyId: 'soc_1',
          displayName: 'Organizer',
          email: 'org@example.com',
          flatNumber: 'A-100',
          role: SocietyRole.resident,
          membershipStatus: 'active',
        ),
        SocietyMember(
          uid: 'payee_1',
          societyId: 'soc_1',
          displayName: 'Treasurer Priya',
          email: 'priya@example.com',
          flatNumber: 'B-201',
          role: SocietyRole.resident,
          membershipStatus: 'active',
        ),
      ];

      participants = const [
        PurchaseParticipant(
          id: 'camp_1_u2',
          campaignId: 'camp_1',
          uid: 'u2',
          displayName: 'Rahul',
          flatNumber: 'A-101',
          units: 1,
          weight: 1,
          allocatedAmount: 1500,
          paidAmount: 0,
          paymentStatus: 'pending_verification',
        ),
        PurchaseParticipant(
          id: 'camp_1_u3',
          campaignId: 'camp_1',
          uid: 'u3',
          displayName: 'Meera',
          flatNumber: 'B-202',
          units: 1,
          weight: 1,
          allocatedAmount: 1500,
          paidAmount: 1500,
          paymentStatus: 'paid',
        ),
      ];
    });

    Widget buildScreen({
      required String currentUid,
      required PurchaseCampaign campaign,
      List<PurchaseParticipant>? overrideParticipants,
    }) {
      final session = UserSession(
        uid: currentUid,
        email: '$currentUid@example.com',
        displayName: currentUid,
        isSuperAdmin: false,
        activeSocietyId: 'soc_1',
        activeSociety: const SocietyEntity(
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
          createdByUid: 'org_1',
        ),
      );

      return ProviderScope(
        overrides: [
          activeSessionProvider.overrideWith((ref) => Stream.value(session)),
          societyMembersProvider.overrideWith((ref) => Stream.value(members)),
          groupBuyCampaignsProvider
              .overrideWith((ref) => Stream.value([campaign])),
          groupBuyQuotationsProvider('camp_1')
              .overrideWith((ref) => Stream.value(const [])),
          groupBuyParticipantsProvider('camp_1').overrideWith(
              (ref) => Stream.value(overrideParticipants ?? participants)),
          groupBuyInterestsProvider('camp_1')
              .overrideWith((ref) => Stream.value(const {})),
          groupBuyRepositoryProvider.overrideWithValue(mockRepo),
          permissionEvaluatorProvider.overrideWithValue(mockEvaluator),
        ],
        child: MaterialApp(
          theme: SbTheme.light(),
          home: const GroupBuyDetailScreen(campaignId: 'camp_1'),
        ),
      );
    }

    testWidgets('organizer can set Whom to Pay member and payment details',
        (tester) async {
      when(
        () => mockRepo.setCampaignPayee(
          societyId: any(named: 'societyId'),
          campaignId: any(named: 'campaignId'),
          payeeUid: any(named: 'payeeUid'),
          payeeName: any(named: 'payeeName'),
          payeePaymentDetails: any(named: 'payeePaymentDetails'),
        ),
      ).thenAnswer((_) async {});

      const campaign = PurchaseCampaign(
        id: 'camp_1',
        title: 'EV Charger Installation',
        description: 'Group buy',
        category: 'Utilities',
        estimatedBudget: 50000,
        minParticipants: 5,
        maxParticipants: 30,
        status: 'finalized',
        organizerUid: 'org_1',
        allocationModel: CostAllocationModel.equal,
      );

      await tester.pumpWidget(
        buildScreen(currentUid: 'org_1', campaign: campaign),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pay to: Not set yet'), findsOneWidget);
      final setBtn = find.byKey(const Key('set_payee_button'));
      await tester.ensureVisible(setBtn);
      await tester.tap(setBtn);
      await tester.pumpAndSettle();

      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Treasurer Priya (B-201)').last);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextField),
        'priya@upi',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      verify(
        () => mockRepo.setCampaignPayee(
          societyId: 'soc_1',
          campaignId: 'camp_1',
          payeeUid: 'payee_1',
          payeeName: 'Treasurer Priya (B-201)',
          payeePaymentDetails: 'priya@upi',
        ),
      ).called(1);
    });

    testWidgets('designated payee can verify unpaid participant payment',
        (tester) async {
      when(
        () => mockRepo.verifyParticipantPayment(
          societyId: any(named: 'societyId'),
          campaignId: any(named: 'campaignId'),
          participant: any(named: 'participant'),
        ),
      ).thenAnswer((_) async {});

      const campaign = PurchaseCampaign(
        id: 'camp_1',
        title: 'EV Charger Installation',
        description: 'Group buy',
        category: 'Utilities',
        estimatedBudget: 50000,
        minParticipants: 5,
        maxParticipants: 30,
        status: 'finalized',
        organizerUid: 'org_1',
        allocationModel: CostAllocationModel.equal,
        payeeUid: 'payee_1',
        payeeName: 'Treasurer Priya (B-201)',
        payeePaymentDetails: 'priya@upi',
      );

      await tester.pumpWidget(
        buildScreen(currentUid: 'payee_1', campaign: campaign),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pay to: Treasurer Priya (B-201)'), findsOneWidget);
      expect(find.text('priya@upi'), findsOneWidget);

      final verifyU2 = find.byKey(const Key('verify_payment_u2'));
      expect(verifyU2, findsOneWidget);
      // Already-paid participant u3 should not show Verify button.
      expect(find.byKey(const Key('verify_payment_u3')), findsNothing);

      await tester.ensureVisible(verifyU2);
      await tester.pumpAndSettle();
      await tester.tap(verifyU2);
      await tester.pumpAndSettle();

      verify(
        () => mockRepo.verifyParticipantPayment(
          societyId: 'soc_1',
          campaignId: 'camp_1',
          participant: participants.first,
        ),
      ).called(1);
    });

    testWidgets('non-payee does not see Verify button', (tester) async {
      const campaign = PurchaseCampaign(
        id: 'camp_1',
        title: 'EV Charger Installation',
        description: 'Group buy',
        category: 'Utilities',
        estimatedBudget: 50000,
        minParticipants: 5,
        maxParticipants: 30,
        status: 'finalized',
        organizerUid: 'org_1',
        allocationModel: CostAllocationModel.equal,
        payeeUid: 'payee_1',
        payeeName: 'Treasurer Priya (B-201)',
      );

      await tester.pumpWidget(
        buildScreen(currentUid: 'org_1', campaign: campaign),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('verify_payment_u2')), findsNothing);
    });

    testWidgets(
        'complete button is disabled when not all payments are verified',
        (tester) async {
      const campaign = PurchaseCampaign(
        id: 'camp_1',
        title: 'EV Charger Installation',
        description: 'Group buy',
        category: 'Utilities',
        estimatedBudget: 50000,
        minParticipants: 5,
        maxParticipants: 30,
        status: 'finalized',
        organizerUid: 'org_1',
        allocationModel: CostAllocationModel.equal,
        payeeUid: 'payee_1',
        payeeName: 'Treasurer Priya (B-201)',
      );

      await tester.pumpWidget(
        buildScreen(currentUid: 'org_1', campaign: campaign),
      );
      await tester.pumpAndSettle();

      final completeFinder = find.byKey(const Key('complete_campaign_button'));
      await tester.scrollUntilVisible(completeFinder, 200);
      await tester.pumpAndSettle();

      final button = tester.widget<FilledButton>(completeFinder);
      expect(button.onPressed, isNull);
      expect(
        find.text(
          'Verify all participant payments (1 remaining) before completing the campaign.',
        ),
        findsOneWidget,
      );
    });

    testWidgets(
        'complete button is enabled and completes campaign when all payments are verified',
        (tester) async {
      when(
        () => mockRepo.completeCampaign(
          societyId: any(named: 'societyId'),
          campaign: any(named: 'campaign'),
          actualAmount: any(named: 'actualAmount'),
        ),
      ).thenAnswer((_) async {});

      const campaign = PurchaseCampaign(
        id: 'camp_1',
        title: 'EV Charger Installation',
        description: 'Group buy',
        category: 'Utilities',
        estimatedBudget: 50000,
        minParticipants: 5,
        maxParticipants: 30,
        status: 'finalized',
        organizerUid: 'org_1',
        allocationModel: CostAllocationModel.equal,
        payeeUid: 'payee_1',
        payeeName: 'Treasurer Priya (B-201)',
      );

      const allPaidParticipants = [
        PurchaseParticipant(
          id: 'camp_1_u2',
          campaignId: 'camp_1',
          uid: 'u2',
          displayName: 'Rahul',
          flatNumber: 'A-101',
          units: 1,
          weight: 1,
          allocatedAmount: 1500,
          paidAmount: 1500,
          paymentStatus: 'paid',
        ),
        PurchaseParticipant(
          id: 'camp_1_u3',
          campaignId: 'camp_1',
          uid: 'u3',
          displayName: 'Meera',
          flatNumber: 'B-202',
          units: 1,
          weight: 1,
          allocatedAmount: 1500,
          paidAmount: 1500,
          paymentStatus: 'paid',
        ),
      ];

      await tester.pumpWidget(
        buildScreen(
          currentUid: 'org_1',
          campaign: campaign,
          overrideParticipants: allPaidParticipants,
        ),
      );
      await tester.pumpAndSettle();

      final completeFinder = find.byKey(const Key('complete_campaign_button'));
      await tester.scrollUntilVisible(completeFinder, 200);
      await tester.pumpAndSettle();

      final button = tester.widget<FilledButton>(completeFinder);
      expect(button.onPressed, isNotNull);

      await tester.tap(completeFinder);
      await tester.pumpAndSettle();

      verify(
        () => mockRepo.completeCampaign(
          societyId: 'soc_1',
          campaign: campaign,
          actualAmount: 50000,
        ),
      ).called(1);
    });
  });
}
