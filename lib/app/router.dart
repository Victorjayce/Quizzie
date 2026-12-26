import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/models/user_profile.dart';
import '../features/auth/auth_notifier.dart';
import '../screens/classroom_detail_screen.dart';
import '../screens/auth_screen.dart';
import '../screens/classroom_settings_screen.dart';
import '../screens/question_bank_screen.dart';
import '../screens/classroom_analytics_screen.dart';
import '../screens/home_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/quiz_editor_screen.dart';
import '../screens/quiz_lobby_screen.dart';
import '../screens/quiz_results_screen.dart';
import '../screens/quiz_player_screen.dart';
import '../screens/quiz_integrity_screen.dart';
import '../data/models/quiz.dart';
import 'splash_screen.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  final authListenable = ValueNotifier<AsyncValue<UserProfileModel?>>(
    ref.read(authProvider),
  );
  ref.listen<AsyncValue<UserProfileModel?>>(authProvider, (_, next) {
    authListenable.value = next;
  });
  ref.onDispose(authListenable.dispose);

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/',
    refreshListenable: authListenable,
    redirect: (context, state) {
      final auth = authListenable.value;
      final loc = state.matchedLocation;
      final onAuthPage = loc == '/auth' || loc == '/login' || loc == '/signup';
      final onSplash = loc == '/';

      if (auth.isLoading && !auth.hasValue && !onAuthPage) {
        return onSplash ? null : '/';
      }

      final user = auth.value;

      if (user == null) {
        return onAuthPage ? null : '/auth';
      }

      if (onSplash || onAuthPage) return '/home';
      return null;
    },
    routes: [
      GoRoute(
        path: '/',
        pageBuilder: (_, _) => const NoTransitionPage(child: SplashScreen()),
      ),
      GoRoute(
        path: '/auth',
        pageBuilder: (_, _) => const CupertinoPage(child: AuthScreen()),
      ),
      GoRoute(
        path: '/home',
        pageBuilder: (_, _) => const CupertinoPage(child: HomeScreen()),
      ),
      GoRoute(
        path: '/classrooms/:id',
        pageBuilder: (_, state) => CupertinoPage(
          child: ClassroomDetailScreen(
            classroomId: state.pathParameters['id']!,
          ),
        ),
      ),
      GoRoute(
        path: '/profile',
        pageBuilder: (_, state) => CustomTransitionPage(
          key: state.pageKey,
          child: const ProfileScreen(),
          transitionDuration: const Duration(milliseconds: 320),
          reverseTransitionDuration: const Duration(milliseconds: 260),
          transitionsBuilder: (context, animation, _, child) {
            final progress = animation.drive(
              CurveTween(curve: Curves.easeOutCubic),
            );
            return FadeTransition(
              opacity: progress,
              child: SlideTransition(
                position: progress.drive(
                  Tween(begin: const Offset(0.035, 0), end: Offset.zero),
                ),
                child: child,
              ),
            );
          },
        ),
      ),
      GoRoute(
        path: '/classrooms/:id/settings',
        pageBuilder: (_, state) => CupertinoPage(
          child: ClassroomSettingsScreen(
            classroomId: state.pathParameters['id']!,
          ),
        ),
      ),
      GoRoute(
        path: '/classrooms/:id/questions',
        pageBuilder: (_, state) => CupertinoPage(
          child: QuestionBankScreen(classroomId: state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: '/classrooms/:id/analytics',
        pageBuilder: (_, state) => CupertinoPage(
          child: ClassroomAnalyticsScreen(
            classroomId: state.pathParameters['id']!,
          ),
        ),
      ),
      GoRoute(
        path: '/classrooms/:id/quizzes/:quizId/lobby',
        pageBuilder: (_, state) {
          final args = state.extra as Map<String, dynamic>;
          return CupertinoPage(
            child: QuizLobbyScreen(
              classroomId: state.pathParameters['id']!,
              quiz: args['quiz'] as QuizModel,
              staff: args['staff'] as bool,
            ),
          );
        },
      ),
      GoRoute(
        path: '/classrooms/:id/quizzes/:quizId/results',
        pageBuilder: (_, state) {
          final args = state.extra as Map<String, dynamic>;
          return CupertinoPage(
            child: QuizResultsScreen(
              classroomId: state.pathParameters['id']!,
              quiz: args['quiz'] as QuizModel,
              staff: args['staff'] as bool,
              allResults: args['allResults'] as bool? ?? false,
              currentUserId: args['currentUserId'] as String?,
            ),
          );
        },
      ),
      GoRoute(
        path: '/classrooms/:id/quizzes/:quizId/play',
        pageBuilder: (_, state) {
          final args = state.extra as Map<String, dynamic>;
          return CupertinoPage(
            child: QuizPlayerScreen(
              classroomId: state.pathParameters['id']!,
              quiz: args['quiz'] as QuizModel,
            ),
          );
        },
      ),
      GoRoute(
        path: '/classrooms/:id/quizzes/:quizId/integrity',
        pageBuilder: (_, state) {
          final args = state.extra as Map<String, dynamic>;
          return CupertinoPage(
            child: QuizIntegrityScreen(
              classroomId: state.pathParameters['id']!,
              quiz: args['quiz'] as QuizModel,
            ),
          );
        },
      ),
      GoRoute(
        path: '/classrooms/:id/quizzes/new',
        builder: (context, state) => QuizEditorScreen(
          classroomId: state.pathParameters['id']!,
          role: (state.extra as Map?)?['role'] as String? ?? 'student',
        ),
      ),
      GoRoute(
        path: '/classrooms/:id/quizzes/:qid/edit',
        builder: (context, state) {
          final extra = state.extra as Map?;
          return QuizEditorScreen(
            classroomId: state.pathParameters['id']!,
            role: extra?['role'] as String? ?? 'student',
            existing: extra?['quiz'] as QuizModel?,
            startNow: extra?['startNow'] == true,
          );
        },
      ),
    ],
  );
});
