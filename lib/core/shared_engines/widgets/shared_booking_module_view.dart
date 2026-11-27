import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:societybox/core/design_system/app_theme.dart';
import 'package:societybox/core/design_system/widgets/sb_widgets.dart';
import 'package:societybox/core/providers/core_providers.dart';
import 'package:societybox/core/shared_engines/amenity_rules.dart';
import 'package:societybox/core/shared_engines/booking_engine.dart';
import 'package:societybox/core/shared_engines/resource_repository.dart';
import 'package:societybox/core/shared_engines/widgets/amenity_rules_editor_dialog.dart';
import 'package:societybox/features/auth/domain/user_session.dart';
import 'package:societybox/features/auth/providers/auth_providers.dart';
import 'package:societybox/features/module_registry/providers/module_registry_providers.dart';

/// Reusable Resident + Admin UI for booking-based modules (Amenity Booking,
/// Event Equipment, Community Activities).
class SharedBookingModuleView extends ConsumerWidget {
  const SharedBookingModuleView({
    super.key,
    required this.moduleId,
    required this.title,
    required this.emptyIcon,
    required this.categories,
    required this.managePermission,
    required this.bookActionLabel,
  });

  final String moduleId;
  final String title;
  final IconData emptyIcon;
  final List<String> categories;
  final String managePermission;
  final String bookActionLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(activeSessionProvider).value;
    final evaluator = ref.watch(permissionEvaluatorProvider);
    final canManage = evaluator.hasPermission(managePermission);

    if (session?.activeSocietyId == null) {
      return const Scaffold(body: Center(child: Text('No active society')));
    }
    final societyId = session!.activeSocietyId!;

