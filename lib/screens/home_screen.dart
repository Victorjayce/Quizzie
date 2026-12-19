import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:quizzie/core/sethub.dart';
import 'package:quizzie/core/widgets/homeskeleton.dart';

import '../app/app_colors.dart';
import '../app/app_elevation.dart';
import '../core/widgets/app_dialog.dart';
import '../core/widgets/app_notification.dart';
import '../features/auth/auth_notifier.dart';
import '../features/classrooms/create_classroom_sheet.dart';
import '../features/classrooms/join_classroom_sheet.dart';
import '../features/classrooms/classrooms_notifier.dart';
import '../app/providers.dart';
import '../data/models/classroom.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _entranceController;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;
  bool _isVisible = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      maybeResumeQuiz(context, ref);
    });

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.05), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _entranceController,
            curve: Curves.easeOutCubic,
          ),
        );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _entranceController, curve: Curves.easeOut),
    );

    // Only animate once on load (Splash -> Home)
    Future.delayed(const Duration(milliseconds: 350), () {
      if (mounted) {
        setState(() => _isVisible = true);
        _entranceController.forward();
      }
    });
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(classroomsProvider);
    final isTutor = ref
        .watch(authProvider)
        .when(
          data: (user) => user?.globalRole?.trim().toLowerCase() == 'tutor',
          loading: () => false,
          error: (_, _) => false,
        );

    return Scaffold(
      backgroundColor: AppColor.background(context),
      body: SafeArea(
        bottom: false,
        child: AnimatedOpacity(
          opacity: _isVisible ? 1.0 : 0.0,
          duration: const Duration(milliseconds: 150),
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: SlideTransition(
              position: _slideAnimation,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  // --- Floating AppBar with Pinned Actions ---
                  SliverAppBar(
                    floating: true,
                    snap: true,
                    backgroundColor: AppColor.background(context),
                    elevation: 0,
                    automaticallyImplyLeading: false,
                    centerTitle: true,
                    leadingWidth: 180,
                    leading: Padding(
                      padding: const EdgeInsets.only(
                        left: 24,
                        top: 5,
                        bottom: 5,
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              color: AppColor.primary(context),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.school_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Quizzie',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: AppColor.primary(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                    actions: [
                      Padding(
                        padding: const EdgeInsets.only(right: 16),
                        child: IconButton(
                          icon: Icon(
                            Icons.person_outline_rounded,
                            color: AppColor.primary(context),
                            size: 28,
                          ),
                          onPressed: () => context.push('/profile'),
                        ),
                      ),
                    ],
                    // Create/Join Container (Pinned with AppBar)
                    bottom: PreferredSize(
                      preferredSize: const Size.fromHeight(72),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(30, 8, 30, 16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            if (isTutor)
                              _ActionPill(
                                icon: Icons.add_rounded,
                                label: 'Create',
                                onTap: () => _createClassroom(context, ref),
                              )
                            else
                              const SizedBox.shrink(),
                            _ActionPill(
                              icon: Icons.search_rounded,
                              label: 'Join',
                              onTap: () => _findClassroom(context, ref),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // --- Classroom List ---
                  value.when(
                    loading: () =>
                        const SliverToBoxAdapter(child: HomeScreenSkeleton()),
                    error: (error, _) => SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Text(
                          'Error: $error',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColor.foreground(context)),
                        ),
                      ),
                    ),
                    data: (items) {
                      if (items.isEmpty) {
                        return SliverFillRemaining(
                          hasScrollBody: false,
                          child: _buildEmptyState(context, isTutor, ref),
                        );
                      }
                      return SliverPadding(
                        padding: const EdgeInsets.fromLTRB(17, 0, 17, 100),
                        sliver: _AnimatedClassroomSliverList(
                          classrooms: items,
                          itemBuilder: (context, room, animation) =>
                              SizeTransition(
                                sizeFactor: animation,
                                child: FadeTransition(
                                  opacity: animation,
                                  child: Padding(
                                    padding: const EdgeInsets.only(bottom: 16),
                                    child: _ClassroomCard(
                                      room: room,
                                      hasUnread: room.hasUnread,
                                      isOwner:
                                          ref.read(authProvider).value?.id ==
                                          room.ownerId,
                                      onActionTap: () => _handleClassroomAction(
                                        context,
                                        ref,
                                        room,
                                        ref.read(authProvider).value?.id ==
                                            room.ownerId,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _handleClassroomAction(
    BuildContext context,
    WidgetRef ref,
    ClassroomModel room,
    bool isOwner,
  ) async {
    final isDelete = isOwner;
    final actionText = isDelete ? 'Close Classroom' : 'Leave Classroom';
    final confirmText = isDelete ? 'Close' : 'Leave';

    await AppDialog.show<void>(
      context: context,
      title: actionText,
      content: Text(
        isDelete
            ? 'Are you sure you want to close this classroom? This action cannot be undone and all data will be lost.'
            : 'Are you sure you want to leave this classroom? You will need a new invite code to join again.',
        style: TextStyle(
          fontSize: 15,
          color: AppColor.textSecondary(context),
          height: 1.5,
        ),
      ),
      confirmText: confirmText,
      onConfirm: () async {
        try {
          if (isDelete) {
            await ref.read(classroomControllerProvider).delete(room.id);
          } else {
            await ref.read(classroomControllerProvider).leave(room.id);
          }
        } catch (e) {
          if (context.mounted) {
            AppNotification.show(
              context,
              message: 'Failed to $confirmText classroom: $e',
              type: AppNotificationType.error,
            );
          }
          throw Exception('Failed');
        }
      },
    );
  }

  Widget _buildEmptyState(BuildContext context, bool isTutor, WidgetRef ref) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Container(
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            border: Border.all(color: AppColor.border(context)),
            borderRadius: BorderRadius.circular(24),
            color: AppColor.cardBackground(context).withValues(alpha: 0.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColor.primaryLight(context),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.meeting_room_outlined,
                  size: 40,
                  color: AppColor.primary(context),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                "You haven't joined any classrooms yet",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColor.foreground(context),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Enter a 6-character invite code from your teacher or institution to access announcements, materials, and live quizzes.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: AppColor.textSecondary(context),
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: () => _findClassroom(context, ref),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColor.primary(context),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.add_circle_outline),
                  label: const Text(
                    'Join a Classroom',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
              ),
              if (isTutor) ...[
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => _createClassroom(context, ref),
                  child: Text(
                    'Create a new classroom instead',
                    style: TextStyle(color: AppColor.primary(context)),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _findClassroom(BuildContext context, WidgetRef ref) async {
    final requestSent = await JoinClassroomSheet.show(context, ref);
    if (!context.mounted || !requestSent) return;
    AppNotification.show(
      context,
      message: 'Join request sent.',
      type: AppNotificationType.success,
    );
  }

  Future<void> _createClassroom(BuildContext context, WidgetRef ref) async {
    final classroom = await CreateClassroomSheet.show(context);
    if (!context.mounted || classroom == null) return;
    AppNotification.show(
      context,
      message: 'Classroom created.',
      type: AppNotificationType.success,
    );
    context.push('/classrooms/${classroom.id}');
  }
}

// --- Action Pill (Create/Join) ---
class _ActionPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ActionPill({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
        decoration: BoxDecoration(
          color: AppColor.background(context),
          borderRadius: BorderRadius.circular(30),
          boxShadow: AppElevation.soft(context),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColor.primaryLight(context),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 24, color: AppColor.primary(context)),
            ),
            const SizedBox(width: 10),
            Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColor.foreground(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ClassroomCard extends StatelessWidget {
  final ClassroomModel room;
  final bool hasUnread;
  final bool isOwner;
  final VoidCallback onActionTap;

  const _ClassroomCard({
    required this.room,
    required this.hasUnread,
    required this.isOwner,
    required this.onActionTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/classrooms/${room.id}'),
      child: Container(
        decoration: BoxDecoration(
          color: AppColor.cardBackground(context),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColor.border(context)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(20),
              ),
              child: Stack(
                children: [
                  AspectRatio(
                    aspectRatio: 16 / 7,
                    child: Hero(
                      tag: 'classroom_image_${room.id}',
                      child: room.imageUrl != null
                          ? Image.network(
                              room.imageUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) =>
                                  _imageFallback(context),
                            )
                          : Image.asset(
                              'lib/app/room.webp',
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) =>
                                  _imageFallback(context),
                            ),
                    ),
                  ),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.9),
                          ],
                          stops: const [0.3, 1.0],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: Color(0xFF10B981),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            'Live Quiz Active',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF10B981),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 12,
                    left: 16,
                    right: 12,
                    child: Row(
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Flexible(
                                child: Text(
                                  room.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              if (hasUnread) ...[
                                const SizedBox(width: 8),
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF3B36D9),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: onActionTap,
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.4),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              isOwner
                                  ? Icons.delete_outline_rounded
                                  : Icons.logout_rounded,
                              color: isOwner
                                  ? const Color(0xFFFF5252)
                                  : Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Icon(
                    Icons.people_outline_rounded,
                    size: 20,
                    color: AppColor.textSecondary(context),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${room.memberCount} Members',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColor.textSecondary(context),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _imageFallback(BuildContext context) => Container(
    color: AppColor.primaryLight(context),
    alignment: Alignment.center,
    child: Icon(
      Icons.school_outlined,
      size: 48,
      color: AppColor.primary(context),
    ),
  );
}

class _AnimatedClassroomSliverList extends StatefulWidget {
  const _AnimatedClassroomSliverList({
    required this.classrooms,
    required this.itemBuilder,
  });

  final List<ClassroomModel> classrooms;
  final Widget Function(BuildContext, ClassroomModel, Animation<double>)
  itemBuilder;

  @override
  State<_AnimatedClassroomSliverList> createState() =>
      _AnimatedClassroomSliverListState();
}

class _AnimatedClassroomSliverListState
    extends State<_AnimatedClassroomSliverList> {
  final GlobalKey<SliverAnimatedListState> _listKey =
      GlobalKey<SliverAnimatedListState>();
  late List<ClassroomModel> _classrooms;
  bool _syncScheduled = false;

  @override
  void initState() {
    super.initState();
    _classrooms = List.of(widget.classrooms);
  }

  @override
  void didUpdateWidget(covariant _AnimatedClassroomSliverList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_sameIds(oldWidget.classrooms, widget.classrooms)) {
      _classrooms = List.of(widget.classrooms);
      return;
    }
    if (_syncScheduled) return;
    _syncScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncScheduled = false;
      if (mounted) _syncItems();
    });
  }

  bool _sameIds(List<ClassroomModel> a, List<ClassroomModel> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].id != b[i].id) return false;
    }
    return true;
  }

  void _syncItems() {
    final target = widget.classrooms;
    final targetIds = target.map((room) => room.id).toSet();
    for (var i = _classrooms.length - 1; i >= 0; i--) {
      if (targetIds.contains(_classrooms[i].id)) continue;
      final removed = _classrooms.removeAt(i);
      _listKey.currentState?.removeItem(
        i,
        (context, animation) => widget.itemBuilder(context, removed, animation),
        duration: const Duration(milliseconds: 260),
      );
    }
    for (var i = 0; i < target.length; i++) {
      if (i < _classrooms.length && _classrooms[i].id == target[i].id) {
        _classrooms[i] = target[i];
        continue;
      }
      final existing = _classrooms.indexWhere(
        (room) => room.id == target[i].id,
      );
      if (existing >= 0) {
        final moved = _classrooms.removeAt(existing);
        _listKey.currentState?.removeItem(
          existing,
          (context, animation) => widget.itemBuilder(context, moved, animation),
          duration: const Duration(milliseconds: 180),
        );
      }
      _classrooms.insert(i, target[i]);
      _listKey.currentState?.insertItem(
        i,
        duration: const Duration(milliseconds: 260),
      );
    }
    if (_classrooms.length > target.length) {
      _classrooms.removeRange(target.length, _classrooms.length);
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) => SliverAnimatedList(
    key: _listKey,
    initialItemCount: _classrooms.length,
    itemBuilder: (context, index, animation) =>
        widget.itemBuilder(context, _classrooms[index], animation),
  );
}
