import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:societybox/core/design_system/app_theme.dart';
import 'package:societybox/core/design_system/widgets/sb_widgets.dart';
import 'package:societybox/features/auth/providers/auth_providers.dart';
import 'package:societybox/features/module_registry/providers/module_registry_providers.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(activeSessionProvider).value;
    final evaluator = ref.watch(permissionEvaluatorProvider);
    final modules = ref.watch(permittedSocietyModulesProvider);
    final prefsCtrl = ref.read(residentPreferencesControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Profile & Preferences')),
      body: ListView(
        padding: const EdgeInsets.all(SbSpacing.lg),
        children: [
          SbCard(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                child: Text(
                  (session?.displayName.isNotEmpty == true)
                      ? session!.displayName[0].toUpperCase()
                      : 'R',
                ),
              ),
              title: Text(session?.displayName ?? 'Resident'),
              subtitle: Text(
                '${session?.email ?? ''}\nFlat ${session?.member?.flatNumber ?? ''} • ${session?.member?.role.label ?? ''}',
              ),
              isThreeLine: true,
            ),
          ),
          const SizedBox(height: SbSpacing.md),
          if (evaluator.canAccessAdminDashboard) ...[
            SbCard(
              onTap: () => context.push('/admin'),
              child: const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.admin_panel_settings_outlined),
                title: Text('Society Admin Console'),
                subtitle: Text('Manage modules, residents, roles & audit logs'),
                trailing: Icon(Icons.chevron_right),
              ),
            ),
            const SizedBox(height: SbSpacing.md),
          ],
          if (session?.isSuperAdmin == true) ...[
            SbCard(
              onTap: () => context.push('/super-admin/approvals'),
              child: const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.verified_user_outlined),
                title: Text('Platform Society Approvals'),
                trailing: Icon(Icons.chevron_right),
              ),
            ),
            const SizedBox(height: SbSpacing.md),
          ],
          const SbSectionHeader(
            title: 'Personalize Home Dashboard',
            subtitle:
                'Hiding a module only removes it from your Home tab; it stays active for your society.',
          ),
          const SizedBox(height: SbSpacing.sm),
          ...modules.map(
            (mod) => Padding(
              padding: const EdgeInsets.only(bottom: SbSpacing.sm),
              child: SbCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: SbSpacing.lg,
                  vertical: SbSpacing.xs,
                ),
                child: Row(
                  children: [
                    Icon(resolveModuleIcon(mod.definition.iconName)),
                    const SizedBox(width: SbSpacing.md),
                    Expanded(child: Text(mod.definition.name)),
                    IconButton(
                      tooltip: mod.isPinned ? 'Unpin' : 'Pin',
                      onPressed: () =>
                          prefsCtrl.togglePin(mod.definition.moduleId),
                      icon: Icon(
                        mod.isPinned
                            ? Icons.push_pin_rounded
                            : Icons.push_pin_outlined,
                      ),
                    ),
                    IconButton(
                      tooltip:
                          mod.isHiddenByResident ? 'Show on Home' : 'Hide from Home',
                      onPressed: () =>
                          prefsCtrl.toggleHide(mod.definition.moduleId),
                      icon: Icon(
                        mod.isHiddenByResident
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: SbSpacing.xl),
          OutlinedButton.icon(
            onPressed: () => ref.read(authControllerProvider).signOut(),
            icon: const Icon(Icons.logout),
            label: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }
}
