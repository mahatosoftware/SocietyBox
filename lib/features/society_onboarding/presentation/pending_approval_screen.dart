import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:societybox/core/design_system/app_theme.dart';
import 'package:societybox/core/design_system/widgets/sb_widgets.dart';
import 'package:societybox/features/auth/domain/user_session.dart';
import 'package:societybox/features/auth/providers/auth_providers.dart';

class PendingApprovalScreen extends ConsumerWidget {
  const PendingApprovalScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(activeSessionProvider).value;
    final society = session?.activeSociety;
    final status = society?.approvalStatus ?? SocietyApprovalStatus.pending;
    final isRejected = status == SocietyApprovalStatus.rejected;
    final isMemberPending =
        session?.isSocietyApproved == true && !(session?.isMemberActive ?? false);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Approval Status'),
        actions: [
          if (session?.isSuperAdmin == true)
            TextButton(
              onPressed: () => context.push('/super-admin/approvals'),
              child: const Text('Platform Review'),
            ),
          IconButton(
            onPressed: () => ref.read(authControllerProvider).signOut(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(SbSpacing.xl),
          child: SbCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isRejected ? Icons.cancel_outlined : Icons.hourglass_top_rounded,
                  size: 56,
                  color: isRejected ? Colors.red : Colors.orange,
                ),
                const SizedBox(height: SbSpacing.lg),
                Text(
                  isMemberPending
                      ? 'Membership Pending Society Admin Approval'
                      : isRejected
                          ? 'Society Registration Rejected'
                          : 'Society Registration Under Review',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: SbSpacing.sm),
                if (society != null) ...[
                  Text(
                    society.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: SbSpacing.sm),
                  SbStatusBadge.fromStatus(
                    isMemberPending ? 'pending' : status.id,
                  ),
                ],
                const SizedBox(height: SbSpacing.md),
                Text(
                  isMemberPending
                      ? 'Your society administrator will activate your flat membership shortly.'
                      : isRejected
                          ? (society?.rejectionReason ??
                              'Please contact support or submit a corrected registration.')
                          : 'Our platform verification team is reviewing your society registration documents. Once approved, you can select modules and onboard residents.',
                  textAlign: TextAlign.center,
                ),
                if (isRejected) ...[
                  const SizedBox(height: SbSpacing.lg),
                  FilledButton(
                    onPressed: () => context.go('/onboarding/register-society'),
                    child: const Text('Register Again'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
