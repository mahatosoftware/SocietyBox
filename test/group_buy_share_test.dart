import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:share_plus/share_plus.dart';
import 'package:societybox/core/authorization/permissions.dart';
import 'package:societybox/core/configuration/subscription_plan.dart';
import 'package:societybox/core/design_system/app_theme.dart';
import 'package:societybox/features/auth/domain/user_session.dart';
import 'package:societybox/features/auth/providers/auth_providers.dart';
import 'package:societybox/features/group_buy/data/group_buy_repository.dart';
import 'package:societybox/features/group_buy/domain/group_buy_entities.dart';
import 'package:societybox/features/group_buy/presentation/group_buy_detail_screen.dart';
import 'package:societybox/features/group_buy/presentation/widgets/confirmed_participants_share_card.dart';
import 'package:societybox/features/group_buy/presentation/widgets/interest_confirmation_share_card.dart';
import 'package:societybox/features/group_buy/presentation/widgets/vendor_quotations_share_card.dart';
import 'package:societybox/features/group_buy/providers/group_buy_providers.dart';
import 'package:societybox/features/module_registry/providers/module_registry_providers.dart';

class _MockGroupBuyRepository extends Mock implements GroupBuyRepository {}

class _MockPermissionEvaluator extends Mock implements PermissionEvaluator {}

