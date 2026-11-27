import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:societybox/core/authorization/permissions.dart';
import 'package:societybox/core/design_system/app_theme.dart';
import 'package:societybox/core/design_system/widgets/sb_widgets.dart';
import 'package:societybox/features/admin_dashboard/data/admin_repository.dart';
import 'package:societybox/features/auth/domain/user_session.dart';
import 'package:societybox/features/auth/providers/auth_providers.dart';
import 'package:societybox/features/group_buy/domain/group_buy_entities.dart';
import 'package:societybox/features/group_buy/providers/group_buy_providers.dart';
import 'package:societybox/features/module_registry/providers/module_registry_providers.dart';

/// Filters [campaigns] by [query] (matching title, description, category, or
/// payee name) and [statusFilter] (`'all'` or a specific campaign status).
List<PurchaseCampaign> filterGroupBuyCampaigns(
  List<PurchaseCampaign> campaigns, {
  required String query,
  required String statusFilter,
}) {
  final normalizedQuery = query.trim().toLowerCase();
  final normalizedStatus = statusFilter.trim().toLowerCase();

  return campaigns.where((c) {
    if (normalizedStatus.isNotEmpty &&
        normalizedStatus != 'all' &&
        c.status.toLowerCase() != normalizedStatus) {
      return false;
    }
    if (normalizedQuery.isEmpty) return true;
    return c.title.toLowerCase().contains(normalizedQuery) ||
        c.description.toLowerCase().contains(normalizedQuery) ||
        c.category.toLowerCase().contains(normalizedQuery) ||
        (c.payeeName ?? '').toLowerCase().contains(normalizedQuery);
  }).toList();
}

class GroupBuyListScreen extends ConsumerStatefulWidget {
  const GroupBuyListScreen({super.key});

  @override
  ConsumerState<GroupBuyListScreen> createState() => _GroupBuyListScreenState();
}

class _GroupBuyListScreenState extends ConsumerState<GroupBuyListScreen> {
  static const _statusFilters = <({String id, String label})>[
    (id: 'all', label: 'All'),
    (id: 'interest', label: 'Interest'),
    (id: 'confirmation', label: 'Confirmation'),
    (id: 'voting', label: 'Voting'),
    (id: 'finalized', label: 'Finalized'),
    (id: 'completed', label: 'Completed'),
  ];

  final _searchCtrl = TextEditingController();
  String _searchQuery = '';
  String _selectedStatus = 'all';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final campaignsAsync = ref.watch(groupBuyCampaignsProvider);
    final evaluator = ref.watch(permissionEvaluatorProvider);
    final canCreate = evaluator.hasPermission(AppPermissions.groupBuyCreate);

    return Scaffold(
      appBar: AppBar(title: const Text('Group Buy Campaigns')),
      floatingActionButton: canCreate
          ? FloatingActionButton.extended(
              onPressed: () => _showCreateDialog(context, ref),
              icon: const Icon(Icons.add),
              label: const Text('New Campaign'),
            )
          : null,
      body: campaignsAsync.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(SbSpacing.lg),
          child: SbSkeletonList(),
        ),
        error: (err, _) => SbErrorState(message: err.toString()),
        data: (campaigns) {
          if (campaigns.isEmpty) {
            return SbEmptyState(
              icon: Icons.shopping_bag_outlined,
              title: 'No Group Purchases Yet',
              message:
                  'Propose a collective purchase to pool vendor quotes and split costs.',
              actionLabel: canCreate ? 'Create Campaign' : null,
              onAction: canCreate ? () => _showCreateDialog(context, ref) : null,
            );
          }

          final filtered = filterGroupBuyCampaigns(
            campaigns,
            query: _searchQuery,
            statusFilter: _selectedStatus,
          );

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  SbSpacing.lg,
                  SbSpacing.md,
                  SbSpacing.lg,
                  SbSpacing.sm,
                ),
                child: TextField(
                  key: const Key('campaign_search_field'),
                  controller: _searchCtrl,
                  onChanged: (value) => setState(() => _searchQuery = value),
                  decoration: InputDecoration(
                    hintText: 'Search by title, category, or payee...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            key: const Key('clear_campaign_search_button'),
                            icon: const Icon(Icons.close),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    isDense: true,
                  ),
                ),
              ),
              SizedBox(
                height: 44,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: SbSpacing.lg),
                  itemCount: _statusFilters.length,
                  separatorBuilder: (_, _) => const SizedBox(width: SbSpacing.sm),
                  itemBuilder: (context, index) {
                    final filter = _statusFilters[index];
                    return FilterChip(
                      key: Key('status_filter_${filter.id}'),
                      label: Text(filter.label),
                      selected: _selectedStatus == filter.id,
                      onSelected: (_) =>
                          setState(() => _selectedStatus = filter.id),
                    );
                  },
                ),
              ),
              const SizedBox(height: SbSpacing.sm),
              Expanded(
                child: filtered.isEmpty
                    ? SbEmptyState(
                        icon: Icons.search_off,
                        title: 'No Matching Campaigns',
                        message:
                            'Try clearing your search or selecting a different status.',
                        actionLabel: 'Clear Filters',
                        onAction: () {
                          _searchCtrl.clear();
                          setState(() {
                            _searchQuery = '';
                            _selectedStatus = 'all';
                          });
                        },
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(SbSpacing.lg),
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: SbSpacing.md),
                        itemBuilder: (context, index) {
                          final c = filtered[index];
                          return SbCard(
                            onTap: () =>
                                context.push('/modules/group-buy/${c.id}', extra: c),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        c.title,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium
                                            ?.copyWith(
                                                fontWeight: FontWeight.w700),
                                      ),
                                    ),
                                    SbStatusBadge.fromStatus(c.status),
                                  ],
                                ),
                                const SizedBox(height: SbSpacing.xs),
                                Text(
                                  c.description,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: SbSpacing.sm),
                                Text(
                                  'Est. Budget: ₹${c.estimatedBudget.toStringAsFixed(0)} • ${c.allocationModel.label}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showCreateDialog(BuildContext context, WidgetRef ref) async {
    final activeMembers =
        (ref.read(societyMembersProvider).value ?? const <SocietyMember>[])
            .where((m) => m.isActive)
            .toList();

    final result = await showDialog<
        ({
          String title,
          String description,
          double budget,
          CostAllocationModel model,
          String? payeeUid,
          String? payeeName,
          String payeeDetails,
        })>(
      context: context,
      builder: (_) => _CreateCampaignDialog(activeMembers: activeMembers),
    );

    if (result != null && result.title.isNotEmpty) {
      final session = ref.read(activeSessionProvider).value;
      if (session?.activeSocietyId != null) {
        try {
          await ref.read(groupBuyRepositoryProvider).createCampaign(
                societyId: session!.activeSocietyId!,
                organizerUid: session.uid,
                title: result.title,
                description: result.description,
                category: 'Equipment',
                estimatedBudget: result.budget,
                minParticipants: 3,
                maxParticipants: 50,
                allocationModel: result.model,
                payeeUid: result.payeeUid,
                payeeName: result.payeeName,
                payeePaymentDetails: result.payeeDetails,
              );
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Group buy campaign created.')),
            );
          }
        } catch (e) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Failed to create group buy: $e')),
            );
          }
        }
      }
    }
  }
}

