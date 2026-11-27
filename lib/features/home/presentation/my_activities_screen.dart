import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:societybox/core/design_system/app_theme.dart';
import 'package:societybox/core/design_system/widgets/sb_widgets.dart';
import 'package:societybox/core/providers/core_providers.dart';
import 'package:societybox/features/auth/providers/auth_providers.dart';
import 'package:societybox/features/home/presentation/home_dashboard_screen.dart';

class MyActivitiesScreen extends ConsumerWidget {
  const MyActivitiesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final borrowingsAsync = ref.watch(myBorrowingsStreamProvider);
    final bookingsAsync = ref.watch(myBookingsStreamProvider);
    final societyId = ref.watch(activeSessionProvider).value?.activeSocietyId;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('My Activities'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Borrowings'),
              Tab(text: 'Bookings'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            borrowingsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(SbSpacing.lg),
                child: SbSkeletonList(),
              ),
              error: (e, _) => SbErrorState(message: e.toString()),
              data: (items) {
                if (items.isEmpty) {
                  return const SbEmptyState(
                    icon: Icons.inventory_2_outlined,
                    title: 'No Borrowings',
                    message: 'Items you borrow across modules appear here.',
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(SbSpacing.lg),
                  itemCount: items.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: SbSpacing.sm),
                  itemBuilder: (context, index) {
                    final b = items[index];
                    return SbCard(
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  b.resourceTitle,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  'Module: ${b.moduleId} • Due ${DateFormat.MMMd().format(b.dueAt)}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          SbStatusBadge.fromStatus(b.status),
                          if (b.status == 'issued' && societyId != null)
                            IconButton(
                              tooltip: 'Renew',
                              onPressed: () => ref
                                  .read(borrowingRepositoryProvider)
                                  .renewBorrowing(
                                    societyId: societyId,
                                    borrowingId: b.id,
                                  ),
                              icon: const Icon(Icons.autorenew_rounded),
                            ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
            bookingsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(SbSpacing.lg),
                child: SbSkeletonList(),
              ),
              error: (e, _) => SbErrorState(message: e.toString()),
              data: (items) {
                if (items.isEmpty) {
                  return const SbEmptyState(
                    icon: Icons.event_busy_outlined,
                    title: 'No Bookings',
                    message: 'Amenity and event reservations appear here.',
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(SbSpacing.lg),
                  itemCount: items.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: SbSpacing.sm),
                  itemBuilder: (context, index) {
                    final bk = items[index];
                    return SbCard(
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  bk.resourceTitle,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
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
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
