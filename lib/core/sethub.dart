import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:go_router/go_router.dart';

import '../app/providers.dart';
import '../app/router.dart';
import '../data/models/announcement.dart';
import '../data/models/classroom.dart';
import '../data/models/classroom_member.dart';
import '../data/models/join_request.dart';
import '../data/models/question.dart';
import '../data/models/topic.dart';
import '../features/auth/auth_notifier.dart';
import '../features/classrooms/announcements_notifier.dart';
import '../features/classrooms/analytics_notifier.dart';
import '../features/classrooms/classroom_attachment_notifier.dart';
import '../features/classrooms/classrooms_notifier.dart';
import '../features/classrooms/join_request_notifier.dart';
import '../features/classrooms/question_bank_notifier.dart';
import 'widgets/quiz_list_tab.dart';
import 'widgets/app_notification.dart';

Future<void> syncClassroomHubs(List<ClassroomModel> rooms, WidgetRef ref) {
  return ref
      .read(classroomHubClientProvider)
      .syncClassrooms(rooms.map((r) => r.id));
}

/// Starts loading non-analytics classroom data after hub groups are joined.
/// Futures are intentionally not awaited by the caller; providers publish each
/// result as it arrives and retain it for later navigation.
void preloadClassroomData(List<ClassroomModel> rooms, WidgetRef ref) {
  final user = ref.read(authProvider).value;
  for (final classroom in rooms) {
    final id = classroom.id;
    final detailFuture = ref.read(classroomDetailProvider(id).future);
    _fireAndForget(detailFuture);
    _fireAndForget(ref.read(announcementsProvider(id).future));
    _fireAndForget(ref.read(classroomAttachmentsProvider(id).future));

    _fireAndForget(
      detailFuture.then((detail) {
        if (ref.read(authProvider).value == null) return;
        final member = detail.members
            .where((item) => item.userId == user?.id)
            .firstOrNull;
        final role = member?.role.toLowerCase();
        final isTutor = user?.globalRole?.toLowerCase() == 'tutor';
        final isStaff =
            classroom.ownerId == user?.id ||
            role == 'owner' ||
            role == 'assistanttutor' ||
            isTutor;
        final canManageJoinRequests = isStaff || role == 'monitor';

        if (isStaff) {
          _fireAndForget(ref.read(questionBankProvider(id).future));
        }
        if (canManageJoinRequests) {
          _fireAndForget(ref.read(joinRequestsProvider(id).future));
        }
      }),
    );
  }
}

/// Refetches all non-analytics classroom state after SignalR reconnects.
Future<void> refreshClassroomData(WidgetRef ref) async {
  if (ref.read(authProvider).value == null) return;
  try {
    await ref.read(classroomsProvider.notifier).refresh();
  } catch (_) {
    // Keep using the last loaded classroom list to refresh its cached data.
  }

  final rooms = ref.read(classroomsProvider).value ?? const <ClassroomModel>[];
  try {
    await syncClassroomHubs(rooms, ref);
  } catch (_) {
    // The hub already rejoined its previous groups; continue refreshing data.
  }

  for (final room in rooms) {
    ref.invalidate(classroomDetailProvider(room.id));
    ref.invalidate(announcementsProvider(room.id));
    ref.invalidate(classroomAttachmentsProvider(room.id));
    ref.invalidate(questionBankProvider(room.id));
    ref.invalidate(joinRequestsProvider(room.id));

    final analyticsProvider = classroomAnalyticsProvider(room.id);
    if (ref.read(analyticsProvider.exists)) {
      ref.invalidate(analyticsProvider);
      _fireAndForget(ref.read(analyticsProvider.future));
    }
  }
  preloadClassroomData(rooms, ref);
}

void _fireAndForget(Future<dynamic> future) {
  unawaited(future.then<void>((_) {}, onError: (Object _, StackTrace _) {}));
}

bool _hasLoaded<T>(WidgetRef ref, ProviderBase<AsyncValue<T>> provider) {
  if (!ref.read(provider.exists)) return false;
  return ref.read(provider) is AsyncData<T>;
}

