import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:societybox/core/design_system/app_theme.dart';
import 'package:societybox/core/design_system/widgets/sb_widgets.dart';
import 'package:societybox/features/society_onboarding/data/society_onboarding_repository.dart';

class SuperAdminApprovalsScreen extends ConsumerWidget {
  const SuperAdminApprovalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pendingAsync = ref.watch(pendingSocietiesProvider);
    final repo = ref.read(societyOnboardingRepoProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Pending Society Approvals')),
      body: pendingAsync.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(SbSpacing.lg),
          child: SbSkeletonList(),
        ),
        error: (err, _) => SbErrorState(message: err.toString()),
        data: (societies) {
          if (societies.isEmpty) {
            return const SbEmptyState(
              icon: Icons.verified_outlined,
              title: 'No Pending Registrations',
              message: 'All submitted society registrations have been reviewed.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(SbSpacing.lg),
            itemCount: societies.length,
            separatorBuilder: (_, _) => const SizedBox(height: SbSpacing.md),
            itemBuilder: (context, index) {
              final s = societies[index];
              return SbCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            s.name,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        SbStatusBadge.fromStatus(s.approvalStatus.id),
                      ],
                    ),
                    const SizedBox(height: SbSpacing.xs),
                    Text('Reg #: ${s.registrationNumber} • ${s.totalFlats} flats'),
                    Text('${s.address}, ${s.city} - ${s.pinCode}'),
                    Text('Plan: ${s.subscriptionPlan.label}'),
                    const SizedBox(height: SbSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () async {
                              final reason = await _askReason(context);
                              if (reason != null && reason.isNotEmpty) {
                                await repo.rejectSociety(s.id, reason);
                              }
                            },
                            child: const Text('Reject'),
                          ),
                        ),
                        const SizedBox(width: SbSpacing.md),
                        Expanded(
                          child: FilledButton(
                            onPressed: () => repo.approveSociety(s.id),
                            child: const Text('Approve'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<String?> _askReason(BuildContext context) {
    return showDialog<String>(
      context: context,
      builder: (_) => const _RejectReasonDialog(),
    );
  }
}

class _RejectReasonDialog extends StatefulWidget {
  const _RejectReasonDialog();

  @override
  State<_RejectReasonDialog> createState() => _RejectReasonDialogState();
}

class _RejectReasonDialogState extends State<_RejectReasonDialog> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Rejection Reason'),
      content: TextField(
        controller: _ctrl,
        decoration: const InputDecoration(hintText: 'Enter reason'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _ctrl.text),
          child: const Text('Reject'),
        ),
      ],
    );
  }
}
