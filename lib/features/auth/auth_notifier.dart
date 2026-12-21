// ignore_for_file: invalid_use_of_internal_member

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/network/api_exception.dart';
import '../../data/models/user_profile.dart';
import '../attachments/attachment_store_notifier.dart';
import '../classrooms/announcements_notifier.dart';
import '../classrooms/classroom_attachment_notifier.dart';
import '../classrooms/classrooms_notifier.dart';
import '../classrooms/join_code_notifier.dart';
import '../classrooms/join_request_notifier.dart';
import '../profile/user_profile_notifier.dart';

class AuthNotifier extends AsyncNotifier<UserProfileModel?> {
  bool _showSignedOutNotification = false;

  @override
  Future<UserProfileModel?> build() async {
    final token = await ref.read(tokenStoreProvider).accessToken;
    if (token == null) return null;

    try {
      return await ref.read(userControllerProvider).getMe();
    } on ApiException catch (e) {
      if (e.kind == ApiErrorKind.unauthorized || e.statusCode == 400) {
        await _forceSignOut();
        return null;
      }
      rethrow; // let AsyncValue capture the error
    }
  }

  Future<bool> login({
    required String email,
    required String password,
    Duration minimumLoadingDuration = Duration.zero,
    bool clearErrorOnFailure = false,
  }) async {
    final stopwatch = Stopwatch()..start();
    state = const AsyncLoading<UserProfileModel?>();
    final result = await AsyncValue.guard<UserProfileModel?>(() async {
      await ref
          .read(authControllerProvider)
          .login(email: email, password: password);
      return await ref.read(userControllerProvider).getMe();
    });

    if (result.hasError) {
      final err = result.error;
      if (clearErrorOnFailure ||
          (err is ApiException && err.kind == ApiErrorKind.unauthorized)) {
        await _clearAuthData();
      }

      if (clearErrorOnFailure) {
        await _waitForMinimumLoading(stopwatch, minimumLoadingDuration);
        state = const AsyncData(null);
      } else {
        state = result;
      }
      return false;
    }

    await _waitForMinimumLoading(stopwatch, minimumLoadingDuration);
    state = result;
    return true;
  }

  Future<bool> register({
    required String userName,
    required String email,
    required String password,
    required String userRole,
  }) async {
    state = const AsyncLoading<UserProfileModel?>();
    final result = await AsyncValue.guard<UserProfileModel?>(() async {
      await ref
          .read(authControllerProvider)
          .register(
            userName: userName,
            email: email,
            password: password,
            userRole: userRole,
          );
      return null;
    });
    state = result;
    return !result.hasError;
  }

  Future<void> refreshUser() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(userControllerProvider).getMe(),
    );
  }

  Future<void> logout() async {
    state = const AsyncLoading();
    try {
      await ref.read(authControllerProvider).logout();
    } finally {
      _showSignedOutNotification = true;
      await _forceSignOut();
    }
  }

  bool consumeSignedOutNotification() {
    final shouldShow = _showSignedOutNotification;
    _showSignedOutNotification = false;
    return shouldShow;
  }

  /// Used by UserProfileNotifier after changeUsername / uploadPfp.
  void setUser(UserProfileModel user) {
    state = AsyncData(user);
  }

  /// Called by ApiClient's interceptor when refresh fails.
  Future<void> forceSignOutExternal() => _forceSignOut();

  Future<void> _forceSignOut() async {
    await _clearAuthData();
    state = const AsyncData(null);
    _invalidateUserDataProviders();
  }

  Future<void> _clearAuthData() async {
    await ref.read(tokenStoreProvider).clear();
  }

  void _invalidateUserDataProviders() {
    ref.invalidate(classroomHubClientProvider);
    ref.invalidate(quizHubClientProvider);
    ref.invalidate(classroomsProvider);
    ref.invalidate(classroomDetailProvider);
    ref.invalidate(announcementsProvider);
    ref.invalidate(classroomAttachmentsProvider);
    ref.invalidate(joinRequestsProvider);
    ref.invalidate(joinByCodeProvider);
    ref.invalidate(userProfileProvider);
    // Reload the persisted index after sign-out while retaining downloaded files.
    ref.invalidate(attachmentStoreNotifierProvider);
  }

  Future<void> _waitForMinimumLoading(
    Stopwatch stopwatch,
    Duration minimumDuration,
  ) async {
    final remaining = minimumDuration - stopwatch.elapsed;
    if (remaining > Duration.zero) await Future<void>.delayed(remaining);
  }
}

final authProvider = AsyncNotifierProvider<AuthNotifier, UserProfileModel?>(
  AuthNotifier.new,
);