void bindHubHandlers(WidgetRef ref) {
  final hub = ref.read(classroomHubClientProvider);
  // ignore: no_leading_underscores_for_local_identifiers
  final _currentUserId = ref.read(authProvider).value?.id;
  hub.on('ClassroomDataChanged', (args) {
    if (args == null || args.isEmpty || args.first is! Map) return;
    final payload = Map<String, dynamic>.from(args.first as Map);
    final classroomId = payload['classroomId'] as String?;
    if (classroomId == null) return;
    switch (payload['area']) {
      case 'members':
      case 'classroom':
        if (ref.read(classroomDetailProvider(classroomId).exists)) {
          ref.invalidate(classroomDetailProvider(classroomId));
        }
        ref.invalidate(classroomsProvider);
        break;
      case 'joinRequests':
        ref.invalidate(classroomsProvider);
        if (ref.read(joinRequestsProvider(classroomId).exists)) {
          ref.invalidate(joinRequestsProvider(classroomId));
        }
        break;
      case 'questions':
        if (ref.read(questionBankProvider(classroomId).exists)) {
          ref.invalidate(questionBankProvider(classroomId));
        }
        break;
    }
  });
  void quizStatusNotification(List<Object?>? args, String message) {
    if (args == null || args.isEmpty || args.first is! Map) return;
    final payload = Map<String, dynamic>.from(args.first as Map);
    final title = (payload['title'] as String?)?.trim();
    final quizTitle = title?.isNotEmpty == true ? title! : 'Quiz';
    final classroomId = payload['classroomId'] as String?;
    ref.invalidate(classroomsProvider);
    if (classroomId != null) {
      ref.invalidate(classroomQuizzesProvider(classroomId));
    } else {
      for (final room
          in ref.read(classroomsProvider).value ?? const <ClassroomModel>[]) {
        ref.invalidate(classroomQuizzesProvider(room.id));
      }
    }
    _notify('$quizTitle $message');
  }

  hub.on(
    'QuizScheduled',
    (args) => quizStatusNotification(args, 'has been scheduled.'),
  );
  hub.on(
    'QuizOpened',
    (args) => quizStatusNotification(args, 'is now in the lobby.'),
  );
  hub.on(
    'QuizOngoing',
    (args) => quizStatusNotification(args, 'is now ongoing.'),
  );
  hub.on(
    'QuizCancelled',
    (args) => quizStatusNotification(args, 'was cancelled.'),
  );
  hub.on('QuizEnded', (args) => quizStatusNotification(args, 'has ended.'));
  hub.on('MiniQuizStarted', (_) => ref.invalidate(classroomsProvider));
  hub.on('QuizResultsPublished', (args) {
    if (args == null || args.isEmpty || args.first is! Map) return;
    final payload = Map<String, dynamic>.from(args.first as Map);
    final classroomId = payload['classroomId'] as String?;
    if (classroomId != null) {
      ref.invalidate(classroomQuizzesProvider(classroomId));
    }
    _notify('Quiz results have been published.');
  });

  hub.on('JoinRequestCreated', (args) {
    if (args == null || args.isEmpty || args.first is! Map) return;
    final request = JoinRequestModel.fromJson(
      Map<String, dynamic>.from(args.first as Map),
    );
    final provider = joinRequestsProvider(request.classroomId);
    if (!ref.read(provider.exists)) return;
    final inserted = ref.read(provider.notifier).addRealtime(request);
    if (inserted) {
      _notify(
        '${request.userName} requested to join ${_classroom(request.classroomId, ref)?.name ?? 'the classroom'}.',
      );
    }
  });
  hub.on('JoinRequestRejected', (args) {
    if (args == null || args.isEmpty || args.first is! Map) return;
    final payload = Map<String, dynamic>.from(args.first as Map);
    final provider = joinRequestsProvider(payload['classroomId'] as String);
    if (!ref.read(provider.exists)) return;
    ref.read(provider.notifier).removeRealtime(payload['requestId'] as String);
  });
  hub.on('ClassroomMemberAdded', (args) {
    if (args == null || args.isEmpty || args.first is! Map) return;
    final member = ClassroomMemberModel.fromJson(
      Map<String, dynamic>.from(args.first as Map),
    );
    final detailProvider = classroomDetailProvider(member.classroomId);
    final inserted = _hasLoaded(ref, detailProvider)
        ? ref.read(detailProvider.notifier).upsertMember(member)
        : true;
    if (inserted && _hasLoaded(ref, classroomsProvider)) {
      ref.read(classroomsProvider.notifier).memberAdded(member.classroomId);
    }
    final requestsProvider = joinRequestsProvider(member.classroomId);
    if (ref.read(requestsProvider.exists)) {
      ref.read(requestsProvider.notifier).removeUserRealtime(member.userId);
    }
  });
  hub.on('ClassroomApproved', (args) {
    if (args == null || args.isEmpty || args.first is! Map) return;
    ref.invalidate(classroomsProvider);
    _notify('Your classroom join request was accepted.');
  });
  hub.on('ClassroomUpdated', (args) {
    if (args == null || args.isEmpty || args.first is! Map) return;
    final classroom = ClassroomModel.fromJson(
      Map<String, dynamic>.from(args.first as Map),
    );
    ref.read(classroomsProvider.notifier).replaceClassroom(classroom);
    final detailProvider = classroomDetailProvider(classroom.id);
    if (_hasLoaded(ref, detailProvider)) {
      ref.read(detailProvider.notifier).replaceClassroom(classroom);
    }
  });
  hub.on('ClassroomMemberUpdated', (args) {
    if (args == null || args.isEmpty || args.first is! Map) return;
    final member = ClassroomMemberModel.fromJson(
      Map<String, dynamic>.from(args.first as Map),
    );
    final provider = classroomDetailProvider(member.classroomId);
    if (!_hasLoaded(ref, provider)) {
      if (member.status == 'banned' && _hasLoaded(ref, classroomsProvider)) {
        ref.read(classroomsProvider.notifier).memberRemoved(member.classroomId);
      }
      return;
    }
    final detail = ref.read(provider.notifier);
    if (member.status == 'banned') {
      if (detail.removeMember(member.userId) &&
          _hasLoaded(ref, classroomsProvider)) {
        ref.read(classroomsProvider.notifier).memberRemoved(member.classroomId);
      }
    } else if (detail.upsertMember(member)) {
      ref.read(classroomsProvider.notifier).memberAdded(member.classroomId);
    }
  });
  hub.on('MemberLeft', (args) {
    if (args == null || args.isEmpty || args.first is! Map) return;
    final payload = Map<String, dynamic>.from(args.first as Map);
    final classroomId = payload['classroomId'] as String;
    final userId = payload['userId'] as String;
    final classroom = _classroom(classroomId, ref);
    ClassroomMemberModel? member;
    final detailProvider = classroomDetailProvider(classroomId);
    if (_hasLoaded(ref, detailProvider)) {
      for (final candidate in ref.read(detailProvider).value!.members) {
        if (candidate.userId == userId) {
          member = candidate;
          break;
        }
      }
    }
    final notification =
        '${member?.userName ?? 'A member'} left ${classroom?.name ?? 'the classroom'}.';
    final removed = _hasLoaded(ref, detailProvider)
        ? ref.read(detailProvider.notifier).removeMember(userId)
        : false;
    if ((removed || !_hasLoaded(ref, detailProvider)) &&
        userId != _currentUserId &&
        _hasLoaded(ref, classroomsProvider)) {
      ref.read(classroomsProvider.notifier).memberRemoved(classroomId);
    }
    if (_currentUserId == userId) {
      ref.read(classroomsProvider.notifier).removeClassroom(classroomId);
      _invalidateClassroomData(classroomId, ref);
      unawaited(
        ref.read(classroomHubClientProvider).leaveClassroom(classroomId),
      );
      ref.read(routerProvider).go('/home');
    }
    _notify(notification);
  });
  hub.on('MembershipChanged', (args) {
    if (args == null || args.isEmpty || args.first is! Map) return;
    final payload = Map<String, dynamic>.from(args.first as Map);
    final classroomId = payload['classroomId'] as String;
    final userId = payload['userId'] as String;
    final change = payload['change'] as String? ?? '';
    if (change == 'Ban' || change == 'Kick') {
      final detailProvider = classroomDetailProvider(classroomId);
      final removed = _hasLoaded(ref, detailProvider)
          ? ref.read(detailProvider.notifier).removeMember(userId)
          : false;
      if ((removed || !_hasLoaded(ref, detailProvider)) &&
          userId != _currentUserId &&
          _hasLoaded(ref, classroomsProvider)) {
        ref.read(classroomsProvider.notifier).memberRemoved(classroomId);
      }
      if (_currentUserId == userId) {
        final classroomName =
            _classroom(classroomId, ref)?.name ?? 'this classroom';
        ref.read(classroomsProvider.notifier).removeClassroom(classroomId);
        _invalidateClassroomData(classroomId, ref);
        unawaited(
          ref.read(classroomHubClientProvider).leaveClassroom(classroomId),
        );
        ref.read(routerProvider).go('/home');
        _notify('You no longer have access to $classroomName.');
      }
    } else if (change == 'Unban' || change == 'Promote' || change == 'Demote') {
      ref.invalidate(classroomsProvider);
      if (change == 'Unban' && userId == _currentUserId) {
        _notify('Your classroom membership was restored.');
      }
      final detailProvider = classroomDetailProvider(classroomId);
      if (!_hasLoaded(ref, detailProvider)) return;
      Future.wait([
            ref.read(classroomControllerProvider).get(classroomId),
            ref.read(classroomControllerProvider).listMembers(classroomId),
          ])
          .then((results) {
            final classroom = results[0] as ClassroomModel;
            final members = results[1] as List<ClassroomMemberModel>;
            ref.read(classroomsProvider.notifier).replaceClassroom(classroom);
            final detailProvider = classroomDetailProvider(classroomId);
            if (_hasLoaded(ref, detailProvider)) {
              ref.read(detailProvider.notifier).replaceClassroom(classroom);
              ref.read(detailProvider.notifier).replaceMembers(members);
            }
          })
          .catchError((_) {});
    }
  });
  hub.on('ClassroomDeleted', (args) {
    if (args == null || args.isEmpty || args.first is! Map) return;
    final payload = Map<String, dynamic>.from(args.first as Map);
    final classroomId = payload['classroomId'] as String;
    final classroom = _classroom(classroomId, ref);
    ref.read(classroomsProvider.notifier).removeClassroom(classroomId);
    _invalidateClassroomData(classroomId, ref);
    unawaited(ref.read(classroomHubClientProvider).leaveClassroom(classroomId));
    if (ref
        .read(routerProvider)
        .routeInformationProvider
        .value
        .uri
        .path
        .startsWith('/classrooms/$classroomId')) {
      ref.read(routerProvider).go('/home');
    }
    _notify('${classroom?.name ?? 'Classroom'} was closed.');
  });
  hub.on('JoinRequestRejectedMember', (args) {
    if (args == null || args.isEmpty || args.first is! Map) return;
    final payload = Map<String, dynamic>.from(args.first as Map);
    _notify("Your request to '${payload['classroomName'] ?? 'the classroom'}' was rejected.");
  });
  hub.on('AnnouncementPosted', (args) {
    if (args == null || args.isEmpty || args.first is! Map) return;
    final dto = Map<String, dynamic>.from(args.first as Map);
    ref.invalidate(classroomsProvider);
    final authorAnnouncement = AnnouncementModel.fromJson(
      dto,
      classroomId: dto['classroomId'] as String,
    );
    final announcement = authorAnnouncement.copyWith(
      isRead: authorAnnouncement.authorId == _currentUserId
          ? authorAnnouncement.isRead
          : false,
    );
    final provider = announcementsProvider(announcement.classroomId);
    if (!_hasLoaded(ref, provider)) return;
    final inserted = ref.read(provider.notifier).upsertRealtime(announcement);
    if (inserted) {
      _notify(
        '${_classroom(announcement.classroomId, ref)?.name ?? 'Classroom'} announcement posted.',
      );
    }
  });
  hub.on('AnnouncementPinned', (args) {
    if (args == null || args.isEmpty || args.first is! Map) return;
    final payload = Map<String, dynamic>.from(args.first as Map);
    final id = payload['announcementId'] as String;
    final pinned = payload['pinned'] as bool;
    final classroomId = payload['classroomId'] as String;
    final provider = announcementsProvider(classroomId);
    if (!_hasLoaded(ref, provider)) return;
    ref.read(provider.notifier).applyPinnedRealtime(id, pinned);
    _notify(
      '${_classroom(classroomId, ref)?.name ?? 'Classroom'} announcement ${pinned ? 'pinned' : 'unpinned'}.',
    );
  });
  hub.on('ReactionUpdated', (args) {
    if (args == null || args.isEmpty || args.first is! Map) return;
    final payload = Map<String, dynamic>.from(args.first as Map);
    final id = payload['announcementId'] as String;
    final raw = Map<String, dynamic>.from(payload['counts'] as Map);
    final counts = raw.map(
      (key, value) => MapEntry(key, (value as num).toInt()),
    );
    final classroomId = payload['classroomId'] as String;
    final provider = announcementsProvider(classroomId);
    if (!_hasLoaded(ref, provider)) return;
    ref.read(provider.notifier).applyReactionsRealtime(id, counts);
  });
  hub.on('AnnouncementDeleted', (args) {
    if (args == null || args.isEmpty || args.first is! Map) return;
    final payload = Map<String, dynamic>.from(args.first as Map);
    ref.invalidate(classroomsProvider);
    final id = payload['announcementId'] as String;
    final classroomId = payload['classroomId'] as String;
    final provider = announcementsProvider(classroomId);
    if (!_hasLoaded(ref, provider)) return;
    _fireAndForget(ref.read(provider.notifier).removeRealtime(id));
  });
  hub.on('QuestionCreated', (args) {
    if (args == null || args.isEmpty || args.first is! Map) return;
    final dto = Map<String, dynamic>.from(args.first as Map);
    final question = QuestionModel.fromJson(
      dto,
      classroomId: dto['classroomId'] as String,
    );
    final provider = questionBankProvider(question.classroomId!);
    if (!_hasLoaded(ref, provider)) return;
    ref.read(provider.notifier).upsertQuestion(question);
  });
  hub.on('QuestionUpdated', (args) {
    if (args == null || args.isEmpty || args.first is! Map) return;
    final dto = Map<String, dynamic>.from(args.first as Map);
    final question = QuestionModel.fromJson(
      dto,
      classroomId: dto['classroomId'] as String,
    );
    final provider = questionBankProvider(question.classroomId!);
    if (!_hasLoaded(ref, provider)) return;
    ref.read(provider.notifier).upsertQuestion(question);
  });
  hub.on('QuestionDeleted', (args) {
    if (args == null || args.isEmpty || args.first is! Map) return;
    final payload = Map<String, dynamic>.from(args.first as Map);
    final provider = questionBankProvider(payload['classroomId'] as String);
    if (!_hasLoaded(ref, provider)) return;
    ref.read(provider.notifier).removeQuestion(payload['id'] as String);
  });
  hub.on('QuestionDeactivated', (args) {
    if (args == null || args.isEmpty || args.first is! Map) return;
    final payload = Map<String, dynamic>.from(args.first as Map);
    final provider = questionBankProvider(payload['classroomId'] as String);
    if (!_hasLoaded(ref, provider)) return;
    ref
        .read(provider.notifier)
        .setQuestionStatus(payload['id'] as String, 'inactive');
  });
  hub.on('QuestionReactivated', (args) {
    if (args == null || args.isEmpty || args.first is! Map) return;
    final payload = Map<String, dynamic>.from(args.first as Map);
    final provider = questionBankProvider(payload['classroomId'] as String);
    if (!_hasLoaded(ref, provider)) return;
    ref
        .read(provider.notifier)
        .setQuestionStatus(payload['id'] as String, 'active');
  });
  hub.on('TopicCreated', (args) {
    if (args == null || args.isEmpty || args.first is! Map) return;
    final dto = Map<String, dynamic>.from(args.first as Map);
    final provider = questionBankProvider(dto['classroomId'] as String);
    if (!_hasLoaded(ref, provider)) return;
    ref.read(provider.notifier).upsertTopic(TopicModel.fromJson(dto));
  });
  hub.on('TopicUpdated', (args) {
    if (args == null || args.isEmpty || args.first is! Map) return;
    final dto = Map<String, dynamic>.from(args.first as Map);
    final provider = questionBankProvider(dto['classroomId'] as String);
    if (!_hasLoaded(ref, provider)) return;
    ref.read(provider.notifier).upsertTopic(TopicModel.fromJson(dto));
  });
}

