import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/models/classroom.dart';
import '../../data/models/classroom_member.dart';
import '../auth/auth_notifier.dart';

class ClassroomsNotifier extends AsyncNotifier<List<ClassroomModel>> {
  @override
  Future<List<ClassroomModel>> build() {
    final userId = ref.watch(authProvider.select(
      (auth) => auth.isLoading ? null : auth.value?.id,
    ));
    if (userId == null) return Future.value(const <ClassroomModel>[]);
    return ref.read(classroomControllerProvider).listMine();
  }

  /// Keeps the old list visible while reloading.
  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }

  void replaceClassroom(ClassroomModel classroom) {
    final current = state.value ?? const <ClassroomModel>[];
    var replaced = false;
    final updated = current.map((item) {
      if (item.id != classroom.id) return item;
      replaced = true;
      return classroom;
    }).toList();
    if (!replaced) updated.add(classroom);
    state = AsyncData(updated);
  }

  void replaceAll(List<ClassroomModel> classrooms) {
    state = AsyncData(classrooms);
  }

  void removeClassroom(String classroomId) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(current.where((room) => room.id != classroomId).toList());
  }

  void memberAdded(String classroomId) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(current.map((room) => room.id == classroomId
        ? room.copyWith(memberCount: room.memberCount + 1)
        : room).toList());
  }

  void memberRemoved(String classroomId) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(current.map((room) => room.id == classroomId
        ? room.copyWith(memberCount: room.memberCount > 0 ? room.memberCount - 1 : 0)
        : room).toList());
  }

  /// Throws on failure so the UI can show an error; the list stays intact.
  Future<ClassroomModel> create(String name) async {
    final isTutor = ref.read(authProvider).when(
      data: (user) => user?.globalRole?.trim().toLowerCase() == 'tutor',
      loading: () => false,
      error: (_, _) => false,
    );
    if (!isTutor) {
      throw StateError('Only tutors can create classrooms.');
    }

    final created = await ref.read(classroomControllerProvider).create(name);
    final current =
        state.value ?? const <ClassroomModel>[]; // valueOrNull → value
    state = AsyncData([...current, created]);
    return created;
  }
}

final classroomsProvider =
    AsyncNotifierProvider<ClassroomsNotifier, List<ClassroomModel>>(
      ClassroomsNotifier.new,
    );

// ── Detail for a single classroom ────────────────────────────────────────────

class ClassroomDetailData {
  final ClassroomModel classroom;
  final List<ClassroomMemberModel> members;

  const ClassroomDetailData({required this.classroom, required this.members});
}

class ClassroomDetailNotifier extends AsyncNotifier<ClassroomDetailData> {
  // Family argument passed via constructor, not via a FamilyAsyncNotifier base.
  ClassroomDetailNotifier(this.classroomId);
  final String classroomId;
  final List<ClassroomMemberModel> _pendingRealtimeMembers = [];
  final Set<String> _removedRealtimeMemberIds = {};

  @override
  Future<ClassroomDetailData> build() async {
    final ctl = ref.read(classroomControllerProvider);
    // Classroom membership and summary updates arrive through the classroom hub;
    // initial data is fetched here when a detail cache is first opened.
    final results = await Future.wait([
      ctl.get(classroomId),
      ctl.listMembers(classroomId),
    ]);
    final classroom = results[0] as ClassroomModel;
    final members = results[1] as List<ClassroomMemberModel>;
    for (final member in _pendingRealtimeMembers) {
      final index = members.indexWhere((m) => m.userId == member.userId);
      if (index < 0) { members.add(member); } else { members[index] = member; }
    }
    _pendingRealtimeMembers.clear();
    return ClassroomDetailData(
      classroom: classroom,
      members: members,
    );
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }

  void replaceClassroom(ClassroomModel classroom) {
    final current = state.value;
    state = AsyncData(
      ClassroomDetailData(
        classroom: classroom,
        members: current?.members ?? const <ClassroomMemberModel>[],
      ),
    );
  }

  void replaceMembers(List<ClassroomMemberModel> members) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(ClassroomDetailData(classroom: current.classroom, members: members));
  }

  bool upsertMember(ClassroomMemberModel member) {
    _removedRealtimeMemberIds.remove(member.userId);
    final current = state.value;
    if (current == null) {
      final index = _pendingRealtimeMembers.indexWhere((m) => m.userId == member.userId);
      final inserted = index < 0;
      if (inserted) { _pendingRealtimeMembers.add(member); } else { _pendingRealtimeMembers[index] = member; }
      return inserted;
    }
    final members = [...current.members];
    final index = members.indexWhere((m) => m.userId == member.userId);
    final inserted = index < 0;
    if (inserted) { members.add(member); } else { members[index] = member; }
    state = AsyncData(ClassroomDetailData(
      classroom: current.classroom.copyWith(memberCount: members.length), members: members,
    ));
    return inserted;
  }

  bool removeMember(String userId) {
    if (!_removedRealtimeMemberIds.add(userId)) return false;
    final current = state.value;
    if (current != null) {
      final members = [...current.members];
      members.removeWhere((m) => m.userId == userId);
      state = AsyncData(ClassroomDetailData(
        classroom: current.classroom.copyWith(memberCount: members.length),
        members: members,
      ));
    }
    _pendingRealtimeMembers.removeWhere((m) => m.userId == userId);
    return true;
  }

  void upsert(ClassroomModel classroom) {
    replaceClassroom(classroom);
  }

  Future<void> uploadImage({
    required List<int> bytes,
    required String contentType,
  }) async {
    final current = state.value;
    if (current == null) return;
    final updated = await ref
        .read(classroomControllerProvider)
        .uploadImage(
          classroomId: classroomId,
          bytes: bytes,
          contentType: contentType,
        );
    state = AsyncData(
      ClassroomDetailData(classroom: updated, members: current.members),
    );
  }
}

// Keep detail data alive while navigating between classroom routes. Explicit refresh is the only read invalidation.
final classroomDetailProvider =
    AsyncNotifierProvider.family<
      ClassroomDetailNotifier,
      ClassroomDetailData,
      String
    >(
      ClassroomDetailNotifier.new, // constructor takes `String classroomId`
    );
