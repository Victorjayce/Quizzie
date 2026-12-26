import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/providers.dart';
import 'app/router.dart';
import 'core/sethub.dart';
import 'core/realtime/classroom_hub_client.dart';
import 'core/widgets/app_dialog.dart';
import 'core/widgets/glass_border.dart';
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
  ClassroomHubClient? _boundHub;
  String? _lastRoomSignature;
  Future<void> _hubSyncQueue = Future<void>.value();
  final Set<String> _preloadedRoomIds = {};
  String? _resumeForUser;
  String? _sessionUserId;
  int _sessionGeneration = 0;

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final userId = auth.isLoading ? null : auth.value?.id;
    final signedIn = userId != null;
    if (_sessionUserId != userId) {
      _sessionUserId = userId;
      _sessionGeneration++;
      _lastRoomSignature = null;
      _preloadedRoomIds.clear();
      _boundHub = null;
      _resumeForUser = null;
      _hubSyncQueue = Future<void>.value();
    }
    if (signedIn) {
      if (_resumeForUser != userId) {
        _resumeForUser = userId;
        final generation = _sessionGeneration;
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _resumeActiveQuiz(generation),
        );
      }
      final rooms = ref.watch(classroomsProvider);
      ref.listen(classroomsProvider, (_, next) {
        if (!next.isLoading && next.hasValue) {
          _syncAndPreloadClassrooms(next.value!);
        }
      });
      final hub = ref.read(classroomHubClientProvider);
      hub.onReconnected = () => refreshClassroomData(ref);
      if (!rooms.isLoading && rooms.hasValue) {
        _syncAndPreloadClassrooms(rooms.value!);
      }
      if (!identical(_boundHub, hub)) {
        bindHubHandlers(ref);
        _boundHub = hub;
      }
    } else {
      _resumeForUser = null;
      _lastRoomSignature = null;
      _preloadedRoomIds.clear();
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
        dropdownMenuTheme: const DropdownMenuThemeData(
          menuStyle: MenuStyle(
            shape: WidgetStatePropertyAll(GlassMenuBorder()),
            elevation: WidgetStatePropertyAll(0),
            side: WidgetStatePropertyAll(BorderSide.none),
          ),
        ),
        popupMenuTheme: const PopupMenuThemeData(
          shape: GlassMenuBorder(),
          elevation: 0,
          color: Colors.white,
        ),
      ),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        useMaterial3: true,
        brightness: Brightness.dark,
        dropdownMenuTheme: const DropdownMenuThemeData(
          menuStyle: MenuStyle(
            shape: WidgetStatePropertyAll(GlassMenuBorder(dark: true)),
            elevation: WidgetStatePropertyAll(0),
            side: WidgetStatePropertyAll(BorderSide.none),
          ),
        ),
        popupMenuTheme: const PopupMenuThemeData(
          shape: GlassMenuBorder(dark: true),
          elevation: 0,
          color: Colors.black,
        ),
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

  Future<void> _resumeActiveQuiz(int generation) async {
    try {
      final ongoing = await ref.read(quizControllerProvider).ongoing();
      if (!mounted || generation != _sessionGeneration || ongoing == null) {
        return;
      }
      final context = rootNavigatorKey.currentContext;
      if (context == null || !context.mounted) return;
      final accepted = await AppDialog.show<bool>(
        context: context,
        title: 'Rejoin quiz?',
        content: Text(
          '${ongoing.quiz.title} is still running. Would you like to rejoin?',
        ),
        confirmText: 'Rejoin quiz',
        onConfirm: () async => true,
      );
      if (accepted == true && mounted && generation == _sessionGeneration) {
        ref
            .read(routerProvider)
            .go(
              '/classrooms/${ongoing.classroomId}/quizzes/${ongoing.quiz.id}/play',
              extra: {'quiz': ongoing.quiz},
            );
      }
    } catch (_) {
      // A later login can retry if the API is unavailable.
    }
  }

  void _syncAndPreloadClassrooms(List<ClassroomModel> rooms) {
    final generation = _sessionGeneration;
    final ids = rooms.map((room) => room.id).toList()..sort();
    final signature = ids.join('|');
    if (signature == _lastRoomSignature) return;
    _lastRoomSignature = signature;

    _hubSyncQueue = _hubSyncQueue
        .then((_) async {
          if (!mounted ||
              generation != _sessionGeneration ||
              ref.read(authProvider).isLoading ||
              ref.read(authProvider).value?.id != _sessionUserId) {
            return;
          }
          final currentRooms = ref.read(classroomsProvider);
          if (currentRooms.isLoading || !currentRooms.hasValue) {
            if (_lastRoomSignature == signature) _lastRoomSignature = null;
            return;
          }
          final currentIds = currentRooms.value!.map((room) => room.id).toList()
            ..sort();
          if (currentIds.join('|') != signature) {
            if (_lastRoomSignature == signature) _lastRoomSignature = null;
            return;
          }
          await syncClassroomHubs(rooms, ref);
          if (!mounted ||
              generation != _sessionGeneration ||
              ref.read(authProvider).isLoading ||
              ref.read(authProvider).value?.id != _sessionUserId) {
            return;
          }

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
          if (generation == _sessionGeneration &&
              _lastRoomSignature == signature) {
            _lastRoomSignature = null;
          }
        });
  }
}
