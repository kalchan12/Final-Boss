import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/features/arena/presentation/arena_screen.dart';
import 'package:final_boss/features/auth/domain/user_profile.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:final_boss/features/auth/presentation/login_screen.dart';
import 'package:final_boss/features/checkin/presentation/study_session_screen.dart';
import 'package:final_boss/features/game_lock/presentation/game_lock_overlay_screen.dart';
import 'package:final_boss/features/game_lock/presentation/game_lock_setup_screen.dart';
import 'package:final_boss/features/home/presentation/student_home_screen.dart';
import 'package:final_boss/features/mentor/presentation/add_student_screen.dart';
import 'package:final_boss/features/mentor/presentation/mentor_dashboard_screen.dart';
import 'package:final_boss/features/mentor/presentation/mentor_questions_screen.dart';
import 'package:final_boss/features/mentor/presentation/mentor_review_screen.dart';
import 'package:final_boss/features/mentor/presentation/mentor_settings_screen.dart';
import 'package:final_boss/features/mentor/presentation/mentor_student_detail_screen.dart';
import 'package:final_boss/features/mentor/presentation/mentor_students_screen.dart';
import 'package:final_boss/features/mentor/presentation/mentor_subjects_screen.dart';
import 'package:final_boss/features/plan/presentation/plan_screen.dart';
import 'package:final_boss/features/practice/presentation/practice_screen.dart';
import 'package:final_boss/features/profile/presentation/profile_screen.dart';
import 'package:final_boss/features/submissions/presentation/upload_work_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Route paths used across Final Boss.
class AppRoutes {
  const AppRoutes._();

  static const String splash = '/splash';
  static const String login = '/login';

  static const String studentHome = '/student/home';
  static const String studentPlan = '/student/plan';
  static const String studentArena = '/student/arena';
  static const String studentProfile = '/student/profile';
  static const String studentSession = '/student/session';
  static const String studentUpload = '/student/upload';
  static const String studentPractice = '/student/practice';
  static const String studentGameLock = '/student/game-lock';
  static const String studentGameLockSetup = '/student/game-lock-setup';

  static const String mentorDashboard = '/mentor/dashboard';
  static const String mentorReview = '/mentor/review';
  static const String mentorStudents = '/mentor/students';
  static const String mentorSettings = '/mentor/settings';
  static const String mentorAddStudent = '/mentor/students/add';
  static const String mentorSubjects = '/mentor/students/subjects';
  static const String mentorQuestions = '/mentor/questions';
  static const String mentorStudentDetail = '/mentor/student';
}

class _RouterNotifier extends ChangeNotifier {
  _RouterNotifier(Ref ref) {
    ref.listen<AuthSessionState>(
      authControllerProvider,
      (_, _) => notifyListeners(),
    );
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final notifier = _RouterNotifier(ref);
  ref.onDispose(notifier.dispose);

  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: notifier,
    redirect: (context, state) {
      final authState = ref.read(authControllerProvider);
      final location = state.matchedLocation;

      if (authState.isBootstrapping) {
        return location == AppRoutes.splash ? null : AppRoutes.splash;
      }

      final role = authState.role;
      if (role == null) {
        return location == AppRoutes.login ? null : AppRoutes.login;
      }

      switch (role) {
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
        path: AppRoutes.splash,
        builder: (context, state) => const _SessionLoadingScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.studentSession,
        builder: (context, state) {
          final args = state.extra as StudySessionArgs;
          return StudySessionScreen(args: args);
        },
      ),
      GoRoute(
        path: AppRoutes.studentUpload,
        builder: (context, state) => const UploadWorkScreen(),
      ),
      GoRoute(
        path: AppRoutes.studentPractice,
        builder: (context, state) => const PracticeScreen(),
      ),
      GoRoute(
        path: AppRoutes.studentGameLock,
        builder: (context, state) => const GameLockOverlayScreen(),
      ),
      GoRoute(
        path: AppRoutes.studentGameLockSetup,
        builder: (context, state) => const GameLockSetupScreen(),
      ),
      GoRoute(
        path: AppRoutes.mentorQuestions,
        builder: (context, state) => const MentorQuestionsScreen(),
      ),
      GoRoute(
        path: '${AppRoutes.mentorStudentDetail}/:id',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          final name = state.extra as String?;
          return MentorStudentDetailScreen(studentId: id, studentName: name);
        },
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
                routes: [
                  GoRoute(
                    path: 'add',
                    builder: (context, state) => const AddStudentScreen(),
                  ),
                  GoRoute(
                    path: 'subjects',
                    builder: (context, state) => const MentorSubjectsScreen(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.mentorSettings,
                builder: (context, state) => const MentorSettingsScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

class _SessionLoadingScreen extends StatelessWidget {
  const _SessionLoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: AppColors.primary),
            SizedBox(height: AppSpacing.lg),
            Text(AppStrings.loadingSession, style: AppTextStyles.caption),
          ],
        ),
      ),
    );
  }
}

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
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: AppStrings.navSettings,
          ),
        ],
      ),
    );
  }
}
