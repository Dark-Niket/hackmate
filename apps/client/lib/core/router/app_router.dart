import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:hackmate/application/providers/app_providers.dart';
import 'package:hackmate/presentation/auth/onboarding_screen.dart';
import 'package:hackmate/presentation/auth/sign_in_screen.dart';
import 'package:hackmate/presentation/calendar/calendar_screen.dart';
import 'package:hackmate/presentation/git/git_activity_screen.dart';
import 'package:hackmate/presentation/hackathons/hackathon_detail_screen.dart';
import 'package:hackmate/presentation/hackathons/hackathon_form_screen.dart';
import 'package:hackmate/presentation/hackathons/hackathon_list_screen.dart';
import 'package:hackmate/presentation/hackathons/milestone_detail_screen.dart';
import 'package:hackmate/presentation/home/home_dashboard_screen.dart';
import 'package:hackmate/presentation/notifications/notifications_screen.dart';
import 'package:hackmate/presentation/settings/settings_screen.dart';
import 'package:hackmate/presentation/shell/app_shell.dart';
import 'package:hackmate/presentation/tasks/task_board_screen.dart';
import 'package:hackmate/presentation/tasks/task_detail_screen.dart';
import 'package:hackmate/presentation/team/team_screen.dart';

class _RouterRefreshNotifier extends ChangeNotifier {
  _RouterRefreshNotifier(Ref ref) {
    ref.listen(authUserProvider, (_, __) => notifyListeners());
    ref.listen(loginAnimationProvider, (_, __) => notifyListeners());
  }
}

CustomTransitionPage<void> _tabPage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 180),
    reverseTransitionDuration: const Duration(milliseconds: 150),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(
        opacity: CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        ),
        child: child,
      );
    },
  );
}

/// Application router configured with auth-guarded shell and deep-link routes.
final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier(ref);
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    initialLocation: '/sign-in',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final user = ref.read(authUserProvider).valueOrNull;
      final location = state.uri.path;
      final isAuthRoute = location == '/sign-in' || location == '/onboarding';

      if (user == null) {
        return isAuthRoute ? null : '/sign-in';
      }

      if (location == '/sign-in') {
        if (ref.read(loginAnimationProvider)) {
          return null;
        }
        return '/';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/sign-in',
        builder: (context, state) => const SignInScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) => AppShell(
          location: state.uri.path,
          child: child,
        ),
        routes: [
          GoRoute(
            path: '/',
            pageBuilder: (context, state) => _tabPage(
              state,
              const HomeDashboardScreen(),
            ),
          ),
          GoRoute(
            path: '/hackathons',
            pageBuilder: (context, state) => _tabPage(
              state,
              const HackathonListScreen(),
            ),
          ),
          GoRoute(
            path: '/tasks',
            pageBuilder: (context, state) => _tabPage(
              state,
              const TaskBoardScreen(),
            ),
          ),
          GoRoute(
            path: '/calendar',
            pageBuilder: (context, state) => _tabPage(
              state,
              const CalendarScreen(),
            ),
          ),
          GoRoute(
            path: '/team',
            pageBuilder: (context, state) => _tabPage(
              state,
              const TeamScreen(),
            ),
          ),
          GoRoute(
            path: '/git',
            pageBuilder: (context, state) => _tabPage(
              state,
              const GitActivityScreen(),
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/hackathons/new',
        builder: (context, state) => const HackathonFormScreen(),
      ),
      GoRoute(
        path: '/hackathons/:id',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return HackathonDetailScreen(hackathonId: id);
        },
      ),
      GoRoute(
        path: '/hackathons/:id/milestones/:milestoneId',
        builder: (context, state) {
          final hackathonId = state.pathParameters['id']!;
          final milestoneId = state.pathParameters['milestoneId']!;
          return MilestoneDetailScreen(
            hackathonId: hackathonId,
            milestoneId: milestoneId,
          );
        },
      ),
      GoRoute(
        path: '/tasks/:id',
        builder: (context, state) {
          final taskId = state.pathParameters['id']!;
          return TaskDetailScreen(taskId: taskId);
        },
      ),
      GoRoute(
        path: '/notifications',
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
    ],
  );
});
