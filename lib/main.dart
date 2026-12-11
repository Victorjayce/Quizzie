import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/providers.dart';
import 'app/router.dart';
import 'core/sethub.dart';
import 'core/widgets/app_dialog.dart';
import 'data/models/classroom.dart';
import 'features/auth/auth_notifier.dart';
import 'features/classrooms/classrooms_notifier.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  late final ProviderContainer container;
  container = ProviderContainer(
    overrides: [
      authInvalidationProvider.overrideWithValue(() {
        container.read(authProvider.notifier).forceSignOutExternal();
      }),
    ],
  );

  runApp(
    UncontrolledProviderScope(container: container, child: const QuizzieApp()),
  );
}

class QuizzieApp extends ConsumerStatefulWidget {
  const QuizzieApp({super.key});

  @override
  ConsumerState<QuizzieApp> createState() => _QuizzieAppState();
}

class _QuizzieAppState extends ConsumerState<QuizzieApp> {
  bool _handlersBound = false;
  String? _lastRoomSignature;
  Future<void> _hubSyncQueue = Future<void>.value();
  final Set<String> _preloadedRoomIds = {};
  String? _resumeForUser;
  bool _rejoinHandlerBound = false;

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final signedIn = auth.hasValue && auth.value != null;
    if (signedIn) {
      if (!_rejoinHandlerBound) {
        _rejoinHandlerBound = true;
        ref.read(quizHubClientProvider).on('QuizRejoined', _handleQuizRejoined);
      }
      final userId = auth.value!.id;
      if (_resumeForUser != userId) {
        _resumeForUser = userId;
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _resumeActiveQuiz(),
        );
      }
      final rooms = ref.watch(classroomsProvider);
      ref.listen(classroomsProvider, (_, next) {
        if (next.hasValue) _syncAndPreloadClassrooms(next.value!);
      });
      final hub = ref.read(classroomHubClientProvider);
      hub.onReconnected = () => refreshClassroomData(ref);
      if (rooms.hasValue) _syncAndPreloadClassrooms(rooms.value!);
      if (!_handlersBound) {
        bindHubHandlers(ref);
        _handlersBound = true;
      }
    } else {
      _resumeForUser = null;
      _lastRoomSignature = null;
      _preloadedRoomIds.clear();
      unawaited(ref.read(classroomHubClientProvider).dispose());
    }
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      scrollBehavior: const MaterialScrollBehavior().copyWith(
        scrollbars: false,
      ),
      title: 'Quizzie',
      theme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        useMaterial3: true,
        brightness: Brightness.light,
      ),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        useMaterial3: true,
        brightness: Brightness.dark,
      ),
      themeMode: ThemeMode.system,
      routerConfig: router,
      builder: (context, child) {
        final isDark =
            MediaQuery.platformBrightnessOf(context) == Brightness.dark;

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            // Status bar (top)
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: isDark
                ? Brightness.light
                : Brightness.dark,
            statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
            // System navigation bar (bottom)
            systemNavigationBarColor: isDark
                ? const Color(0xFF121212)
                : const Color(0xFFF6F7FB),
            systemNavigationBarIconBrightness: isDark
                ? Brightness.light
                : Brightness.dark,
            systemNavigationBarDividerColor: Colors.transparent,
          ),
          child: child!,
        );
      },
    );
  }

  Future<void> _resumeActiveQuiz() async {
    final saved = await ref.read(activeQuizStoreProvider).read();
    if (!mounted || saved == null) return;
    final classroomId = saved['classroomId'] as String?;
    if (classroomId == null) return;
    final quiz = ref.read(activeQuizStoreProvider).quizFrom(saved);
    try {
      final state = await ref
          .read(quizControllerProvider)
          .state(classroomId, quiz.id, mini: quiz.isMini);
      if (!mounted) return;
      if (state.status.toLowerCase() == 'ended') {
        await ref.read(activeQuizStoreProvider).clear();
        ref
            .read(routerProvider)
            .go(
              '/classrooms/$classroomId/quizzes/${quiz.id}/results',
              extra: {'quiz': quiz, 'staff': false, 'allResults': false},
            );
      } else if (state.status.toLowerCase() == 'live') {
        await ref.read(quizHubClientProvider).join(quiz.id, isRejoin: true);
      }
    } catch (_) {
      // Keep the saved attempt; a transient network failure can be retried next launch.
    }
  }

  void _handleQuizRejoined(List<Object?>? args) async {
    if (!mounted || args == null || args.isEmpty || args.first is! Map) return;
    final payload = Map<String, dynamic>.from(args.first as Map);
    if (payload['isRejoin'] != true) return;
    final saved = await ref.read(activeQuizStoreProvider).read();
    if (!mounted || saved == null || saved['quiz'] is! Map) return;
    final quiz = ref.read(activeQuizStoreProvider).quizFrom(saved);
    if (payload['quizId'] != quiz.id) return;
    final context = rootNavigatorKey.currentContext;
    if (context == null) return;
    if (!context.mounted) return;
    final accepted = await AppDialog.show<bool>(
      context: context,
      title: 'Rejoin quiz?',
      content: const Text(
        'You’re currently in an ongoing quiz session. Would you like to rejoin?',
      ),
      confirmText: 'Rejoin quiz',
      onConfirm: () async => true,
    );
    if (accepted == true && mounted) {
      final classroomId = saved['classroomId'] as String;
      ref
          .read(routerProvider)
          .go(
            '/classrooms/$classroomId/quizzes/${quiz.id}/play',
            extra: {'quiz': quiz},
          );
    }
  }

  void _syncAndPreloadClassrooms(List<ClassroomModel> rooms) {
    final ids = rooms.map((room) => room.id).toList()..sort();
    final signature = ids.join('|');
    if (signature == _lastRoomSignature) return;
    _lastRoomSignature = signature;

    _hubSyncQueue = _hubSyncQueue
        .then((_) async {
          if (!mounted || ref.read(authProvider).value == null) return;
          await syncClassroomHubs(rooms, ref);
          if (!mounted || ref.read(authProvider).value == null) return;

          final latestRooms =
              ref.read(classroomsProvider).value ?? const <ClassroomModel>[];
          final latestSignature = latestRooms.map((room) => room.id).toList()
            ..sort();
          if (latestSignature.join('|') != signature) return;

          final liveIds = latestRooms.map((room) => room.id).toSet();
          _preloadedRoomIds.removeWhere((id) => !liveIds.contains(id));
          final newRooms = latestRooms
              .where((room) => _preloadedRoomIds.add(room.id))
              .toList();
          preloadClassroomData(newRooms, ref);
        })
        .catchError((Object _) {
          if (_lastRoomSignature == signature) _lastRoomSignature = null;
        });
  }
}
