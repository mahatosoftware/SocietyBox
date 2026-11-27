import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:societybox/core/design_system/app_theme.dart';
import 'package:societybox/core/design_system/widgets/sb_widgets.dart';
import 'package:societybox/features/module_registry/providers/module_registry_providers.dart';

class ExploreScreen extends ConsumerWidget {
  const ExploreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final modules = ref.watch(permittedSocietyModulesProvider);
    final prefsCtrl = ref.read(residentPreferencesControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Explore Modules')),
      body: modules.isEmpty
          ? const SbEmptyState(
              icon: Icons.explore_off_outlined,
              title: 'No Modules Available',
              message:
                  'Only modules enabled for your society and permitted for your role appear here.',
            )
          : ListView.separated(
              padding: const EdgeInsets.all(SbSpacing.lg),
              itemCount: modules.length,
              separatorBuilder: (_, _) => const SizedBox(height: SbSpacing.md),
              itemBuilder: (context, index) {
                final mod = modules[index];
                return SbCard(
                  onTap: () => context.push(mod.definition.routePath),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        child: Icon(resolveModuleIcon(mod.definition.iconName)),
                      ),
                      const SizedBox(width: SbSpacing.lg),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              mod.definition.name,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              mod.definition.description,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: mod.isPinned ? 'Unpin from Home' : 'Pin to Home',
                        onPressed: () =>
                            prefsCtrl.togglePin(mod.definition.moduleId),
                        icon: Icon(
                          mod.isPinned
                              ? Icons.push_pin_rounded
                              : Icons.push_pin_outlined,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
