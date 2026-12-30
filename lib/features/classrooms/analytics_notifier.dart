import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/models/classroom_analytics.dart';

class ClassroomAnalyticsNotifier
    extends AsyncNotifier<ClassroomAnalyticsModel> {
  ClassroomAnalyticsNotifier(this.classroomId);
  final String classroomId;

  @override
  Future<ClassroomAnalyticsModel> build(){
    return ref.read(analyticsControllerProvider).getClassroomAnalytics(classroomId);
  }

  Future<void> refresh() async {
    final previous = state.value;
    if (previous == null) {
      state = const AsyncLoading();
    }
    state = await AsyncValue.guard(
      () => ref
          .read(analyticsControllerProvider)
          .getClassroomAnalytics(classroomId),
    );
  }
}

final classroomAnalyticsProvider =
    AsyncNotifierProvider.family<
      ClassroomAnalyticsNotifier,
      ClassroomAnalyticsModel,
      String
    >(ClassroomAnalyticsNotifier.new);
