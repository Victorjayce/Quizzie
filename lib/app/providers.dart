import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/network/api_client.dart';
import '../core/network/blob_client.dart';
import '../core/storage/token_store.dart';
import '../core/storage/active_quiz_store.dart';
import '../core/realtime/classroom_hub_client.dart';
import '../core/realtime/quiz_hub_client.dart';
import '../data/controllers/announcements_controller.dart';
import '../data/controllers/analytics_controller.dart';
import '../data/controllers/attachment_controller.dart';
import '../data/controllers/auth_controller.dart';
import '../data/controllers/classroom_controller.dart';
import '../data/controllers/join_request_controller.dart';
import '../data/controllers/question_controller.dart';
import '../data/controllers/user_controller.dart';
import '../data/controllers/quiz_controller.dart';
import '../data/models/attachment_row.dart';
import '../features/auth/auth_notifier.dart';

// ── Core ─────────────────────────────────────────────────────────────────────
final tokenStoreProvider = Provider<TokenStore>((_) => TokenStore());
final activeQuizStoreProvider = Provider<ActiveQuizStore>((_) => ActiveQuizStore());
final classroomHubClientProvider = Provider<ClassroomHubClient>((ref) {
  ref.watch(authProvider.select((auth) => auth.isLoading ? null : auth.value?.id));
  final client = ClassroomHubClient(ref.watch(tokenStoreProvider));
  ref.onDispose(client.dispose);
  return client;
});
final quizHubClientProvider = Provider<QuizHubClient>((ref) { final client=QuizHubClient(ref.watch(tokenStoreProvider)); ref.onDispose(client.dispose); return client; });
final authInvalidationProvider = Provider<void Function()>((_) => () {});

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(
    tokens: ref.watch(tokenStoreProvider),
    onAuthFailure: () async => ref.read(authInvalidationProvider)(),
  );
});

final blobClientProvider = Provider<BlobClient>((_) => BlobClient());
final attachmentStoreProvider = FutureProvider<AttachmentStore>(
  (_) => AttachmentStore.open(),
);
// ── Controllers ──────────────────────────────────────────────────────────────
final authControllerProvider = Provider<AuthController>((ref) {
  return AuthController(
    dio: ref.watch(apiClientProvider).dio,
    tokens: ref.watch(tokenStoreProvider),
  );
});

final userControllerProvider = Provider<UserController>((ref) {
  return UserController(
    dio: ref.watch(apiClientProvider).dio,
    blob: ref.watch(blobClientProvider),
  );
});

final classroomControllerProvider = Provider<ClassroomController>((ref) {
  return ClassroomController(
    dio: ref.watch(apiClientProvider).dio,
    blob: ref.watch(blobClientProvider),
  );
});

final joinRequestControllerProvider = Provider<JoinRequestController>((ref) {
  return JoinRequestController(dio: ref.watch(apiClientProvider).dio);
});

final questionControllerProvider = Provider<QuestionController>((ref) {
  return QuestionController(dio: ref.watch(apiClientProvider).dio);
});

final announcementControllerProvider = Provider<AnnouncementController>((ref) {
  return AnnouncementController(dio: ref.watch(apiClientProvider).dio);
});

final analyticsControllerProvider = Provider<AnalyticsController>((ref) {
  return AnalyticsController(dio: ref.watch(apiClientProvider).dio);
});
final quizControllerProvider = Provider<QuizController>((ref) => QuizController(dio: ref.watch(apiClientProvider).dio));

// ADD THIS PROVIDER
final attachmentControllerProvider = Provider<AttachmentController>((ref) {
  return AttachmentController(
    dio: ref.watch(apiClientProvider).dio,
    blob: ref.watch(blobClientProvider),
  );
});
