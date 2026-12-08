import 'package:final_boss/core/strings.dart';
import 'package:final_boss/features/arena/presentation/arena_screen.dart';
import 'package:final_boss/features/auth/domain/app_role.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:final_boss/features/auth/presentation/login_screen.dart';
import 'package:final_boss/features/home/presentation/student_home_screen.dart';
import 'package:final_boss/features/mentor/presentation/mentor_dashboard_screen.dart';
import 'package:final_boss/features/mentor/presentation/mentor_review_screen.dart';
import 'package:final_boss/features/mentor/presentation/mentor_students_screen.dart';
import 'package:final_boss/features/plan/presentation/plan_screen.dart';
import 'package:final_boss/features/profile/presentation/profile_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Route paths used across Final Boss.
class AppRoutes {
  const AppRoutes._();

  static const String login = '/login';

  static const String studentHome = '/student/home';
  static const String studentPlan = '/student/plan';
  static const String studentArena = '/student/arena';
  static const String studentProfile = '/student/profile';

  static const String mentorDashboard = '/mentor/dashboard';
  static const String mentorReview = '/mentor/review';
  static const String mentorStudents = '/mentor/students';
}

class _RouterNotifier extends ChangeNotifier {
  _RouterNotifier(Ref ref) {
    ref.listen<AppRole>(stubRoleProvider, (_, _) => notifyListeners());
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final notifier = _RouterNotifier(ref);
  ref.onDispose(notifier.dispose);

  return GoRouter(
    initialLocation: AppRoutes.login,
    refreshListenable: notifier,
    redirect: (context, state) {
      final role = ref.read(stubRoleProvider);
      final location = state.matchedLocation;

      switch (role) {
        case AppRole.none:
          return location == AppRoutes.login ? null : AppRoutes.login;
        case AppRole.student:
          if (!location.startsWith('/student')) {
            return AppRoutes.studentHome;
          }
          return null;
        case AppRole.mentor:
          if (!location.startsWith('/mentor')) {
            return AppRoutes.mentorDashboard;
          }
          return null;
      }
    },
    routes: [
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return _StudentShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.studentHome,
                builder: (context, state) => const StudentHomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.studentPlan,
                builder: (context, state) => const PlanScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.studentArena,
                builder: (context, state) => const ArenaScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.studentProfile,
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return _MentorShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.mentorDashboard,
                builder: (context, state) => const MentorDashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.mentorReview,
                builder: (context, state) => const MentorReviewScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.mentorStudents,
                builder: (context, state) => const MentorStudentsScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

class _StudentShell extends StatelessWidget {
  const _StudentShell({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) {
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: AppStrings.navHome,
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_today_outlined),
            selectedIcon: Icon(Icons.calendar_today_rounded),
            label: AppStrings.navPlan,
          ),
          NavigationDestination(
            icon: Icon(Icons.emoji_events_outlined),
            selectedIcon: Icon(Icons.emoji_events_rounded),
            label: AppStrings.navArena,
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: AppStrings.navProfile,
          ),
        ],
      ),
    );
  }
}

class _MentorShell extends StatelessWidget {
  const _MentorShell({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) {
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: AppStrings.navDashboard,
          ),
          NavigationDestination(
            icon: Icon(Icons.fact_check_outlined),
            selectedIcon: Icon(Icons.fact_check_rounded),
            label: AppStrings.navReview,
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon: Icon(Icons.groups_rounded),
            label: AppStrings.navStudents,
          ),
        ],
      ),
    );
  }
}