void main() {
  group('buildInterestConfirmationShareText', () {
    test('includes society name, interest, maybe, and confirmed counts', () {
      final text = buildInterestConfirmationShareText(
        societyName: 'Green Valley Apartments',
        campaignTitle: 'Solar Rooftop Bulk Buy',
        interestedCount: 12,
        maybeCount: 4,
        confirmedCount: 7,
      );

      expect(text, contains('Solar Rooftop Bulk Buy - Interest & Confirmation'));
      expect(text, contains('Society: Green Valley Apartments'));
      expect(text, contains('Interest: 12'));
      expect(text, contains('Maybe: 4'));
      expect(text, contains('Confirmed: 7'));
    });

    test('falls back to Society when societyName is blank', () {
      final text = buildInterestConfirmationShareText(
        societyName: '   ',
        campaignTitle: 'Water Filter Bulk Order',
        interestedCount: 3,
        maybeCount: 1,
        confirmedCount: 2,
      );

      expect(text, contains('Society: Society'));
    });
  });

  group('GroupBuyDetailScreen share option', () {
    late _MockGroupBuyRepository mockRepo;
    late _MockPermissionEvaluator mockEvaluator;
    late UserSession testSession;
    late PurchaseCampaign testCampaign;
    late List<PurchaseParticipant> testParticipants;
    late List<VendorQuotation> testQuotes;
    late Map<String, String> testInterests;

    setUp(() {
      mockRepo = _MockGroupBuyRepository();
      mockEvaluator = _MockPermissionEvaluator();
      when(() => mockEvaluator.hasPermission(any())).thenReturn(false);

      testSession = const UserSession(
        uid: 'u1',
        email: 'resident@example.com',
        displayName: 'Asha',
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
          createdByUid: 'admin_1',
        ),
      );

      testCampaign = const PurchaseCampaign(
        id: 'camp_1',
        title: 'EV Charger Installation',
        description: 'Group buy for shared EV chargers.',
        category: 'Utilities',
        estimatedBudget: 50000,
        minParticipants: 5,
        maxParticipants: 30,
        status: 'interest',
        organizerUid: 'admin_1',
        allocationModel: CostAllocationModel.equal,
      );

      testParticipants = const [
        PurchaseParticipant(
          id: 'camp_1_u2',
          campaignId: 'camp_1',
          uid: 'u2',
          displayName: 'Rahul',
          flatNumber: 'A-101',
          units: 1,
          weight: 1,
          allocatedAmount: 0,
          paidAmount: 0,
          paymentStatus: 'pending',
        ),
        PurchaseParticipant(
          id: 'camp_1_u3',
          campaignId: 'camp_1',
          uid: 'u3',
          displayName: 'Meera',
          flatNumber: 'B-202',
          units: 1,
          weight: 1,
          allocatedAmount: 0,
          paidAmount: 0,
          paymentStatus: 'pending',
        ),
      ];

      testQuotes = const [
        VendorQuotation(
          id: 'q1',
          campaignId: 'camp_1',
          vendorName: 'VoltGrid Solutions',
          baseTotal: 45000,
          gstAmount: 8100,
          deliveryCharge: 0,
          discount: 0,
          warranty: '2 Years',
          deliveryDays: 7,
          isSelected: true,
          voteCount: 5,
        ),
      ];

      testInterests = const {
        'u1': 'interested',
        'u2': 'interested',
        'u3': 'interested',
        'u4': 'maybe',
        'u5': 'not_interested',
      };
    });

    Widget buildSubject(Future<ShareResult> Function(ShareParams) shareFn) {
      return ProviderScope(
        overrides: [
          activeSessionProvider.overrideWith((ref) => Stream.value(testSession)),
          groupBuyCampaignsProvider
              .overrideWith((ref) => Stream.value([testCampaign])),
          groupBuyQuotationsProvider('camp_1')
              .overrideWith((ref) => Stream.value(testQuotes)),
          groupBuyParticipantsProvider('camp_1')
              .overrideWith((ref) => Stream.value(testParticipants)),
          groupBuyInterestsProvider('camp_1')
              .overrideWith((ref) => Stream.value(testInterests)),
          groupBuyRepositoryProvider.overrideWithValue(mockRepo),
          permissionEvaluatorProvider.overrideWithValue(mockEvaluator),
          shareCampaignDataProvider.overrideWithValue(shareFn),
        ],
        child: MaterialApp(
          theme: SbTheme.light(),
          home: const GroupBuyDetailScreen(campaignId: 'camp_1'),
        ),
      );
    }

    testWidgets('tapping Share on Interest & Confirmation shares PNG image',
        (tester) async {
      ShareParams? capturedParams;
      await tester.pumpWidget(
        buildSubject((params) async {
          capturedParams = params;
          return const ShareResult('whatsapp', ShareResultStatus.success);
        }),
      );
      await tester.pumpAndSettle();

      expect(find.text('1. Interest & Confirmation'), findsOneWidget);
      expect(find.text('3 interested • 1 maybe • 2 confirmed'), findsOneWidget);

      await tester.tap(find.text('Share').first);
      await tester.pump();
      await tester.pump();
      await tester.runAsync(() async {
        for (var i = 0; i < 20 && capturedParams == null; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
        }
      });
      await tester.pumpAndSettle();

      expect(capturedParams, isNotNull);
      expect(
        capturedParams!.subject,
        'EV Charger Installation - Interest & Confirmation',
      );
      expect(capturedParams!.files, isNotNull);
      expect(capturedParams!.files!.length, 1);
      expect(
        capturedParams!.fileNameOverrides,
        const ['interest_confirmation.png'],
      );
      final file = capturedParams!.files!.first;
      expect(file.mimeType, 'image/png');
      final bytes = await file.readAsBytes();
      expect(bytes.length, greaterThan(8));
      expect(bytes.sublist(0, 4), [0x89, 0x50, 0x4E, 0x47]);
    });

    testWidgets('copies to clipboard when native share is unavailable',
        (tester) async {
      String? copiedText;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copiedText = (call.arguments as Map)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null),
      );

      var shareCalled = false;
      await tester.pumpWidget(
        buildSubject((params) async {
          shareCalled = true;
          return const ShareResult('', ShareResultStatus.unavailable);
        }),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Share').first);
      await tester.pump();
      await tester.pump();
      await tester.runAsync(() async {
        for (var i = 0; i < 20 && !shareCalled; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
        }
      });
      await tester.pumpAndSettle();

      expect(copiedText, contains('Society: Sunrise Residency'));
      expect(copiedText, contains('Interest: 3'));
      expect(copiedText, contains('Maybe: 1'));
      expect(copiedText, contains('Confirmed: 2'));
      expect(
        find.text('Interest & Confirmation data copied to clipboard.'),
        findsOneWidget,
      );
    });

    testWidgets(
        'tapping Share on Confirmed Participants & Payments shares PNG image',
        (tester) async {
      ShareParams? capturedParams;
      await tester.pumpWidget(
        buildSubject((params) async {
          capturedParams = params;
          return const ShareResult('whatsapp', ShareResultStatus.success);
        }),
      );
      await tester.pumpAndSettle();

      final shareBtn =
          find.byKey(const Key('share_participants_image_button'));
      await tester.ensureVisible(shareBtn);
      await tester.tap(shareBtn);
      await tester.pump();
      await tester.pump();
      await tester.runAsync(() async {
        for (var i = 0; i < 20 && capturedParams == null; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
        }
      });
      await tester.pumpAndSettle();

      expect(capturedParams, isNotNull);
      expect(
        capturedParams!.subject,
        'EV Charger Installation - Confirmed Participants & Payments',
      );
      expect(capturedParams!.files, isNotNull);
      expect(capturedParams!.files!.length, 1);
      expect(
        capturedParams!.fileNameOverrides,
        const ['confirmed_participants.png'],
      );
      final file = capturedParams!.files!.first;
      expect(file.mimeType, 'image/png');
      final bytes = await file.readAsBytes();
      expect(bytes.length, greaterThan(8));
      // PNG magic header: 89 50 4E 47
      expect(bytes.sublist(0, 4), [0x89, 0x50, 0x4E, 0x47]);
    });

    testWidgets('ConfirmedParticipantsShareCard renders totals and participants',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: SbTheme.light(),
          home: Scaffold(
            body: ConfirmedParticipantsShareCard(
              societyName: 'Sunrise Residency',
              campaignTitle: 'EV Charger Installation',
              participants: const [
                PurchaseParticipant(
                  id: 'p1',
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
                  id: 'p2',
                  campaignId: 'camp_1',
                  uid: 'u3',
                  displayName: 'Meera',
                  flatNumber: 'B-202',
                  units: 1,
                  weight: 1,
                  allocatedAmount: 1500,
                  paidAmount: 0,
                  paymentStatus: 'pending',
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Sunrise Residency'), findsOneWidget);
      expect(find.text('EV Charger Installation'), findsOneWidget);
      expect(find.text('Confirmed Participants & Payments (2)'), findsOneWidget);
      expect(find.text('Total Due: ₹3000.00'), findsOneWidget);
      expect(find.text('Total Paid: ₹1500.00'), findsOneWidget);
      expect(find.text('Rahul (A-101)'), findsOneWidget);
      expect(find.text('Meera (B-202)'), findsOneWidget);
    });

    testWidgets(
        'InterestConfirmationShareCard renders society, campaign, and counts',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: SbTheme.light(),
          home: const Scaffold(
            body: InterestConfirmationShareCard(
              societyName: 'Sunrise Residency',
              campaignTitle: 'EV Charger Installation',
              interestedCount: 12,
              maybeCount: 4,
              confirmedCount: 7,
            ),
          ),
        ),
      );

      expect(find.text('Sunrise Residency'), findsOneWidget);
      expect(find.text('EV Charger Installation'), findsOneWidget);
      expect(find.text('Interest & Confirmation'), findsOneWidget);
      expect(find.text('12'), findsOneWidget);
      expect(find.text('Interest'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
      expect(find.text('Maybe'), findsOneWidget);
      expect(find.text('7'), findsOneWidget);
      expect(find.text('Confirmed'), findsOneWidget);
    });

    testWidgets(
        'tapping Share on Vendor Quotations shares PNG image',
        (tester) async {
      ShareParams? capturedParams;
      await tester.pumpWidget(
        buildSubject((params) async {
          capturedParams = params;
          return const ShareResult('whatsapp', ShareResultStatus.success);
        }),
      );
      await tester.pumpAndSettle();

      final shareBtn = find.byKey(const Key('share_quotations_image_button'));
      await tester.ensureVisible(shareBtn);
      await tester.tap(shareBtn);
      await tester.pump();
      await tester.pump();
      await tester.runAsync(() async {
        for (var i = 0; i < 20 && capturedParams == null; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
        }
      });
      await tester.pumpAndSettle();

      expect(capturedParams, isNotNull);
      expect(
        capturedParams!.subject,
        'EV Charger Installation - Vendor Quotations',
      );
      expect(capturedParams!.files, isNotNull);
      expect(capturedParams!.files!.length, 1);
      expect(
        capturedParams!.fileNameOverrides,
        const ['vendor_quotations.png'],
      );
      final file = capturedParams!.files!.first;
      expect(file.mimeType, 'image/png');
      final bytes = await file.readAsBytes();
      expect(bytes.length, greaterThan(8));
      expect(bytes.sublist(0, 4), [0x89, 0x50, 0x4E, 0x47]);
    });

    testWidgets('VendorQuotationsShareCard renders society, campaign, and quotes',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: SbTheme.light(),
          home: Scaffold(
            body: VendorQuotationsShareCard(
              societyName: 'Sunrise Residency',
              campaignTitle: 'EV Charger Installation',
              quotes: testQuotes,
            ),
          ),
        ),
      );

      expect(find.text('Sunrise Residency'), findsOneWidget);
      expect(find.text('EV Charger Installation'), findsOneWidget);
      expect(find.text('Vendor Quotations (1)'), findsOneWidget);
      expect(find.text('VoltGrid Solutions'), findsOneWidget);
      expect(find.text('SELECTED'), findsOneWidget);
      expect(find.text('₹53100.00'), findsOneWidget);
      expect(find.text('Votes: 5'), findsOneWidget);
    });
  });
}
