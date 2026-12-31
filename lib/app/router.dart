import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/widgets/app_reveal.dart';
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
const _routeRevealDelay = Duration(milliseconds: 300);

final routerProvider = Provider<GoRouter>(
  (_) => GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        pageBuilder: (_, state) =>
            CupertinoPage(key: state.pageKey, child: const SplashScreen()),
      ),
      GoRoute(
        path: '/auth',
        pageBuilder: (_, state) => CustomTransitionPage(
          key: state.pageKey,
          child: const PopScope(canPop: false, child: AuthScreen()),
          transitionDuration: const Duration(milliseconds: 1500),
          reverseTransitionDuration: const Duration(milliseconds: 500),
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
        path: '/home',
        pageBuilder: (_, state) => CustomTransitionPage(
          key: state.pageKey,
          child: const PopScope(canPop: false, child: HomeScreen()),
          transitionDuration: const Duration(milliseconds: 1500),
          reverseTransitionDuration: const Duration(milliseconds: 500),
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
        path: '/classrooms/:id',
        pageBuilder: (_, state) => CustomTransitionPage(
          key: state.pageKey,
          child: ClassroomDetailScreen(
            classroomId: state.pathParameters['id']!,
          ),
          transitionDuration: const Duration(milliseconds: 200),
          reverseTransitionDuration: const Duration(milliseconds: 250),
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
        path: '/profile',
        pageBuilder: (_, state) => CustomTransitionPage(
          key: state.pageKey,
          child: const ProfileScreen(),
          transitionDuration: const Duration(milliseconds: 500),
          reverseTransitionDuration: const Duration(milliseconds: 250),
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
        pageBuilder: (_, state) => CustomTransitionPage(
          key: state.pageKey,
          child: ClassroomSettingsScreen(
            classroomId: state.pathParameters['id']!,
          ),
          transitionDuration: const Duration(milliseconds: 500),
          reverseTransitionDuration: const Duration(milliseconds: 250),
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
        path: '/classrooms/:id/questions',
        pageBuilder: (_, state) => CustomTransitionPage(
          key: state.pageKey,
          child: QuestionBankScreen(classroomId: state.pathParameters['id']!),
          transitionDuration: const Duration(milliseconds: 500),
          reverseTransitionDuration: const Duration(milliseconds: 250),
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
          return CustomTransitionPage(
            key: state.pageKey,
            child: AppReveal(
              delay: _routeRevealDelay,
              child: QuizLobbyScreen(
                classroomId: state.pathParameters['id']!,
                quiz: args['quiz'] as QuizModel,
                staff: args['staff'] as bool,
              ),
            ),
            transitionDuration: const Duration(milliseconds: 500),
            reverseTransitionDuration: const Duration(milliseconds: 250),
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
          );
        },
      ),
      GoRoute(
        path: '/classrooms/:id/quizzes/:quizId/results',
        pageBuilder: (_, state) {
          final args = state.extra as Map<String, dynamic>;
          return CustomTransitionPage(
            key: state.pageKey,
            child: AppReveal(
              delay: _routeRevealDelay,
              child: QuizResultsScreen(
                classroomId: state.pathParameters['id']!,
                quiz: args['quiz'] as QuizModel,
                staff: args['staff'] as bool,
                allResults: args['allResults'] as bool? ?? false,
                currentUserId: args['currentUserId'] as String?,
              ),
            ),
            transitionDuration: const Duration(milliseconds: 500),
            reverseTransitionDuration: const Duration(milliseconds: 250),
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
          );
        },
      ),
      GoRoute(
        path: '/classrooms/:id/quizzes/:quizId/play',
        pageBuilder: (_, state) {
          final args = state.extra as Map<String, dynamic>;
          return CustomTransitionPage(
            key: state.pageKey,
            child: AppReveal(
              delay: _routeRevealDelay,
              child: QuizPlayerScreen(
                classroomId: state.pathParameters['id']!,
                quiz: args['quiz'] as QuizModel,
              ),
            ),
            transitionDuration: const Duration(milliseconds: 500),
            reverseTransitionDuration: const Duration(milliseconds: 250),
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
          );
        },
      ),
      GoRoute(
        path: '/classrooms/:id/quizzes/:quizId/integrity',
        pageBuilder: (_, state) {
          final args = state.extra as Map<String, dynamic>;
          return CustomTransitionPage(
            key: state.pageKey,
            child: AppReveal(
              delay: _routeRevealDelay,
              child: QuizIntegrityScreen(
                classroomId: state.pathParameters['id']!,
                quiz: args['quiz'] as QuizModel,
              ),
            ),
            transitionDuration: const Duration(milliseconds: 500),
            reverseTransitionDuration: const Duration(milliseconds: 250),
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
          );
        },
      ),
      GoRoute(
        path: '/classrooms/:id/quizzes/new',
        pageBuilder: (_, state) => CustomTransitionPage(
          key: state.pageKey,
          child: AppReveal(
            delay: _routeRevealDelay,
            child: QuizEditorScreen(
              classroomId: state.pathParameters['id']!,
              role: (state.extra as Map?)?['role'] as String? ?? 'student',
            ),
          ),
          transitionDuration: const Duration(milliseconds: 500),
          reverseTransitionDuration: const Duration(milliseconds: 250),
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
        path: '/classrooms/:id/quizzes/:qid/edit',
        pageBuilder: (_, state) {
          final extra = state.extra as Map?;
          return CustomTransitionPage(
            key: state.pageKey,
            child: AppReveal(
              delay: _routeRevealDelay,
              child: QuizEditorScreen(
                classroomId: state.pathParameters['id']!,
                role: extra?['role'] as String? ?? 'student',
                existing: extra?['quiz'] as QuizModel?,
                startNow: extra?['startNow'] == true,
              ),
            ),
            transitionDuration: const Duration(milliseconds: 500),
            reverseTransitionDuration: const Duration(milliseconds: 250),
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
          );
        },
      ),
    ],
  ),
);
