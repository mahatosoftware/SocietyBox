import 'package:flutter/material.dart';
import 'package:societybox/core/authorization/permissions.dart';
import 'package:societybox/core/shared_engines/widgets/shared_borrowing_module_view.dart';
import 'package:societybox/features/module_registry/domain/module_definition.dart';

class SportsEquipmentScreen extends StatelessWidget {
  const SportsEquipmentScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const SharedBorrowingModuleView(
      moduleId: ModuleIds.sportsEquipment,
      title: 'Sports Equipment',
      emptyIcon: Icons.sports_tennis_rounded,
      categories: [
        'Badminton',
        'Tennis',
        'Cricket',
        'Football',
        'Basketball',
        'Table Tennis',
        'Board Games',
      ],
      managePermission: AppPermissions.sportsManage,
      borrowActionLabel: 'Borrow',
      defaultDurationDays: 2,
    );
  }
}
