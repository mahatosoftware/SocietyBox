import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:societybox/core/design_system/app_theme.dart';
import 'package:societybox/core/design_system/widgets/sb_widgets.dart';
import 'package:societybox/core/providers/core_providers.dart';
import 'package:societybox/core/qr/qr_service.dart';
import 'package:societybox/core/shared_engines/borrowing_engine.dart';
import 'package:societybox/core/shared_engines/resource_repository.dart';
import 'package:societybox/features/auth/providers/auth_providers.dart';
import 'package:societybox/features/module_registry/providers/module_registry_providers.dart';

/// Reusable Resident + Admin UI for borrowing-based modules (Library, Sports,
/// Community Sharing).
class SharedBorrowingModuleView extends ConsumerStatefulWidget {
  const SharedBorrowingModuleView({
    super.key,
    required this.moduleId,
    required this.title,
    required this.emptyIcon,
    required this.categories,
    required this.managePermission,
    required this.borrowActionLabel,
    this.defaultDurationDays = 7,
    this.allowPersonalListings = false,
  });

  final String moduleId;
  final String title;
  final IconData emptyIcon;
  final List<String> categories;
  final String managePermission;
  final String borrowActionLabel;
  final int defaultDurationDays;
  final bool allowPersonalListings;

  @override
  ConsumerState<SharedBorrowingModuleView> createState() =>
      _SharedBorrowingModuleViewState();
}

