import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:societybox/core/authorization/permissions.dart';
import 'package:societybox/core/design_system/app_theme.dart';
import 'package:societybox/features/group_buy/domain/group_buy_entities.dart';
import 'package:societybox/features/group_buy/presentation/group_buy_list_screen.dart';
import 'package:societybox/features/group_buy/providers/group_buy_providers.dart';
import 'package:societybox/features/module_registry/providers/module_registry_providers.dart';

class _MockPermissionEvaluator extends Mock implements PermissionEvaluator {}

void main() {
  const campaigns = [
    PurchaseCampaign(
      id: 'c1',
      title: 'Solar Rooftop Bulk Buy',
      description: 'Community solar panels for terrace.',
      category: 'Energy',
      estimatedBudget: 250000,
      minParticipants: 5,
      maxParticipants: 40,
      status: 'interest',
      organizerUid: 'u1',
      allocationModel: CostAllocationModel.equal,
      payeeName: 'Treasurer Priya',
    ),
    PurchaseCampaign(
      id: 'c2',
      title: 'EV Charger Installation',
      description: 'Basement parking chargers.',
      category: 'Utilities',
      estimatedBudget: 80000,
      minParticipants: 3,
      maxParticipants: 20,
      status: 'finalized',
      organizerUid: 'u2',
      allocationModel: CostAllocationModel.equal,
      payeeName: 'Amit Verma',
    ),
    PurchaseCampaign(
      id: 'c3',
      title: 'Water Purifier Filters',
      description: 'Annual filter replacement.',
      category: 'Appliances',
      estimatedBudget: 15000,
      minParticipants: 4,
      maxParticipants: 50,
      status: 'completed',
      organizerUid: 'u1',
      allocationModel: CostAllocationModel.itemBased,
    ),
  ];

  group('filterGroupBuyCampaigns', () {
    test('returns all campaigns when query is empty and status is all', () {
      final result = filterGroupBuyCampaigns(
        campaigns,
        query: '',
        statusFilter: 'all',
      );
      expect(result.length, 3);
    });

    test('filters by query across title, category, description, and payee', () {
      expect(
        filterGroupBuyCampaigns(campaigns, query: 'solar', statusFilter: 'all')
            .map((c) => c.id),
        ['c1'],
      );
      expect(
        filterGroupBuyCampaigns(campaigns, query: 'amit', statusFilter: 'all')
            .map((c) => c.id),
        ['c2'],
      );
      expect(
        filterGroupBuyCampaigns(
          campaigns,
          query: 'appliances',
          statusFilter: 'all',
        ).map((c) => c.id),
        ['c3'],
      );
    });

    test('filters by status and combines with query', () {
      expect(
        filterGroupBuyCampaigns(
          campaigns,
          query: '',
          statusFilter: 'finalized',
        ).map((c) => c.id),
        ['c2'],
      );
      expect(
        filterGroupBuyCampaigns(
          campaigns,
          query: 'solar',
          statusFilter: 'completed',
        ),
        isEmpty,
      );
    });
  });

  group('GroupBuyListScreen search & filter', () {
    testWidgets('filters list by search query, status chip, and clears filters',
        (tester) async {
      final mockEvaluator = _MockPermissionEvaluator();
      when(() => mockEvaluator.hasPermission(any())).thenReturn(false);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            groupBuyCampaignsProvider
                .overrideWith((ref) => Stream.value(campaigns)),
            permissionEvaluatorProvider.overrideWithValue(mockEvaluator),
          ],
          child: MaterialApp(
            theme: SbTheme.light(),
            home: const GroupBuyListScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Solar Rooftop Bulk Buy'), findsOneWidget);
      expect(find.text('EV Charger Installation'), findsOneWidget);
      expect(find.text('Water Purifier Filters'), findsOneWidget);

      // Search by title
      await tester.enterText(
        find.byKey(const Key('campaign_search_field')),
        'EV Charger',
      );
      await tester.pumpAndSettle();
      expect(find.text('EV Charger Installation'), findsOneWidget);
      expect(find.text('Solar Rooftop Bulk Buy'), findsNothing);

      // Clear search
      await tester.tap(find.byKey(const Key('clear_campaign_search_button')));
      await tester.pumpAndSettle();
      expect(find.text('Solar Rooftop Bulk Buy'), findsOneWidget);

      // Filter by Completed status chip
      final completedChip = find.byKey(const Key('status_filter_completed'));
      await tester.ensureVisible(completedChip);
      await tester.pumpAndSettle();
      await tester.tap(completedChip);
      await tester.pumpAndSettle();
      expect(find.text('Water Purifier Filters'), findsOneWidget);
      expect(find.text('Solar Rooftop Bulk Buy'), findsNothing);

      // Combine with non-matching search -> empty state + Clear Filters
      await tester.enterText(
        find.byKey(const Key('campaign_search_field')),
        'Solar',
      );
      await tester.pumpAndSettle();
      expect(find.text('No Matching Campaigns'), findsOneWidget);

      await tester.tap(find.text('Clear Filters'));
      await tester.pumpAndSettle();
      expect(find.text('Solar Rooftop Bulk Buy'), findsOneWidget);
      expect(find.text('EV Charger Installation'), findsOneWidget);
      expect(find.text('Water Purifier Filters'), findsOneWidget);
    });
  });
}