class _CreateCampaignDialog extends StatefulWidget {
  const _CreateCampaignDialog({required this.activeMembers});

  final List<SocietyMember> activeMembers;

  @override
  State<_CreateCampaignDialog> createState() => _CreateCampaignDialogState();
}

class _CreateCampaignDialogState extends State<_CreateCampaignDialog> {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _budgetCtrl = TextEditingController(text: '10000');
  final _payeeDetailsCtrl = TextEditingController();
  var _model = CostAllocationModel.equal;
  String? _selectedPayeeUid;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _budgetCtrl.dispose();
    _payeeDetailsCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New Group Buy Campaign'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(labelText: 'Campaign Title'),
            ),
            const SizedBox(height: SbSpacing.sm),
            TextField(
              controller: _descCtrl,
              decoration: const InputDecoration(labelText: 'Description'),
              maxLines: 2,
            ),
            const SizedBox(height: SbSpacing.sm),
            TextField(
              controller: _budgetCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Estimated Budget (₹)'),
            ),
            const SizedBox(height: SbSpacing.sm),
            DropdownButtonFormField<CostAllocationModel>(
              initialValue: _model,
              decoration: const InputDecoration(labelText: 'Cost Split Model'),
              items: CostAllocationModel.values
                  .map((m) => DropdownMenuItem(value: m, child: Text(m.label)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _model = v);
              },
            ),
            if (widget.activeMembers.isNotEmpty) ...[
              const SizedBox(height: SbSpacing.sm),
              DropdownButtonFormField<String?>(
                initialValue: _selectedPayeeUid,
                decoration: const InputDecoration(
                  labelText: 'Whom to Pay (optional)',
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Decide later'),
                  ),
                  ...widget.activeMembers.map(
                    (m) => DropdownMenuItem<String?>(
                      value: m.uid,
                      child: Text(
                        m.flatNumber.trim().isEmpty
                            ? m.displayName
                            : '${m.displayName} (${m.flatNumber})',
                      ),
                    ),
                  ),
                ],
                onChanged: (v) => setState(() => _selectedPayeeUid = v),
              ),
              const SizedBox(height: SbSpacing.sm),
              TextField(
                controller: _payeeDetailsCtrl,
                decoration: const InputDecoration(
                  labelText: 'UPI / Payment Details (optional)',
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final payeeMember =
                widget.activeMembers.cast<SocietyMember?>().firstWhere(
                      (m) => m?.uid == _selectedPayeeUid,
                      orElse: () => null,
                    );
            final payeeName = payeeMember == null
                ? null
                : (payeeMember.flatNumber.trim().isEmpty
                    ? payeeMember.displayName
                    : '${payeeMember.displayName} (${payeeMember.flatNumber})');
            Navigator.pop(
              context,
              (
                title: _titleCtrl.text.trim(),
                description: _descCtrl.text.trim(),
                budget: double.tryParse(_budgetCtrl.text) ?? 10000,
                model: _model,
                payeeUid: payeeMember?.uid,
                payeeName: payeeName,
                payeeDetails: _payeeDetailsCtrl.text.trim(),
              ),
            );
          },
          child: const Text('Create'),
        ),
      ],
    );
  }
}