void _invalidateClassroomData(String classroomId, WidgetRef ref) {
  ref.invalidate(classroomDetailProvider(classroomId));
  ref.invalidate(announcementsProvider(classroomId));
  ref.invalidate(classroomAttachmentsProvider(classroomId));
  ref.invalidate(questionBankProvider(classroomId));
  ref.invalidate(joinRequestsProvider(classroomId));
  ref.invalidate(classroomAnalyticsProvider(classroomId));
}

ClassroomModel? _classroom(String id, WidgetRef ref) {
  for (final room
      in ref.read(classroomsProvider).value ?? const <ClassroomModel>[]) {
    if (room.id == id) return room;
  }
  return null;
}

void _notify(String message) {
  final overlay = rootNavigatorKey.currentState?.overlay;
  if (overlay != null) {
    AppNotification.showOnOverlay(overlay, message: message);
  }
}

Future<void> maybeResumeQuiz(BuildContext context, WidgetRef ref) async {
  final store = ref.read(activeQuizStoreProvider);
  final saved = await store.read();
  if (saved == null || !context.mounted) return;

  final classroomId = saved['classroomId'] as String?;
  if (classroomId == null) return;
  final quiz = store.quizFrom(saved);

  // Verify quiz is actually still live — otherwise clear and stay on home.
  try {
    final state = await ref
        .read(quizControllerProvider)
        .state(classroomId, quiz.id, mini: quiz.isMini);
    if (!context.mounted) return;
    if (state.isCompleted) {
      context.go(
        '/classrooms/$classroomId/quizzes/${quiz.id}/results',
        extra: {'quiz': quiz, 'staff': false, 'allResults': false},
      );
    } else {
      context.push(
        '/classrooms/$classroomId/quizzes/${quiz.id}/play',
        extra: {'quiz': quiz},
      );
    }
  } catch (_) {
    await store.clear();
  }
}
