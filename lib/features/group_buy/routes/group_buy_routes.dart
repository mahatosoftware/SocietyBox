import 'package:go_router/go_router.dart';
import 'package:societybox/features/group_buy/domain/group_buy_entities.dart';
import 'package:societybox/features/group_buy/presentation/group_buy_detail_screen.dart';
import 'package:societybox/features/group_buy/presentation/group_buy_list_screen.dart';

List<GoRoute> groupBuyRoutes() => [
      GoRoute(
        path: '/modules/group-buy',
        builder: (context, state) => const GroupBuyListScreen(),
        routes: [
          GoRoute(
            path: ':campaignId',
            builder: (context, state) => GroupBuyDetailScreen(
              campaignId: state.pathParameters['campaignId'] ?? '',
              initialCampaign: state.extra as PurchaseCampaign?,
            ),
          ),
        ],
      ),
    ];
