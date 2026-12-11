import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/providers.dart';
import '../../../data/models/join_request.dart';

class JoinRequestsNotifier extends AsyncNotifier<List<JoinRequestModel>> {
  JoinRequestsNotifier(this.classroomId);
  final String classroomId;
  final List<JoinRequestModel> _pendingUpserts = [];
  final Set<String> _pendingRequestRemovals = {};
  final Set<String> _pendingUserRemovals = {};

  @override
  Future<List<JoinRequestModel>> build() async {
    final requests = await ref
        .read(joinRequestControllerProvider)
        .listPending(classroomId);
    for (final request in _pendingUpserts) {
      _upsert(requests, request);
    }
    for (final requestId in _pendingRequestRemovals) {
      requests.removeWhere((request) => request.id == requestId);
    }
    for (final userId in _pendingUserRemovals) {
      requests.removeWhere((request) => request.userId == userId);
    }
    _pendingUpserts.clear();
    _pendingRequestRemovals.clear();
    _pendingUserRemovals.clear();
    return requests;
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }

  Future<void> approve(String requestId) async {
    await ref.read(joinRequestControllerProvider).approve(
          classroomId: classroomId,
          requestId: requestId,
        );
    // Optimistic: remove row locally, no full reload needed.
    final current = state.value ?? const <JoinRequestModel>[];
    state = AsyncData(current.where((r) => r.id != requestId).toList());
  }

  Future<void> reject(String requestId) async {
    await ref.read(joinRequestControllerProvider).reject(
          classroomId: classroomId,
          requestId: requestId,
        );
    final current = state.value ?? const <JoinRequestModel>[];
    state = AsyncData(current.where((r) => r.id != requestId).toList());
  }

  Future<void> clearAll() async {
    await ref.read(joinRequestControllerProvider).clear(classroomId);
    state = const AsyncData([]);
  }

  bool addRealtime(JoinRequestModel request) {
    _pendingRequestRemovals.remove(request.id);
    _pendingUserRemovals.remove(request.userId);
    final current = state.value;
    if (current == null) {
      final existed = _pendingUpserts.any((item) => item.id == request.id);
      _upsert(_pendingUpserts, request);
      return !existed;
    }
    final existed = current.any((item) => item.id == request.id);
    final updated = [...current];
    _upsert(updated, request);
    state = AsyncData(updated);
    return !existed;
  }

  void removeRealtime(String requestId) {
    final current = state.value;
    if (current == null) {
      _pendingRequestRemovals.add(requestId);
      _pendingUpserts.removeWhere((request) => request.id == requestId);
      return;
    }
    state = AsyncData(current.where((r) => r.id != requestId).toList());
  }

  void removeUserRealtime(String userId) {
    final current = state.value;
    if (current == null) {
      _pendingUserRemovals.add(userId);
      _pendingUpserts.removeWhere((request) => request.userId == userId);
      return;
    }
    state = AsyncData(current.where((r) => r.userId != userId).toList());
  }

  void _upsert(List<JoinRequestModel> requests, JoinRequestModel request) {
    final index = requests.indexWhere((item) => item.id == request.id);
    if (index < 0) {
      requests.add(request);
    } else {
      requests[index] = request;
    }
  }
}

final joinRequestsProvider = AsyncNotifierProvider.family<JoinRequestsNotifier, List<JoinRequestModel>, String>(
  JoinRequestsNotifier.new,
);
