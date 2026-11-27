import 'package:go_router/go_router.dart';
import 'package:societybox/features/sports_equipment/presentation/sports_equipment_screen.dart';

List<GoRoute> sportsEquipmentRoutes() => [
      GoRoute(
        path: '/modules/sports',
        builder: (context, state) => const SportsEquipmentScreen(),
      ),
    ];