class _SharedBorrowingModuleViewState
    extends ConsumerState<SharedBorrowingModuleView> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(activeSessionProvider).value;
    final evaluator = ref.watch(permissionEvaluatorProvider);
    final canManage = evaluator.hasPermission(widget.managePermission) ||
        widget.allowPersonalListings;

    if (session?.activeSocietyId == null) {
      return const Scaffold(body: Center(child: Text('No active society')));
    }
    final societyId = session!.activeSocietyId!;

    final resourcesStream = ref.watch(resourceRepositoryProvider).watchResources(
          societyId: societyId,
          moduleId: widget.moduleId,
        );
    final borrowingsStream =
        ref.watch(borrowingRepositoryProvider).watchModuleBorrowings(
              societyId: societyId,
              moduleId: widget.moduleId,
            );

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.title),
          actions: [
            IconButton(
              tooltip: 'Scan QR',
              onPressed: () async {
                final code = await Navigator.of(context).push<String>(
                  MaterialPageRoute(
                    builder: (_) => const SbQrScannerScreen(),
                  ),
                );
                if (code != null && context.mounted) {
                  setState(() => _search = code);
                }
              },
              icon: const Icon(Icons.qr_code_scanner_rounded),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Catalogue'),
              Tab(text: 'Loans & Returns'),
            ],
          ),
        ),
        floatingActionButton: canManage
            ? FloatingActionButton.extended(
                onPressed: () => _addResourceDialog(context, societyId, session.uid),
                icon: const Icon(Icons.add),
                label: Text(widget.allowPersonalListings ? 'Share Item' : 'Add Item'),
              )
            : null,
        body: TabBarView(
          children: [
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(SbSpacing.lg),
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: 'Search by title, category, or QR...',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (v) => setState(() => _search = v.trim().toLowerCase()),
                  ),
                ),
                Expanded(
                  child: StreamBuilder<List<SharedResource>>(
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
                      final items = (snapshot.data ?? const [])
                          .where((r) =>
                              _search.isEmpty ||
                              r.title.toLowerCase().contains(_search) ||
                              r.category.toLowerCase().contains(_search) ||
                              r.qrCode.toLowerCase().contains(_search))
                          .toList();

                      if (items.isEmpty) {
                        return SbEmptyState(
                          icon: widget.emptyIcon,
                          title: 'No Items Found',
                          message: 'Add items to the ${widget.title} catalogue.',
                        );
                      }

                      return ListView.separated(
                        padding: const EdgeInsets.fromLTRB(
                          SbSpacing.lg,
                          0,
                          SbSpacing.lg,
                          SbSpacing.xxl,
                        ),
                        itemCount: items.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: SbSpacing.sm),
                        itemBuilder: (context, index) {
                          final r = items[index];
                          return SbCard(
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        r.title,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        '${r.category} • Available: ${r.availableQuantity}/${r.totalQuantity}',
                                        style: Theme.of(context).textTheme.bodySmall,
                                      ),
                                      if (r.description.isNotEmpty)
                                        Text(
                                          r.description,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'QR Code',
                                  onPressed: () => SbQrDisplaySheet.show(
                                    context,
                                    title: r.title,
                                    qrData: r.qrCode,
                                  ),
                                  icon: const Icon(Icons.qr_code_2_rounded),
                                ),
                                FilledButton.tonal(
                                  onPressed: r.availableQuantity > 0
                                      ? () => _borrow(context, societyId, r)
                                      : null,
                                  child: Text(
                                    r.availableQuantity > 0
                                        ? widget.borrowActionLabel
                                        : 'Waitlist',
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
            StreamBuilder<List<BorrowingRecord>>(
              stream: borrowingsStream,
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
                final loans = snapshot.data ?? const [];
                if (loans.isEmpty) {
                  return SbEmptyState(
                    icon: widget.emptyIcon,
                    title: 'No Active Loans',
                    message: 'Issued and returned items appear here.',
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(SbSpacing.lg),
                  itemCount: loans.length,
                  separatorBuilder: (_, _) => const SizedBox(height: SbSpacing.sm),
                  itemBuilder: (context, index) {
                    final loan = loans[index];
                    return SbCard(
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  loan.resourceTitle,
                                  style: const TextStyle(fontWeight: FontWeight.w700),
                                ),
                                Text(
                                  '${loan.memberName} • Due ${DateFormat.MMMd().format(loan.dueAt)}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          SbStatusBadge.fromStatus(loan.status),
                          if (loan.status != 'returned' &&
                              (canManage || loan.memberId == session.uid))
                            TextButton(
                              onPressed: () => ref
                                  .read(borrowingRepositoryProvider)
                                  .returnBorrowing(
                                    societyId: societyId,
                                    borrowingId: loan.id,
                                    conditionOnReturn: 'good',
                                  ),
                              child: const Text('Return'),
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

  Future<void> _borrow(
    BuildContext context,
    String societyId,
    SharedResource resource,
  ) async {
    try {
      await ref.read(borrowingRepositoryProvider).requestOrIssueBorrowing(
            societyId: societyId,
            moduleId: widget.moduleId,
            resourceId: resource.id,
            durationDays: widget.defaultDurationDays,
          );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${resource.title} borrowed successfully')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed: $e')),
        );
      }
    }
  }

  Future<void> _addResourceDialog(
    BuildContext context,
    String societyId,
    String uid,
  ) async {
    final result = await showDialog<
        ({String title, String category, String description, int qty})>(
      context: context,
      builder: (_) => _AddBorrowingResourceDialog(
        title: widget.title,
        categories: widget.categories,
      ),
    );

    if (result != null && result.title.isNotEmpty) {
      await ref.read(resourceRepositoryProvider).addResource(
            societyId: societyId,
            resource: SharedResource(
              id: '',
              moduleId: widget.moduleId,
              category: result.category,
              title: result.title,
              description: result.description,
              totalQuantity: result.qty,
              availableQuantity: result.qty,
              status: 'available',
              qrCode: '',
              ownerUid: widget.allowPersonalListings ? uid : null,
            ),
          );
    }
  }
}

class _AddBorrowingResourceDialog extends StatefulWidget {
  const _AddBorrowingResourceDialog({
    required this.title,
    required this.categories,
  });

  final String title;
  final List<String> categories;

  @override
  State<_AddBorrowingResourceDialog> createState() =>
      _AddBorrowingResourceDialogState();
}

class _AddBorrowingResourceDialogState
    extends State<_AddBorrowingResourceDialog> {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController(text: '1');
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
    _qtyCtrl.dispose();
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
            decoration: const InputDecoration(labelText: 'Title'),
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
          const SizedBox(height: SbSpacing.sm),
          TextField(
            controller: _qtyCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Quantity'),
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
              qty: int.tryParse(_qtyCtrl.text) ?? 1,
            ),
          ),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
