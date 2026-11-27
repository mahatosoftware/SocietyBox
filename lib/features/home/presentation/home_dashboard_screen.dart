import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:societybox/core/design_system/app_theme.dart';
import 'package:societybox/core/design_system/widgets/sb_widgets.dart';
import 'package:societybox/core/providers/core_providers.dart';
import 'package:societybox/core/shared_engines/booking_engine.dart';
import 'package:societybox/core/shared_engines/borrowing_engine.dart';
import 'package:societybox/features/auth/providers/auth_providers.dart';
import 'package:societybox/features/module_registry/providers/module_registry_providers.dart';

final myBorrowingsStreamProvider =
    StreamProvider<List<BorrowingRecord>>((ref) {
  final session = ref.watch(activeSessionProvider).value;
  if (session == null || session.activeSocietyId == null) {
    return Stream.value(const []);
  }
  return ref.watch(borrowingRepositoryProvider).watchMemberBorrowings(
        societyId: session.activeSocietyId!,
        memberId: session.uid,
      );
});

final myBookingsStreamProvider = StreamProvider<List<BookingRecord>>((ref) {
  final session = ref.watch(activeSessionProvider).value;
  if (session == null || session.activeSocietyId == null) {
    return Stream.value(const []);
  }
  return ref.watch(bookingRepositoryProvider).watchMemberBookings(
        societyId: session.activeSocietyId!,
        memberId: session.uid,
      );
});

class HomeDashboardScreen extends ConsumerWidget {
  const HomeDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(activeSessionProvider).value;
    final homeModules = ref.watch(homeDashboardModulesProvider);
    final evaluator = ref.watch(permissionEvaluatorProvider);
    final borrowings = ref.watch(myBorrowingsStreamProvider).value ?? const [];
    final bookings = ref.watch(myBookingsStreamProvider).value ?? const [];
    final activeBorrowings =
        borrowings.where((b) => b.status != 'returned').toList();
    final upcomingBookings =
        bookings.where((b) => b.status == 'confirmed').toList();

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              session?.activeSociety?.name ?? 'Society Box',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            Text(
              'Flat ${session?.member?.flatNumber ?? ''} • ${session?.member?.role.label ?? ''}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          if (evaluator.canAccessAdminDashboard)
            IconButton(
              tooltip: 'Society Admin',
              onPressed: () => context.push('/admin'),
              icon: const Icon(Icons.admin_panel_settings_outlined),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(SbSpacing.lg),
        children: [
          SbSectionHeader(
            title: 'Your Modules',
            subtitle: 'Personalized from society-enabled modules',
            trailing: TextButton(
              onPressed: () => context.go('/explore'),
              child: const Text('Explore All'),
            ),
          ),
          const SizedBox(height: SbSpacing.md),
          if (homeModules.isEmpty)
            SbEmptyState(
              icon: Icons.widgets_outlined,
              title: 'No Modules Visible',
              message:
                  'Your society admin has not enabled modules yet, or you hid them in Profile.',
              actionLabel:
                  evaluator.canAccessAdminDashboard ? 'Configure Modules' : null,
              onAction: evaluator.canAccessAdminDashboard
                  ? () => context.push('/admin')
                  : null,
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: homeModules.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: SbSpacing.md,
                crossAxisSpacing: SbSpacing.md,
                childAspectRatio: 1.35,
              ),
              itemBuilder: (context, index) {
                final mod = homeModules[index];
                return SbCard(
                  onTap: () => context.push(mod.definition.routePath),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            resolveModuleIcon(mod.definition.iconName),
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const Spacer(),
                          if (mod.isPinned)
                            Icon(
                              Icons.push_pin_rounded,
                              size: 16,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                        ],
                      ),
                      const Spacer(),
                      Text(
                        mod.definition.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context)
                            .textTheme
                            .titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        mod.definition.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                );
              },
            ),
          const SizedBox(height: SbSpacing.xl),
          const SbSectionHeader(title: 'Active Borrowings'),
          const SizedBox(height: SbSpacing.sm),
          if (activeBorrowings.isEmpty)
            const SbCard(
              child: Text('No active borrowings right now.'),
            )
          else
            ...activeBorrowings.take(3).map(
                  (b) => Padding(
                    padding: const EdgeInsets.only(bottom: SbSpacing.sm),
                    child: SbCard(
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  b.resourceTitle,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  'Due ${DateFormat.MMMd().format(b.dueAt)}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          SbStatusBadge.fromStatus(b.status),
                        ],
                      ),
                    ),
                  ),
                ),
          const SizedBox(height: SbSpacing.xl),
          const SbSectionHeader(title: 'Upcoming Bookings'),
          const SizedBox(height: SbSpacing.sm),
          if (upcomingBookings.isEmpty)
            const SbCard(
              child: Text('No upcoming amenity or event bookings.'),
            )
          else
            ...upcomingBookings.take(3).map(
                  (bk) => Padding(
                    padding: const EdgeInsets.only(bottom: SbSpacing.sm),
                    child: SbCard(
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  bk.resourceTitle,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  DateFormat.MMMd().add_jm().format(bk.startTime),
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          SbStatusBadge.fromStatus(bk.status),
                        ],
                      ),
                    ),
                  ),
                ),
        ],
      ),
    );
  }
}
