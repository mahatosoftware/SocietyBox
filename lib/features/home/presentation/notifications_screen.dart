import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:societybox/core/design_system/app_theme.dart';
import 'package:societybox/core/design_system/widgets/sb_widgets.dart';
import 'package:societybox/features/module_registry/providers/module_registry_providers.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final modules = ref.watch(permittedSocietyModulesProvider);
    final prefs = ref.watch(residentPreferencesProvider).value;
    final ctrl = ref.read(residentPreferencesControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Notification Preferences')),
      body: modules.isEmpty
          ? const SbEmptyState(
              icon: Icons.notifications_off_outlined,
              title: 'No Active Modules',
              message: 'Notification controls appear for enabled modules.',
            )
          : ListView.separated(
              padding: const EdgeInsets.all(SbSpacing.lg),
              itemCount: modules.length,
              separatorBuilder: (_, _) => const SizedBox(height: SbSpacing.sm),
              itemBuilder: (context, index) {
                final mod = modules[index];
                final enabled =
                    prefs?.moduleNotifications[mod.definition.moduleId] ?? true;
                return SbCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: SbSpacing.lg,
                    vertical: SbSpacing.xs,
                  ),
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: Icon(resolveModuleIcon(mod.definition.iconName)),
                    title: Text(mod.definition.name),
                    subtitle: const Text('Receive alerts & reminders'),
                    value: enabled,
                    onChanged: (val) => ctrl.toggleModuleNotification(
                      mod.definition.moduleId,
                      val,
                    ),
                  ),
                );
              },
            ),
    );
  }
}
