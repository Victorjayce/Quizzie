import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../data/models/classroom.dart';

class JoinByCodeNotifier extends Notifier<AsyncValue<ClassroomModel?>> {
  @override
  AsyncValue<ClassroomModel?> build() => const AsyncData(null);

  Future<void> findClassroom(String code) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref
          .read(classroomControllerProvider)
          .getByJoinCode(code.trim().toUpperCase()),
    );
  }

  Future<void> sendRequest(String classroomId) {
    return ref.read(joinRequestControllerProvider).create(classroomId);
  }

  void reset() {
    state = const AsyncData(null);
  }
}

final joinByCodeProvider =
    NotifierProvider<JoinByCodeNotifier, AsyncValue<ClassroomModel?>>(
      JoinByCodeNotifier.new,
    );
