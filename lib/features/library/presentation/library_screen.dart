import 'package:flutter/material.dart';
import 'package:societybox/core/authorization/permissions.dart';
import 'package:societybox/core/shared_engines/widgets/shared_borrowing_module_view.dart';
import 'package:societybox/features/module_registry/domain/module_definition.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const SharedBorrowingModuleView(
      moduleId: ModuleIds.library,
      title: 'Society Library',
      emptyIcon: Icons.menu_book_rounded,
      categories: ['Fiction', 'Non-Fiction', 'Kids', 'Academic', 'Exchange'],
      managePermission: AppPermissions.libraryManageBooks,
      borrowActionLabel: 'Issue Book',
      defaultDurationDays: 14,
    );
  }
}
