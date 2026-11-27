import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:societybox/core/design_system/app_theme.dart';
import 'package:societybox/core/providers/core_providers.dart';
import 'package:societybox/features/admin_dashboard/presentation/admin_dashboard_screen.dart';
import 'package:societybox/features/amenity_booking/routes/amenity_booking_routes.dart';
import 'package:societybox/features/auth/presentation/login_screen.dart';
import 'package:societybox/features/auth/presentation/signup_screen.dart';
import 'package:societybox/features/auth/providers/auth_providers.dart';
import 'package:societybox/features/group_buy/routes/group_buy_routes.dart';
import 'package:societybox/features/home/presentation/explore_screen.dart';
import 'package:societybox/features/home/presentation/home_dashboard_screen.dart';
import 'package:societybox/features/home/presentation/main_shell_screen.dart';
import 'package:societybox/features/home/presentation/my_activities_screen.dart';
import 'package:societybox/features/home/presentation/notifications_screen.dart';
import 'package:societybox/features/home/presentation/profile_screen.dart';
import 'package:societybox/features/library/routes/library_routes.dart';
import 'package:societybox/features/module_registry/providers/module_registry_providers.dart';
import 'package:societybox/features/society_onboarding/presentation/join_society_screen.dart';
import 'package:societybox/features/society_onboarding/presentation/onboarding_choice_screen.dart';
import 'package:societybox/features/society_onboarding/presentation/pending_approval_screen.dart';
import 'package:societybox/features/society_onboarding/presentation/register_society_screen.dart';
import 'package:societybox/features/society_onboarding/presentation/super_admin_approvals_screen.dart';
import 'package:societybox/features/sports_equipment/routes/sports_equipment_routes.dart';

class _RouterRefreshNotifier extends ChangeNotifier {
  void refresh() => notifyListeners();
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier();
  ref.onDispose(refreshNotifier.dispose);

  ref.listen(activeSessionProvider, (_, _) => refreshNotifier.refresh());
  ref.listen(permittedSocietyModulesProvider, (_, _) => refreshNotifier.refresh());
  ref.listen(isFirebaseReadyProvider, (_, _) => refreshNotifier.refresh());

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refreshNotifier,
    redirect: (BuildContext context, GoRouterState state) {
      final loc = state.matchedLocation;

      if (!ref.read(isFirebaseReadyProvider)) {
        return loc == '/firebase-setup' ? null : '/firebase-setup';
      }

      final sessionAsync = ref.read(activeSessionProvider);
      if (sessionAsync.isLoading) {
        return loc == '/splash' ? null : '/splash';
      }

      final session = sessionAsync.value;
      if (session == null) {
        if (loc.startsWith('/auth')) return null;
        return '/auth/login';
      }

      if (loc.startsWith('/super-admin')) {
        return session.isSuperAdmin ? null : '/home';
      }

      if (!session.hasSociety) {
        if (loc.startsWith('/onboarding')) return null;
        return '/onboarding/choice';
      }

      if (!session.isSocietyApproved || !session.isMemberActive) {
        if (loc == '/onboarding/pending-approval' ||
            loc == '/onboarding/register-society') {
          return null;
        }
        return '/onboarding/pending-approval';
      }

      if (loc == '/splash' ||
          loc == '/firebase-setup' ||
          loc.startsWith('/auth') ||
          loc.startsWith('/onboarding')) {
        return '/home';
      }

      final evaluator = ref.read(permissionEvaluatorProvider);
      if (loc.startsWith('/admin') && !evaluator.canAccessAdminDashboard) {
        return '/home';
      }

      if (loc.startsWith('/modules/')) {
        final permittedModules = ref.read(permittedSocietyModulesProvider);
        final allowed = permittedModules.any(
          (m) => loc.startsWith(m.definition.routePath),
        );
        if (!allowed) return '/explore';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const _SplashScreen(),
      ),
      GoRoute(
        path: '/firebase-setup',
        builder: (context, state) => const _FirebaseSetupScreen(),
      ),
      GoRoute(
        path: '/auth/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/auth/signup',
        builder: (context, state) => const SignupScreen(),
      ),
      GoRoute(
        path: '/onboarding/choice',
        builder: (context, state) => const OnboardingChoiceScreen(),
      ),
      GoRoute(
        path: '/onboarding/register-society',
        builder: (context, state) => const RegisterSocietyScreen(),
      ),
      GoRoute(
        path: '/onboarding/join-society',
        builder: (context, state) => const JoinSocietyScreen(),
      ),
      GoRoute(
        path: '/onboarding/pending-approval',
        builder: (context, state) => const PendingApprovalScreen(),
      ),
      GoRoute(
        path: '/super-admin/approvals',
        builder: (context, state) => const SuperAdminApprovalsScreen(),
      ),
      GoRoute(
        path: '/admin',
        builder: (context, state) => const AdminDashboardScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            MainShellScreen(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const HomeDashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/explore',
                builder: (context, state) => const ExploreScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/activities',
                builder: (context, state) => const MyActivitiesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/notifications',
                builder: (context, state) => const NotificationsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      ...libraryRoutes(),
      ...sportsEquipmentRoutes(),
      ...amenityBookingRoutes(),
      ...groupBuyRoutes(),
    ],
  );
});

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Image.asset(
                'assets/images/society_box_logo.png',
                width: 112,
                height: 112,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: SbSpacing.lg),
            Text(
              'Society Box',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: SbSpacing.md),
            const CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}

class _FirebaseSetupScreen extends ConsumerWidget {
  const _FirebaseSetupScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final error = ref.watch(firebaseInitErrorProvider);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(SbSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: Image.asset(
                      'assets/images/society_box_logo.png',
                      width: 96,
                      height: 96,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: SbSpacing.lg),
                  Text(
                    'Firebase Configuration Needed',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: SbSpacing.sm),
                  const Text(
                    'Society Box requires Firebase app config files (google-services.json for Android, GoogleService-Info.plist for iOS, or firebase_options.dart) before connecting to your backend.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: SbSpacing.md),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(SbSpacing.md),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const SelectableText(
                      'flutterfire configure --platforms=android,ios,web',
                      style: TextStyle(fontFamily: 'monospace'),
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: SbSpacing.md),
                    Text(
                      error,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.error,
                          ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
