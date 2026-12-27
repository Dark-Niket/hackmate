import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hackmate/app.dart';
import 'package:hackmate/application/providers/app_providers.dart';
import 'package:hackmate/core/config/app_config.dart';
import 'package:hackmate/core/theme/app_theme.dart';
import 'package:hackmate/data/repositories/auth_repository.dart';
import 'package:hackmate/domain/models/models.dart';
import 'package:hackmate/presentation/hackathons/milestone_detail_screen.dart';
import 'package:hackmate/presentation/tasks/task_detail_screen.dart';

class _EnabledDeveloperModeNotifier extends DeveloperModeNotifier {
  @override
  bool build() => true;
}

class _SignedOutAuthRepository implements AuthRepository {
  const _SignedOutAuthRepository();

  @override
  UserProfile? getCurrentUser() => null;

  @override
  Future<UserProfile?> restoreSession() async => null;

  @override
  List<TeamMember> getTeamMembers() => const <TeamMember>[];

  @override
  Future<UserProfile?> signInWithEmail({
    required String email,
    required String password,
  }) async =>
      null;

  @override
  Future<UserProfile?> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async =>
      null;

  @override
  Future<UserProfile?> attemptLightweightGoogleSignIn() async => null;

  @override
  Future<UserProfile?> signInWithGoogle() async => null;

  @override
  Future<void> signOut() async {}
}

void main() {
  group('HackMate widget flows', () {
    testWidgets(
      'Sign-in -> Home Dashboard renders NEXT UP and Needs my action',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authRepositoryProvider.overrideWithValue(
                const _SignedOutAuthRepository(),
              ),
            ],
            child: const HackMateApp(),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('Continue with Demo Workspace'), findsOneWidget);

        await tester.tap(find.text('Continue with Demo Workspace'));
        await tester.pumpAndSettle();

        expect(find.text('NEXT UP'), findsOneWidget);
        expect(find.text('My To-Dos'), findsOneWidget);
      },
    );

    testWidgets(
      'Milestone detail keeps Prepared, Submitted, and Confirmed distinct',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              developerModeProvider.overrideWith(
                _EnabledDeveloperModeNotifier.new,
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.light(),
              home: const Scaffold(
                body: MilestoneDetailScreen(
                  hackathonId: 'hack-1',
                  milestoneId: 'ms-2',
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Prepared (Ready to submit)'), findsOneWidget);
        expect(find.text('Submitted (Evidence & timestamp)'), findsOneWidget);
        expect(find.text('Confirmed (Portal receipt)'), findsOneWidget);
      },
    );

    testWidgets(
      'Task detail shows Git evidence disclaimer and review/handoff actions',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              developerModeProvider.overrideWith(
                _EnabledDeveloperModeNotifier.new,
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.light(),
              home: const TaskDetailScreen(taskId: 'task-1'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Actions & handoff'), findsOneWidget);
        expect(find.text('Submit for review'), findsOneWidget);
        expect(find.text('Technical & Git details (optional)'), findsOneWidget);

        await tester.ensureVisible(
          find.text('Technical & Git details (optional)'),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Technical & Git details (optional)'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.text(
            'Git activity is evidence only — human review is required for approval.',
          ),
        );
        expect(
          find.text(
            'Git activity is evidence only — human review is required for approval.',
          ),
          findsOneWidget,
        );
      },
    );

    test(
      'AppConfig.validate throws StateError when required config is missing',
      () {
        expect(
          () => AppConfig.validate(),
          throwsA(isA<StateError>()),
        );
      },
    );
  });
}