    final resourcesStream = ref.watch(resourceRepositoryProvider).watchResources(
          societyId: societyId,
          moduleId: moduleId,
        );
    final bookingsStream =
        ref.watch(bookingRepositoryProvider).watchModuleBookings(
              societyId: societyId,
              moduleId: moduleId,
            );

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(title),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Available'),
              Tab(text: 'Bookings'),
            ],
          ),
        ),
        floatingActionButton: canManage
            ? FloatingActionButton.extended(
                onPressed: () => _addResourceDialog(context, ref, societyId),
                icon: const Icon(Icons.add),
                label: const Text('Add'),
              )
            : null,
        body: TabBarView(
          children: [
            StreamBuilder<List<SharedResource>>(
              stream: resourcesStream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.all(SbSpacing.lg),
                    child: SbSkeletonList(),
                  );
                }
                if (snapshot.hasError) {
                  return SbErrorState(message: snapshot.error.toString());
                }
                final items = snapshot.data ?? const [];
                if (items.isEmpty) {
                  return SbEmptyState(
                    icon: emptyIcon,
                    title: 'Nothing Listed Yet',
                    message: 'Administrators can add $title items here.',
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(SbSpacing.lg),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: SbSpacing.sm),
                  itemBuilder: (context, index) {
                    final r = items[index];
                    final rules = AmenityRules.fromResourceMetadata(r.metadata);
                    return SbCard(
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  r.title,
                                  style: const TextStyle(fontWeight: FontWeight.w700),
                                ),
                                Text(
                                  '${r.category} • Slot: ${rules.slot.slotDurationMinutes}m • Max ${rules.limits.maxBookingsPerDay}/day'
                                  '${rules.requiresConfirmation ? ' • Approval' : ''}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                if (r.description.isNotEmpty)
                                  Text(r.description, maxLines: 2),
                              ],
                            ),
                          ),
                          if (canManage) ...[
                            IconButton(
                              key: Key('configure_rules_${r.id}'),
                              tooltip: 'Configure Rules',
                              icon: const Icon(Icons.tune),
                              onPressed: () =>
                                  _configureRules(context, ref, societyId, r),
                            ),
                            IconButton(
                              key: Key('block_maintenance_${r.id}'),
                              tooltip: 'Block for Maintenance',
                              icon: const Icon(Icons.build_outlined),
                              onPressed: () =>
                                  _blockMaintenance(context, ref, societyId, r),
                            ),
                          ],
                          FilledButton.tonal(
                            onPressed: () =>
                                _bookSlot(context, ref, societyId, session, r),
                            child: Text(bookActionLabel),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
            StreamBuilder<List<BookingRecord>>(
              stream: bookingsStream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.all(SbSpacing.lg),
                    child: SbSkeletonList(),
                  );
                }
                if (snapshot.hasError) {
                  return SbErrorState(message: snapshot.error.toString());
                }
                final bookings = snapshot.data ?? const [];
                if (bookings.isEmpty) {
                  return SbEmptyState(
                    icon: emptyIcon,
                    title: 'No Bookings Yet',
                    message: 'Confirmed and upcoming slots appear here.',
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(SbSpacing.lg),
                  itemCount: bookings.length,
                  separatorBuilder: (_, _) => const SizedBox(height: SbSpacing.sm),
                  itemBuilder: (context, index) {
                    final bk = bookings[index];
                    return SbCard(
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  bk.resourceTitle,
                                  style: const TextStyle(fontWeight: FontWeight.w700),
                                ),
                                Text(
                                  '${bk.memberName} • ${DateFormat.MMMd().add_jm().format(bk.startTime)}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                if ((bk.notes ?? '').isNotEmpty)
                                  Text(
                                    bk.notes!,
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                              ],
                            ),
                          ),
                          SbStatusBadge.fromStatus(bk.status),
                          if (canManage && bk.status == 'pending')
                            IconButton(
                              key: Key('confirm_booking_${bk.id}'),
                              tooltip: 'Confirm Booking',
                              icon: const Icon(Icons.check_circle_outline),
                              onPressed: () => ref
                                  .read(bookingRepositoryProvider)
                                  .updateBookingStatus(
                                    societyId: societyId,
                                    bookingId: bk.id,
                                    status: 'confirmed',
                                  ),
                            ),
                          if ((bk.status == 'confirmed' ||
                                  bk.status == 'pending' ||
                                  (bk.status == 'maintenance' && canManage)) &&
                              (canManage || bk.memberId == session.uid))
                            IconButton(
                              tooltip: 'Cancel',
                              onPressed: () => _cancelBooking(
                                context,
                                ref,
                                societyId,
                                bk,
                                bookings,
                                canManage,
                              ),
                              icon: const Icon(Icons.close),
                            ),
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

  Future<void> _configureRules(
    BuildContext context,
    WidgetRef ref,
    String societyId,
    SharedResource resource,
  ) async {
    final updated = await showDialog<AmenityRules>(
      context: context,
      builder: (_) => AmenityRulesEditorDialog(resource: resource),
    );
    if (updated == null) return;
    try {
      final nextMetadata = Map<String, dynamic>.from(resource.metadata)
        ..['amenityRules'] = updated.toMap();
      await ref.read(resourceRepositoryProvider).updateResource(
            societyId: societyId,
            resource: SharedResource(
              id: resource.id,
              moduleId: resource.moduleId,
              category: resource.category,
              title: resource.title,
              description: resource.description,
              totalQuantity: resource.totalQuantity,
              availableQuantity: resource.availableQuantity,
              status: resource.status,
              qrCode: resource.qrCode,
              ownerUid: resource.ownerUid,
              metadata: nextMetadata,
            ),
          );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Updated rules for ${resource.title}.')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save rules: $e')),
        );
      }
    }
  }

  Future<void> _blockMaintenance(
    BuildContext context,
    WidgetRef ref,
    String societyId,
    SharedResource resource,
  ) async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      firstDate: now,
      lastDate: now.add(const Duration(days: 90)),
      initialDate: now,
    );
    if (date == null || !context.mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(now.add(const Duration(hours: 1))),
    );
    if (time == null) return;

    final start =
        DateTime(date.year, date.month, date.day, time.hour, time.minute);
    final rules = AmenityRules.fromResourceMetadata(resource.metadata);
    final end = start.add(Duration(minutes: rules.slot.slotDurationMinutes));

    try {
      await ref.read(bookingRepositoryProvider).blockMaintenanceSlot(
            societyId: societyId,
            moduleId: moduleId,
            resourceId: resource.id,
            startTime: start,
            endTime: end,
          );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${resource.title} blocked for maintenance.')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Maintenance block failed: $e')),
        );
      }
    }
  }

  Future<void> _cancelBooking(
    BuildContext context,
    WidgetRef ref,
    String societyId,
    BookingRecord booking,
    List<BookingRecord> allBookings,
    bool isAdmin,
  ) async {
    final resources = await ref
        .read(resourceRepositoryProvider)
        .watchResources(societyId: societyId, moduleId: moduleId)
        .first;
    final resource = resources.cast<SharedResource?>().firstWhere(
          (r) => r?.id == booking.resourceId,
          orElse: () => null,
        );
    if (resource != null && booking.status != 'maintenance') {
      final rules = AmenityRules.fromResourceMetadata(resource.metadata);
      final error = const AmenityRulesValidator().validateCancellation(
        rules: rules,
        booking: booking,
        memberBookings: allBookings,
        isAdmin: isAdmin,
      );
      if (error != null) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(error)),
          );
        }
        return;
      }
    }
    await ref.read(bookingRepositoryProvider).updateBookingStatus(
          societyId: societyId,
          bookingId: booking.id,
          status: 'cancelled',
        );
  }

  Future<void> _bookSlot(
    BuildContext context,
    WidgetRef ref,
    String societyId,
    UserSession session,
    SharedResource resource,
  ) async {
    final rules = AmenityRules.fromResourceMetadata(resource.metadata);
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      firstDate: now,
      lastDate: now.add(Duration(days: rules.window.maxAdvanceDays)),
      initialDate: now,
    );
    if (date == null || !context.mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(now.add(const Duration(hours: 1))),
    );
    if (time == null) return;

    final start = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    final end = start.add(Duration(minutes: rules.slot.slotDurationMinutes));

    try {
      final existingBookings = await ref
          .read(bookingRepositoryProvider)
          .watchModuleBookings(societyId: societyId, moduleId: moduleId)
          .first;
      final validationError = const AmenityRulesValidator().validateBooking(
        rules: rules,
        resourceId: resource.id,
        memberId: session.uid,
        startTime: start,
        endTime: end,
        existingBookings: existingBookings,
        isMemberActive: session.isMemberActive,
        isApprovedResident: session.isSocietyApproved,
      );
      if (validationError != null) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(validationError)),
          );
        }
        return;
      }

      await ref.read(bookingRepositoryProvider).createBooking(
            societyId: societyId,
            moduleId: moduleId,
            resourceId: resource.id,
            startTime: start,
            endTime: end,
            requiresConfirmation: rules.requiresConfirmation,
          );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              rules.requiresConfirmation
                  ? '${resource.title} booking submitted for confirmation.'
                  : '${resource.title} booked!',
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Booking failed: $e')),
        );
      }
    }
  }

  Future<void> _addResourceDialog(
    BuildContext context,
    WidgetRef ref,
    String societyId,
  ) async {
    final result = await showDialog<
        ({String title, String category, String description})>(
      context: context,
      builder: (_) => _AddBookingResourceDialog(
        title: title,
        categories: categories,
      ),
    );

    if (result != null && result.title.isNotEmpty) {
      await ref.read(resourceRepositoryProvider).addResource(
            societyId: societyId,
            resource: SharedResource(
              id: '',
              moduleId: moduleId,
              category: result.category,
              title: result.title,
              description: result.description,
              totalQuantity: 1,
              availableQuantity: 1,
              status: 'available',
              qrCode: '',
            ),
          );
    }
  }
}

class _AddBookingResourceDialog extends StatefulWidget {
  const _AddBookingResourceDialog({
    required this.title,
    required this.categories,
  });

  final String title;
  final List<String> categories;

  @override
  State<_AddBookingResourceDialog> createState() =>
      _AddBookingResourceDialogState();
}

class _AddBookingResourceDialogState extends State<_AddBookingResourceDialog> {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  late String _category;

  @override
  void initState() {
    super.initState();
    _category = widget.categories.first;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Add to ${widget.title}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _titleCtrl,
            decoration: const InputDecoration(labelText: 'Name'),
          ),
          const SizedBox(height: SbSpacing.sm),
          DropdownButtonFormField<String>(
            initialValue: _category,
            decoration: const InputDecoration(labelText: 'Category'),
            items: widget.categories
                .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _category = v);
            },
          ),
          const SizedBox(height: SbSpacing.sm),
          TextField(
            controller: _descCtrl,
            decoration: const InputDecoration(labelText: 'Description'),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(
            context,
            (
              title: _titleCtrl.text.trim(),
              category: _category,
              description: _descCtrl.text.trim(),
            ),
          ),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
