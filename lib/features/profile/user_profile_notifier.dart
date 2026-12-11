import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/providers.dart';
import '../auth/auth_notifier.dart';

class UserProfileNotifier extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<bool> changeUsername(String newUsername) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final updated = await ref.read(userControllerProvider).changeUsername(newUsername);
      ref.read(authProvider.notifier).setUser(updated);
    });
    return !state.hasError;
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(userControllerProvider).changePassword(
            currentPassword: currentPassword,
            newPassword: newPassword,
          );
    });
    return !state.hasError;
  }

  Future<bool> uploadPfp({
    required List<int> bytes,
    required String contentType,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final updated = await ref.read(userControllerProvider).uploadPfp(
            bytes: bytes,
            contentType: contentType,
          );
      ref.read(authProvider.notifier).setUser(updated);
    });
    return !state.hasError;
  }

  Future<bool> removePfp() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(userControllerProvider).deletePfp();
      // Local UserProfileModel.pfpUrl is now stale; refresh to get server truth.
      await ref.read(authProvider.notifier).refreshUser();
    });
    return !state.hasError;
  }
}

final userProfileProvider =
    NotifierProvider<UserProfileNotifier, AsyncValue<void>>(
  UserProfileNotifier.new,
);