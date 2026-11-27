import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:societybox/core/authorization/permissions.dart';
import 'package:societybox/core/configuration/subscription_plan.dart';
import 'package:societybox/core/design_system/app_theme.dart';
import 'package:societybox/core/design_system/widgets/sb_widgets.dart';
import 'package:societybox/features/admin_dashboard/data/admin_repository.dart';
import 'package:societybox/features/auth/providers/auth_providers.dart';
import 'package:societybox/features/module_registry/data/module_registry.dart';
import 'package:societybox/features/module_registry/providers/module_registry_providers.dart';

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(activeSessionProvider).value;
    final evaluator = ref.watch(permissionEvaluatorProvider);

    if (session == null || session.activeSociety == null) {
      return const Scaffold(body: Center(child: Text('No active society')));
    }

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text('${session.activeSociety!.name} • Admin'),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.extension_outlined), text: 'Modules'),
              Tab(icon: Icon(Icons.people_outline), text: 'Residents'),
              Tab(icon: Icon(Icons.history_outlined), text: 'Audit Logs'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _ModulesTab(canManage: evaluator.hasPermission(AppPermissions.societyManageModules)),
            _ResidentsTab(canManage: evaluator.hasPermission(AppPermissions.societyManageMembers)),
            const _AuditLogsTab(),
          ],
        ),
      ),
    );
  }
}

class _ModulesTab extends ConsumerWidget {
  const _ModulesTab({required this.canManage});

  final bool canManage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(activeSessionProvider).value!;
    final society = session.activeSociety!;
    final configs = ref.watch(societyModuleConfigsProvider).value ?? const {};
    final entitlement = SubscriptionEntitlement(plan: society.subscriptionPlan);
    final repo = ref.read(adminRepositoryProvider);

    return ListView(
      padding: const EdgeInsets.all(SbSpacing.lg),
      children: [
        SbCard(
          child: Row(
            children: [
              const Icon(Icons.workspace_premium_outlined),
              const SizedBox(width: SbSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      society.subscriptionPlan.label,
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      'Join Code: ${society.joinCode}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              SbStatusBadge.fromStatus(society.approvalStatus.id),
            ],
          ),
        ),
        const SizedBox(height: SbSpacing.lg),
        const SbSectionHeader(
          title: 'Module Activation',
          subtitle: 'Only enabled modules appear in resident navigation.',
        ),
        const SizedBox(height: SbSpacing.md),
        ...List.generate(ModuleRegistry.allModules.length, (index) {
          final def = ModuleRegistry.allModules[index];
          final entitled = entitlement.isModuleEntitled(
            moduleId: def.moduleId,
            minimumPlan: def.minimumPlan,
          );
          final enabled = configs[def.moduleId]?.enabled ?? false;

          return Padding(
            padding: const EdgeInsets.only(bottom: SbSpacing.sm),
            child: SbCard(
              padding: const EdgeInsets.symmetric(
                horizontal: SbSpacing.lg,
                vertical: SbSpacing.sm,
              ),
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: Icon(resolveModuleIcon(def.iconName)),
                title: Row(
                  children: [
                    Expanded(child: Text(def.name)),
                    if (!entitled)
                      SbStatusBadge(
                        label: def.minimumPlan.label,
                        color: Colors.purple,
                      ),
                  ],
                ),
                subtitle: Text(def.description),
                value: enabled,
                onChanged: (!canManage || !entitled)
                    ? null
                    : (val) => repo.setModuleEnabled(
                          societyId: society.id,
                          moduleId: def.moduleId,
                          enabled: val,
                          displayOrder: index,
                        ),
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _ResidentsTab extends ConsumerWidget {
  const _ResidentsTab({required this.canManage});

  final bool canManage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final societyId = ref.watch(activeSessionProvider).value!.activeSocietyId!;
    final membersAsync = ref.watch(societyMembersProvider);
    final repo = ref.read(adminRepositoryProvider);

    return membersAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(SbSpacing.lg),
        child: SbSkeletonList(),
      ),
      error: (err, _) => SbErrorState(message: err.toString()),
      data: (members) {
        if (members.isEmpty) {
          return const SbEmptyState(
            icon: Icons.people_outline,
            title: 'No Residents Yet',
            message: 'Share your society join code to onboard residents.',
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(SbSpacing.lg),
          itemCount: members.length,
          separatorBuilder: (_, _) => const SizedBox(height: SbSpacing.sm),
          itemBuilder: (context, index) {
            final m = members[index];
            return SbCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${m.displayName} (${m.flatNumber})',
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                      SbStatusBadge.fromStatus(m.status),
                    ],
                  ),
                  const SizedBox(height: SbSpacing.xs),
                  Text('${m.email} • Role: ${m.role.label}'),
                  if (canManage) ...[
                    const SizedBox(height: SbSpacing.sm),
                    Row(
                      children: [
                        if (m.status == 'pending')
                          FilledButton.tonal(
                            onPressed: () => repo.updateMemberStatusAndRole(
                              societyId: societyId,
                              memberUid: m.uid,
                              status: 'active',
                              roleId: m.role.id,
                            ),
                            child: const Text('Approve'),
                          ),
                        const SizedBox(width: SbSpacing.sm),
                        DropdownButton<String>(
                          value: m.role.id,
                          items: SocietyRole.values
                              .where((r) => r != SocietyRole.superAdmin)
                              .map(
                                (r) => DropdownMenuItem(
                                  value: r.id,
                                  child: Text(r.label),
                                ),
                              )
                              .toList(),
                          onChanged: (newRole) {
                            if (newRole != null) {
                              repo.updateMemberStatusAndRole(
                                societyId: societyId,
                                memberUid: m.uid,
                                status: m.status,
                                roleId: newRole,
                              );
                            }
                          },
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _AuditLogsTab extends ConsumerWidget {
  const _AuditLogsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logsAsync = ref.watch(societyAuditLogsProvider);
    return logsAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(SbSpacing.lg),
        child: SbSkeletonList(),
      ),
      error: (err, _) => SbErrorState(message: err.toString()),
      data: (logs) {
        if (logs.isEmpty) {
          return const SbEmptyState(
            icon: Icons.history_toggle_off,
            title: 'No Audit Logs',
            message: 'Administrative and financial events are recorded here.',
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(SbSpacing.lg),
          itemCount: logs.length,
          separatorBuilder: (_, _) => const SizedBox(height: SbSpacing.sm),
          itemBuilder: (context, index) {
            final log = logs[index];
            return SbCard(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(log['action'] as String? ?? 'event'),
                subtitle: Text(
                  'Module: ${log['moduleId'] ?? 'system'} • Actor: ${log['actorUid'] ?? ''}',
                ),
              ),
            );
          },
        );
      },
    );
  }
}
