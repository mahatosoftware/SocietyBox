import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:societybox/core/design_system/app_theme.dart';
import 'package:societybox/core/design_system/widgets/sb_widgets.dart';
import 'package:societybox/features/auth/providers/auth_providers.dart';

class OnboardingChoiceScreen extends ConsumerWidget {
  const OnboardingChoiceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(activeSessionProvider).value;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Welcome to Society Box'),
        actions: [
          if (session?.isSuperAdmin == true)
            TextButton.icon(
              onPressed: () => context.push('/super-admin/approvals'),
              icon: const Icon(Icons.verified_user_outlined),
              label: const Text('Approvals'),
            ),
          IconButton(
            tooltip: 'Sign Out',
            onPressed: () => ref.read(authControllerProvider).signOut(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(SbSpacing.xl),
          children: [
            Text(
              'Hello, ${session?.displayName ?? 'Resident'}',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: SbSpacing.sm),
            Text(
              'Join an existing approved society or register your residential society for approval.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: SbSpacing.xl),
            SbCard(
              onTap: () => context.push('/onboarding/join-society'),
              child: const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(child: Icon(Icons.home_outlined)),
                title: Text('Join Existing Society'),
                subtitle: Text('Enter the society invite code provided by your admin.'),
                trailing: Icon(Icons.chevron_right),
              ),
            ),
            const SizedBox(height: SbSpacing.md),
            SbCard(
              onTap: () => context.push('/onboarding/register-society'),
              child: const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(child: Icon(Icons.apartment_rounded)),
                title: Text('Register a New Society'),
                subtitle: Text(
                  'Submit society details for platform verification & approval.',
                ),
                trailing: Icon(Icons.chevron_right),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
