import 'package:quizzie/core/widgets/app_button.dart';

import '../core/widgets/floating_icon_button.dart';
import '../core/widgets/quizzie_avatar.dart';

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:quizzie/core/widgets/attachment_row.dart';
import 'package:quizzie/core/widgets/detail_skeleton.dart';

import '../app/app_colors.dart';
import '../app/providers.dart';
import '../core/widgets/announcement_card.dart';
import '../core/widgets/app_dialog.dart';
import '../core/widgets/app_notification.dart';
import '../core/widgets/glass_border.dart';
import '../core/widgets/quizzie_bg.dart';
import '../core/widgets/glass_button.dart';
import '../core/widgets/create_announcement_sheet.dart';
import '../core/widgets/quiz_list_tab.dart';
import '../features/auth/auth_notifier.dart';
import '../features/classrooms/classroom_attachment_notifier.dart';
import '../features/classrooms/classrooms_notifier.dart';
import '../features/classrooms/announcements_notifier.dart';
import '../features/classrooms/join_request_notifier.dart';
import '../data/models/classroom.dart';
import '../data/models/classroom_member.dart';
import '../data/models/join_request.dart';
import '../data/models/announcement.dart';

class ClassroomDetailScreen extends ConsumerStatefulWidget {
  final String classroomId;
  const ClassroomDetailScreen({super.key, required this.classroomId});

  @override
  ConsumerState<ClassroomDetailScreen> createState() =>
      _ClassroomDetailScreenState();
}

class _ClassroomDetailScreenState extends ConsumerState<ClassroomDetailScreen>
    with TickerProviderStateMixin {
  static const double _kExpandedHeight = 240.0;

  late AnimationController _entranceController;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;
  bool _isVisible = false;
  late TabController _tabController;
  final ValueNotifier<int> _announcementVisibilityTick = ValueNotifier(0);
  final GlobalKey<NestedScrollViewState> _nestedScrollKey =
      GlobalKey<NestedScrollViewState>();
  ScrollPosition? _lastInnerScrollPosition;

  // Bottom Nav State
  bool _isBottomNavVisible = true;
  bool _isScrollingDown = false;
  bool _showBackToTop = false;
  bool _isMarkingAllRead = false;
  final Set<String> _selectedAnnouncementIds = {};
  bool _isSelectingAnnouncements = false;
  bool _isDeletingAnnouncements = false;
  bool _quizTabVisible = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    // Syncs navbar immediately during swipe
    _tabController.animation!.addListener(() {
      if (!mounted) return;
      final visible = _activeTabIndex == 1;
      if (visible && !_quizTabVisible) unawaited(_markQuizzesViewed());
      _quizTabVisible = visible;
      setState(() {});
    });

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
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

    Future.delayed(const Duration(milliseconds: 350), () {
      if (mounted) {
        setState(() => _isVisible = true);
        _entranceController.forward();
      }
    });
  }

  Future<void> _markQuizzesViewed() async {
    try {
      await ref
          .read(classroomControllerProvider)
          .markQuizzesViewed(widget.classroomId);
      if (mounted) ref.invalidate(classroomsProvider);
    } catch (_) {
      // The next visit can retry marking the quiz list as viewed.
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _entranceController.dispose();
    _announcementVisibilityTick.dispose();
    super.dispose();
  }

  /// Active tab index that flips at half-swipe so navbar updates in sync.
  int get _activeTabIndex {
    final animation = _tabController.animation;
    return animation != null ? animation.value.round() : _tabController.index;
  }

  /// Scroll offset at which the SliverAppBar has fully collapsed (image gone,
  /// only the toolbar remains).
  double get _appBarCollapseThreshold => _kExpandedHeight - kToolbarHeight;

  String _formatRole(String role) {
    if (role.isEmpty) return 'Member';
    final lower = role.toLowerCase();
    if (lower == 'tutor' || lower == 'owner') return 'Tutor';
    if (lower == 'assistanttutor' || lower == 'assistant') {
      return 'Assistant Tutor';
    }
    if (lower == 'monitor') return 'Monitor';
    if (lower == 'student') return 'Student';
    return role[0].toUpperCase() + role.substring(1);
  }

  bool _handleScroll(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) return false;

    if (notification is ScrollUpdateNotification) {
      if (notification.depth > 0 && notification.context != null) {
        _lastInnerScrollPosition = Scrollable.maybeOf(notification.context!)
            ?.position;
      }

      final nestedState = _nestedScrollKey.currentState;
      final outerOffset =
          nestedState != null && nestedState.outerController.hasClients
          ? nestedState.outerController.position.pixels
          : 0.0;

      // Only allow the nav hide/show to trigger once the flexible space image
      // has fully collapsed into the appbar.
      final isAppBarCollapsed = outerOffset >= _appBarCollapseThreshold;

      final totalOffset = notification.depth == 0
          ? notification.metrics.pixels
          : outerOffset + notification.metrics.pixels;
      final shouldShowBackToTop = totalOffset > 120;

      var changed = false;
      final delta = notification.scrollDelta;

      if (isAppBarCollapsed) {
        if (delta != null && delta > 0 && !_isScrollingDown) {
          _isScrollingDown = true;
          _isBottomNavVisible = false;
          changed = true;
        } else if (delta != null && delta < 0 && _isScrollingDown) {
          _isScrollingDown = false;
          _isBottomNavVisible = true;
          changed = true;
        }
      } else {
        // Before collapse, keep the nav visible.
        if (!_isBottomNavVisible) {
          _isBottomNavVisible = true;
          _isScrollingDown = false;
          changed = true;
        }
      }

      if (shouldShowBackToTop != _showBackToTop) {
        _showBackToTop = shouldShowBackToTop;
        changed = true;
      }

      if (changed && mounted) setState(() {});
    }
    return false;
  }

  Future<void> _scrollToTop() async {
    final nestedState = _nestedScrollKey.currentState;
    if (nestedState == null) return;

    const duration = Duration(milliseconds: 450);
    const curve = Curves.easeOutCubic;
    final animations = <Future<void>>[];
    final innerPosition = _lastInnerScrollPosition;

    if (innerPosition != null &&
        innerPosition.hasContentDimensions &&
        innerPosition.pixels > innerPosition.minScrollExtent) {
      animations.add(
        innerPosition.animateTo(
          innerPosition.minScrollExtent,
          duration: duration,
          curve: curve,
        ),
      );
    }

    for (final position in nestedState.outerController.positions) {
      if (position.hasContentDimensions &&
          position.pixels > position.minScrollExtent) {
        animations.add(
          position.animateTo(
            position.minScrollExtent,
            duration: duration,
            curve: curve,
          ),
        );
      }
    }

    await Future.wait(animations);
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = ref.watch(authProvider).value?.id;
    final isGlobalTutor = ref
        .watch(authProvider)
        .when(
          data: (user) => user?.globalRole?.trim().toLowerCase() == 'tutor',
          loading: () => false,
          error: (_, _) => false,
        );

    final classroomsState = ref.watch(classroomsProvider);
    ClassroomModel? classroom;
    if (classroomsState.hasValue) {
      for (final c in classroomsState.value!) {
        if (c.id == widget.classroomId) {
          classroom = c;
          break;
        }
      }
    }

    if (classroom == null) {
      return Scaffold(
        backgroundColor: AppColor.background(context),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final detailState = ref.watch(classroomDetailProvider(widget.classroomId));
    final members = detailState.value?.members ?? [];
    final hasUnread = classroom.hasUnread;

    final ownerMember = members
        .where((m) => m.userId == classroom!.ownerId)
        .firstOrNull;
    final ownerPfpUrl = ownerMember?.pfpUrl;

    final myMemberInfo = members
        .where((m) => m.userId == currentUserId)
        .firstOrNull;
    final myRole = myMemberInfo?.role ?? 'Student';
    final normalizedMyRole = myRole.trim().toLowerCase();
    final canShowSettings =
        normalizedMyRole != 'student' && normalizedMyRole != 'monitor';

    final joinRequestsState = ref.watch(
      joinRequestsProvider(widget.classroomId),
    );
    final pendingRequests = joinRequestsState.value ?? [];

    final canManageRequests =
        isGlobalTutor ||
        myRole.toLowerCase() == 'assistanttutor' ||
        myRole.toLowerCase() == 'monitor';
    final showJoinRequestsBadge =
        canManageRequests && pendingRequests.isNotEmpty;

    final activeTab = _activeTabIndex;

    return Scaffold(
      backgroundColor: AppColor.background(context),
      extendBody: true,
      body: Stack(
        children: [
          AnimatedOpacity(
            opacity: _isVisible ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 150),
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: NotificationListener<ScrollNotification>(
                  onNotification: _handleScroll,
                  child: NestedScrollView(
                    key: _nestedScrollKey,
                    physics: const AlwaysScrollableScrollPhysics(),
                    headerSliverBuilder: (context, innerBoxIsScrolled) {
                      return [
                        SliverAppBar(
                          expandedHeight: _kExpandedHeight,
                          floating: false,
                          pinned: true,
                          backgroundColor: innerBoxIsScrolled
                              ? Colors.black.withValues(alpha: 0.6)
                              : Colors.transparent,
                          elevation: 0,
                          scrolledUnderElevation: 0,
                          surfaceTintColor: Colors.transparent,
                          leading: Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: FloatingIconButton(
                              icon: Icons.arrow_back_rounded,
                              tooltip: 'Back',
                              color: const Color(0xFF333333),
                              iconColor: Colors.white,
                              onPressed: () => context.pop(),
                            ),
                          ),
                          actions: [
                            if (canShowSettings)
                              Padding(
                                padding: const EdgeInsets.all(8.0),
                                child: FloatingIconButton(
                                  icon: Icons.settings_outlined,
                                  tooltip: 'Classroom settings',
                                  color: const Color(0xFF333333),
                                  iconColor: Colors.white,
                                  onPressed: () => context.push(
                                    '/classrooms/${classroom!.id}/settings',
                                  ),
                                ),
                              ),
                          ],
                          flexibleSpace: FlexibleSpaceBar(
                            background: Stack(
                              fit: StackFit.expand,
                              children: [
                                Hero(
                                  tag: 'classroom_image_${classroom!.id}',
                                  child: classroom.imageUrl != null
                                      ? Image.network(
                                          classroom.imageUrl!,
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
                                DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Colors.transparent,
                                        Colors.black.withValues(alpha: 0.85),
                                      ],
                                      stops: const [0.4, 1.0],
                                    ),
                                  ),
                                ),
                                Positioned(
                                  bottom: 16,
                                  left: 16,
                                  right: 16,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      QuizzieBg(
                                        color: AppColor.primary(context),
                                        variant: true,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 6,
                                        ),
                                        borderRadius: BorderRadius.circular(12),
                                        child: Text(
                                          classroom.joinCode ?? 'No Code',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            letterSpacing: 1.2,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        classroom.name,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 24,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Transform.translate(
                                offset: const Offset(0, -12),
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: AppColor.cardBackground(context),
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(24),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: [
                                          QuizzieAvatar(
                                            name: classroom.ownerName,
                                            imageUrl: ownerPfpUrl,
                                            radius: 16,
                                          ),
                                          const SizedBox(width: 8),
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Tutor',
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  color: AppColor.textSecondary(
                                                    context,
                                                  ),
                                                ),
                                              ),
                                              Text(
                                                classroom.ownerName,
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w600,
                                                  color: AppColor.foreground(
                                                    context,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.people_outline,
                                            size: 18,
                                            color: AppColor.textSecondary(
                                              context,
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            '${classroom.memberCount} Members',
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              color: AppColor.foreground(
                                                context,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Positioned(
                                left: 0,
                                right: 0,
                                bottom: 0,
                                height: 12,
                                child: ColoredBox(
                                  color: AppColor.cardBackground(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ];
                    },
                    body: TabBarView(
                      controller: _tabController,
                      children: [
                        _buildAnnouncementsTab(
                          context,
                          isGlobalTutor,
                          isGlobalTutor || normalizedMyRole == 'monitor',
                          currentUserId,
                          members,
                          hasUnread,
                        ),
                        QuizListTab(classroomId: classroom.id, role: myRole),
                        _buildPracticeDocsTab(context),
                        _buildMembersTab(
                          context,
                          members,
                          currentUserId,
                          myRole,
                          isGlobalTutor,
                          pendingRequests,
                          joinRequestsState.isLoading,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Back-to-top FAB — available on all tabs, aligned with navbar line.
          AnimatedPositioned(
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeInOutCubic,
            bottom: _showBackToTop ? 24 : -80,
            right: 24,
            child: IgnorePointer(
              ignoring: !_showBackToTop,
              child: AnimatedOpacity(
                opacity: _showBackToTop ? 1 : 0,
                duration: const Duration(milliseconds: 250),
                child: GlassFab(
                  onPressed: _scrollToTop,
                  backgroundColor: AppColor.cardBackground(context),
                  foregroundColor: AppColor.primary(context),
                  tooltip: 'Back to top',
                  icon: Icons.arrow_upward_rounded,
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: AnimatedBuilder(
        animation: _tabController.animation!,
        builder: (context, child) {
          return IgnorePointer(
            ignoring: !_isBottomNavVisible,
            child: AnimatedSlide(
              offset: _isBottomNavVisible ? Offset.zero : const Offset(0, 1.5),
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeInOutCubic,
              child: AnimatedOpacity(
                opacity: _isBottomNavVisible ? 1 : 0,
                duration: const Duration(milliseconds: 250),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 24, bottom: 24),
                    child: Align(
                      alignment: Alignment.bottomLeft,
                      child: GlassBorder(
                        borderRadius: BorderRadius.circular(32),
                        color: AppColor.glassSurface(context),
                        child: Container(
                          height: 64,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          decoration: BoxDecoration(
                            color: AppColor.cardBackground(context),
                            borderRadius: BorderRadius.circular(32),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _ClassroomNavItem(
                                icon: Icons.forum_outlined,
                                activeIcon: Icons.forum_rounded,
                                label: 'Posts',
                                isActive: activeTab == 0,
                                onTap: () => _tabController.animateTo(0),
                              ),
                              _ClassroomNavItem(
                                icon: Icons.quiz_outlined,
                                activeIcon: Icons.quiz_rounded,
                                label: 'Quizzes',
                                isActive: activeTab == 1,
                                onTap: () => _tabController.animateTo(1),
                              ),
                              _ClassroomNavItem(
                                icon: Icons.folder_open_outlined,
                                activeIcon: Icons.folder_open_rounded,
                                label: 'Docs',
                                isActive: activeTab == 2,
                                onTap: () => _tabController.animateTo(2),
                              ),
                              _ClassroomNavItem(
                                icon: Icons.people_outline,
                                activeIcon: Icons.people_rounded,
                                label: 'Members',
                                isActive: activeTab == 3,
                                hasBadge: showJoinRequestsBadge,
                                onTap: () => _tabController.animateTo(3),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // --- TAB 1: ANNOUNCEMENTS ---
  Widget _buildAnnouncementsTab(
    BuildContext context,
    bool isStaff,
    bool canCreatePost,
    String? currentUserId,
    List<ClassroomMemberModel> members,
    bool hasUnread,
  ) {
    final announcementsState = ref.watch(
      announcementsProvider(widget.classroomId),
    );
    final showMarkAll =
        hasUnread ||
        (announcementsState.value?.any(
              (announcement) => !announcement.isRead,
            ) ??
            false);
    final isSelectingAnnouncements = _isSelectingAnnouncements;

    return Stack(
      children: [
        announcementsState.when(
          loading: () => ClassroomDetailSkeleton(),
          error: (e, _) => Center(
            child: Text(
              'Error: $e',
              style: TextStyle(color: AppColor.foreground(context)),
            ),
          ),
          data: (announcements) {
            if (announcements.isEmpty) return _buildEmptyAnnouncements(context);

            final sorted = List<AnnouncementModel>.from(announcements)
              ..sort((a, b) {
                if (a.isPinned != b.isPinned) {
                  return a.isPinned ? -1 : 1;
                }
                if (a.isRead != b.isRead) {
                  return a.isRead ? 1 : -1;
                }
                final byCreatedAt = b.createdAt.compareTo(a.createdAt);
                return byCreatedAt != 0 ? byCreatedAt : b.id.compareTo(a.id);
              });

            return NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (notification.metrics.axis == Axis.vertical) {
                  _announcementVisibilityTick.value++;
                  if (notification.metrics.extentAfter < 500) {
                    ref
                        .read(
                          announcementsProvider(widget.classroomId).notifier,
                        )
                        .loadMore();
                  }
                }
                return false;
              },
              child: _AnimatedAnnouncementList(
                items: sorted,
                padding: EdgeInsets.fromLTRB(
                  12,
                  showMarkAll || isSelectingAnnouncements ? 68 : 24,
                  12,
                  100,
                ),
                itemBuilder: (context, item, animation) {
                  final member = members
                      .where((m) => m.userId == item.authorId)
                      .firstOrNull;

                  String authorRole = 'Member';
                  if (member != null) {
                    authorRole = _formatRole(member.role);
                  }

                  final isSelected = _selectedAnnouncementIds.contains(item.id);
                  return SizeTransition(
                    sizeFactor: animation,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: GestureDetector(
                        onLongPress: isStaff
                            ? () => setState(() {
                                _isSelectingAnnouncements = true;
                                _selectedAnnouncementIds.add(item.id);
                              })
                            : null,
                        onTap: isSelectingAnnouncements
                            ? () => setState(() {
                                if (isSelected) {
                                  _selectedAnnouncementIds.remove(item.id);
                                } else {
                                  _selectedAnnouncementIds.add(item.id);
                                }
                              })
                            : null,
                        child: Stack(
                          children: [
                            _AnnouncementVisibilityTracker(
                              key: ValueKey(item.id),
                              scrollTick: _announcementVisibilityTick,
                              onVisible: () => ref
                                  .read(
                                    announcementsProvider(widget.classroomId)
                                        .notifier,
                                  )
                                  .markRead(item.id),
                              child: AnnouncementCard(
                                announcement: item,
                                authorRole: authorRole,
                                authorPfpUrl: member?.pfpUrl,
                                isStaff: isStaff,
                                classroomId: widget.classroomId,
                                onPinToggle: () =>
                                    _confirmPinToggle(context, item),
                                onReact: (emoji) => ref
                                    .read(
                                      announcementsProvider(widget.classroomId)
                                          .notifier,
                                    )
                                    .react(item.id, emoji),
                              ),
                            ),
                            if (isSelectingAnnouncements)
                              Positioned(
                                top: 8,
                                right: 8,
                                child: Material(
                                  color: isSelected
                                      ? AppColor.primary(context)
                                      : AppColor.cardBackground(context),
                                  shape: const CircleBorder(),
                                  child: Icon(
                                    isSelected
                                        ? Icons.check
                                        : Icons.circle_outlined,
                                    color: isSelected
                                        ? Colors.white
                                        : AppColor.primary(context),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),

        // New Post FAB — only on announcements tab. Stacks above back-to-top
        // when that's visible, and hides with the navbar on scroll-down.
        if (canCreatePost)
          AnimatedPositioned(
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeInOutCubic,
            bottom: !_isBottomNavVisible ? -80 : (_showBackToTop ? 100 : 24),
            right: 24,
            child: IgnorePointer(
              ignoring: !_isBottomNavVisible,
              child: AnimatedOpacity(
                opacity: _isBottomNavVisible ? 1 : 0,
                duration: const Duration(milliseconds: 250),
                child: GlassFab(
                  onPressed: () => _showCreateAnnouncementSheet(context, ref),
                  backgroundColor: AppColor.primary(context),
                  foregroundColor: Colors.white,
                  tooltip: 'New Post',
                  icon: Icons.campaign_rounded,
                ),
              ),
            ),
          ),

        if (isSelectingAnnouncements)
          Positioned(
            top: 12,
            left: 24,
            child: Material(
              elevation: 2,
              color: AppColor.cardBackground(context),
              borderRadius: BorderRadius.circular(24),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Cancel selection',
                    onPressed: () => setState(() {
                      _isSelectingAnnouncements = false;
                      _selectedAnnouncementIds.clear();
                    }),
                    icon: const Icon(Icons.close),
                  ),
                  Text('${_selectedAnnouncementIds.length} selected'),
                  IconButton(
                    tooltip: 'Delete selected announcements',
                    onPressed:
                        _isDeletingAnnouncements ||
                            _selectedAnnouncementIds.isEmpty
                        ? null
                        : () => _confirmDeleteSelectedAnnouncements(context),
                    icon: _isDeletingAnnouncements
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.delete_outline),
                  ),
                ],
              ),
            ),
          ),

        if (showMarkAll)
          Positioned(
            top: 12,
            right: 24,
            child: AppButton.filled(
              onPressed: _isMarkingAllRead
                  ? null
                  : () async {
                      setState(() => _isMarkingAllRead = true);
                      try {
                        await ref
                            .read(
                              announcementsProvider(widget.classroomId)
                                  .notifier,
                            )
                            .markAllRead();
                      } finally {
                        if (mounted) setState(() => _isMarkingAllRead = false);
                      }
                    },
              style: FilledButton.styleFrom(
                backgroundColor: AppColor.primaryLight(context),
                foregroundColor: AppColor.primary(context),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                minimumSize: const Size(0, 36),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                transitionBuilder: (child, animation) => SizeTransition(
                  sizeFactor: animation,
                  axis: Axis.horizontal,
                  alignment: Alignment.center,
                  child: FadeTransition(opacity: animation, child: child),
                ),
                child: _isMarkingAllRead
                    ? SizedBox(
                        key: const ValueKey('loading'),
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColor.primary(context),
                        ),
                      )
                    : Row(
                        key: const ValueKey('text'),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.mark_email_read_outlined,
                            size: 18,
                            color: AppColor.primary(context),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Mark all as read',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppColor.primary(context),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
      ],
    );
  }

  // --- TAB 3: PRACTICE DOCS ---
  Widget _buildPracticeDocsTab(BuildContext context) {
    final docsState = ref.watch(
      classroomAttachmentsProvider(widget.classroomId),
    );

    return docsState.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Text(
          'Error: $e',
          style: TextStyle(color: AppColor.foreground(context)),
        ),
      ),
      data: (attachments) {
        final docs = attachments;

        if (docs.isEmpty) {
          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              GlassBorder(
                borderRadius: BorderRadius.circular(16),
                color: AppColor.glassSurface(context),
                child: Container(
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: AppColor.background(context),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.folder_open_outlined,
                        size: 48,
                        color: AppColor.primary(context),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No Practice Attachments',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColor.foreground(context),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Images and study materials shared in announcements will be available here.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColor.textSecondary(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 120),
          itemCount: docs.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) => AttachmentRowWidget(
            attachment: docs[index],
            classroomId: widget.classroomId,
            showActions: true,
          ),
        );
      },
    );
  }

  Future<void> _confirmPinToggle(
    BuildContext context,
    AnnouncementModel item,
  ) async {
    final isPinning = !item.isPinned;
    await AppDialog.show<void>(
      context: context,
      title: isPinning ? 'Pin Announcement' : 'Unpin Announcement',
      content: Text(
        isPinning
            ? 'Are you sure you want to pin this announcement? This will unpin any other currently pinned announcement.'
            : 'Are you sure you want to unpin this announcement?',
        style: TextStyle(
          fontSize: 15,
          color: AppColor.textSecondary(context),
          height: 1.5,
        ),
      ),
      confirmText: isPinning ? 'Pin' : 'Unpin',
      onConfirm: () async {
        try {
          await ref
              .read(announcementsProvider(widget.classroomId).notifier)
              .togglePin(item.id, isPinning);
        } catch (e) {
          if (context.mounted) {
            AppNotification.show(
              context,
              message: 'Failed to toggle pin: $e',
              type: AppNotificationType.error,
            );
          }
          throw Exception('Failed');
        }
      },
    );
  }

  Future<void> _confirmDeleteSelectedAnnouncements(BuildContext context) async {
    final ids = _selectedAnnouncementIds.toList();
    if (ids.isEmpty) return;
    final shouldDelete = await AppDialog.show<bool>(
      context: context,
      title: 'Delete ${ids.length} announcement${ids.length == 1 ? '' : 's'}?',
      content: const Text(
        'This will permanently delete the selected announcements and their attachments.',
      ),
      confirmText: 'Delete',
      onConfirm: () async => true,
    );
    if (shouldDelete != true || !mounted) return;

    setState(() => _isDeletingAnnouncements = true);
    var deleted = 0;
    try {
      final notifier = ref.read(
        announcementsProvider(widget.classroomId).notifier,
      );
      for (final id in ids) {
        await notifier.delete(id);
        deleted++;
      }
      if (mounted) {
        setState(() {
          _isSelectingAnnouncements = false;
          _selectedAnnouncementIds.clear();
        });
      }
    } catch (error) {
      if (!context.mounted) return;
      if (mounted) {
        AppNotification.show(
          context,
          message: deleted == 0
              ? 'Failed to delete announcements: $error'
              : '$deleted announcement${deleted == 1 ? '' : 's'} deleted; the remaining deletion failed: $error',
          type: AppNotificationType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _isDeletingAnnouncements = false);
    }
  }

  Widget _buildEmptyAnnouncements(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        const SizedBox(height: 40),
        GlassBorder(
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: AppColor.cardBackground(context),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.transparent),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColor.primaryLight(context),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.forum_outlined,
                    size: 40,
                    color: AppColor.primary(context),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'No Announcements Yet',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColor.foreground(context),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Your tutor has not posted any updates yet. Check back soon!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColor.textSecondary(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _showCreateAnnouncementSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) =>
          CreateAnnouncementSheet(classroomId: widget.classroomId),
    );
  }

  // --- TAB 4: MEMBERS & JOIN REQUESTS ---
  Widget _buildMembersTab(
    BuildContext context,
    List<ClassroomMemberModel> members,
    String? currentUserId,
    String myRole,
    bool isGlobalTutor,
    List<JoinRequestModel> pendingRequests,
    bool isLoadingRequests,
  ) {
    final canManageRequests =
        isGlobalTutor ||
        myRole.toLowerCase() == 'assistanttutor' ||
        myRole.toLowerCase() == 'monitor';

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 120),
      children: [
        // Join Requests Section
        if (canManageRequests) ...[
          if (isLoadingRequests)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: CircularProgressIndicator(),
              ),
            )
          else if (pendingRequests.isNotEmpty) ...[
            GlassBorder(
              borderRadius: BorderRadius.circular(16),
              color: AppColor.primaryLight(context),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColor.primaryLight(context),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColor.primary(context).withValues(alpha: 0.2),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.person_add_alt_1,
                          color: AppColor.primary(context),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Pending Join Requests (${pendingRequests.length})',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColor.primary(context),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ...pendingRequests.map((req) {
                      final isMonitorAndTutor =
                          myRole.toLowerCase() == 'monitor' &&
                          req.globalRole?.toLowerCase() == 'tutor';

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: GlassBorder(
                          borderRadius: BorderRadius.circular(12),
                          color: AppColor.glassSurface(context),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColor.background(context),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                QuizzieAvatar(
                                  name: req.userName,
                                  imageUrl: req.pfpUrl,
                                  radius: 16,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        req.userName,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: AppColor.foreground(context),
                                        ),
                                      ),
                                      Text(
                                        _formatRole(
                                          req.globalRole ?? 'Student',
                                        ),
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: AppColor.textSecondary(
                                            context,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (isMonitorAndTutor)
                                  Text(
                                    'Tutor req.',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .error,
                                    ),
                                  )
                                else ...[
                                  AppButton.text(
                                    onPressed: () => ref
                                        .read(
                                          joinRequestsProvider(
                                            widget.classroomId,
                                          ).notifier,
                                        )
                                        .reject(req.id),
                                    child: Text(
                                      'Decline',
                                      style: TextStyle(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .error,
                                      ),
                                    ),
                                  ),
                                  GlassButton(
                                    onPressed: () => ref
                                        .read(
                                          joinRequestsProvider(
                                            widget.classroomId,
                                          ).notifier,
                                        )
                                        .approve(req.id),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    child: const Text('Approve'),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ],

        // Class roster list only (member count already shown in appbar).
        ...members.map((member) {
          final isSelf = member.userId == currentUserId;
          final actions = _getAllowedActions(
            myRole,
            member.role,
            isSelf,
            isGlobalTutor,
          );

          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: GlassBorder(
              borderRadius: BorderRadius.circular(12),
              color: AppColor.glassSurface(context),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColor.background(context),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    QuizzieAvatar(
                      name: member.userName,
                      imageUrl: member.pfpUrl,
                      radius: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                member.userName,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: AppColor.foreground(context),
                                ),
                              ),
                              if (isSelf) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColor.border(context),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    'You',
                                    style: TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                      color: AppColor.textSecondary(context),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _formatRole(member.role),
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColor.textSecondary(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (actions.isNotEmpty)
                      PopupMenuButton<String>(
                        icon: Icon(
                          Icons.more_vert,
                          color: AppColor.textSecondary(context),
                        ),
                        onSelected: (action) =>
                            _confirmAction(context, member, action),
                        itemBuilder: (context) {
                          return actions.map((action) {
                            String title =
                                action[0].toUpperCase() + action.substring(1);
                            IconData icon = Icons.circle;
                            Color color = AppColor.foreground(context);

                            if (action == 'promote') {
                              title = 'Promote to Monitor';
                              icon = Icons.arrow_upward_rounded;
                              color = Colors.green;
                            }
                            if (action == 'demote') {
                              title = 'Demote to Student';
                              icon = Icons.arrow_downward_rounded;
                              color = Colors.orange;
                            }
                            if (action == 'kick') {
                              title = 'Kick from Classroom';
                              icon = Icons.warning_amber_rounded;
                              color = Colors.orange;
                            }
                            if (action == 'ban') {
                              title = 'Ban Member';
                              icon = Icons.block;
                              color = Colors.red;
                            }

                            return PopupMenuItem(
                              value: action,
                              child: Row(
                                children: [
                                  Icon(icon, size: 18, color: color),
                                  const SizedBox(width: 12),
                                  Text(title, style: TextStyle(color: color)),
                                ],
                              ),
                            );
                          }).toList();
                        },
                      ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  List<String> _getAllowedActions(
    String myRole,
    String targetRole,
    bool isSelf,
    bool isGlobalTutor,
  ) {
    if (isSelf) return [];

    final me = myRole.toLowerCase();
    final target = targetRole.toLowerCase();

    if (me == 'tutor' || me == 'owner' || isGlobalTutor) {
      if (target == 'tutor' || target == 'owner') return [];
      final acts = ['kick', 'ban'];
      if (target == 'student') acts.add('promote');
      if (target == 'monitor') acts.add('demote');
      return acts;
    }

    if (me == 'assistanttutor' || me == 'assistant') {
      if (target == 'tutor' ||
          target == 'owner' ||
          target == 'assistanttutor' ||
          target == 'assistant') {
        return [];
      }
      final acts = ['kick', 'ban'];
      if (target == 'student') acts.add('promote');
      if (target == 'monitor') acts.add('demote');
      return acts;
    }

    if (me == 'monitor') {
      if (target == 'student') return ['kick', 'ban'];
      return [];
    }

    return [];
  }

  void _confirmAction(
    BuildContext context,
    ClassroomMemberModel member,
    String action,
  ) {
    final actionText = action[0].toUpperCase() + action.substring(1);
    AppDialog.show<void>(
      context: context,
      title: '$actionText Member',
      content: Text(
        'Are you sure you want to $action ${member.userName}?',
        style: TextStyle(fontSize: 15, color: AppColor.textSecondary(context)),
      ),
      confirmText: actionText,
      onConfirm: () async {
        try {
          await ref
              .read(classroomControllerProvider)
              .memberAction(
                classroomId: widget.classroomId,
                memberId: member.userId,
                action: action,
              );
          await ref
              .read(classroomDetailProvider(widget.classroomId).notifier)
              .refresh();
          if (context.mounted) {
            AppNotification.show(
              context,
              message: 'Member $action successful.',
              type: AppNotificationType.success,
            );
          }
        } catch (e) {
          if (context.mounted) {
            AppNotification.show(
              context,
              message: 'Failed to $action member: $e',
              type: AppNotificationType.error,
            );
          }
          throw Exception('Failed');
        }
      },
    );
  }

  Widget _imageFallback(BuildContext context) => Container(
    color: AppColor.primaryLight(context),
    alignment: Alignment.center,
    child: Icon(
      Icons.school_outlined,
      size: 64,
      color: AppColor.primary(context),
    ),
  );
}

class _AnimatedAnnouncementList extends StatefulWidget {
  const _AnimatedAnnouncementList({
    required this.items,
    required this.padding,
    required this.itemBuilder,
  });

  final List<AnnouncementModel> items;
  final EdgeInsets padding;
  final Widget Function(BuildContext, AnnouncementModel, Animation<double>)
  itemBuilder;

  @override
  State<_AnimatedAnnouncementList> createState() =>
      _AnimatedAnnouncementListState();
}

class _AnimatedAnnouncementListState extends State<_AnimatedAnnouncementList> {
  final GlobalKey<AnimatedListState> _listKey = GlobalKey<AnimatedListState>();
  late List<AnnouncementModel> _items;
  bool _syncScheduled = false;

  @override
  void initState() {
    super.initState();
    _items = List.of(widget.items);
  }

  @override
  void didUpdateWidget(covariant _AnimatedAnnouncementList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_sameIds(oldWidget.items, widget.items)) {
      _items = List.of(widget.items);
      return;
    }
    if (_syncScheduled) return;
    _syncScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncScheduled = false;
      if (mounted) _syncItems();
    });
  }

  bool _sameIds(List<AnnouncementModel> a, List<AnnouncementModel> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].id != b[i].id) return false;
    }
    return true;
  }

  void _syncItems() {
    final target = widget.items;
    final targetIds = target.map((item) => item.id).toSet();
    for (var i = _items.length - 1; i >= 0; i--) {
      if (targetIds.contains(_items[i].id)) continue;
      final removed = _items.removeAt(i);
      _listKey.currentState?.removeItem(
        i,
        (context, animation) => widget.itemBuilder(context, removed, animation),
        duration: const Duration(milliseconds: 280),
      );
    }
    for (var i = 0; i < target.length; i++) {
      if (i < _items.length && _items[i].id == target[i].id) {
        _items[i] = target[i];
        continue;
      }
      final existing = _items.indexWhere((item) => item.id == target[i].id);
      if (existing >= 0) {
        final moved = _items.removeAt(existing);
        _listKey.currentState?.removeItem(
          existing,
          (context, animation) => widget.itemBuilder(context, moved, animation),
          duration: const Duration(milliseconds: 220),
        );
      }
      _items.insert(i, target[i]);
      _listKey.currentState?.insertItem(
        i,
        duration: const Duration(milliseconds: 280),
      );
    }
    if (_items.length > target.length) {
      _items.removeRange(target.length, _items.length);
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) => AnimatedList(
    key: _listKey,
    padding: widget.padding,
    initialItemCount: _items.length,
    itemBuilder: (context, index, animation) =>
        widget.itemBuilder(context, _items[index], animation),
  );
}

class _AnnouncementVisibilityTracker extends StatefulWidget {
  final ValueListenable<int> scrollTick;
  final VoidCallback onVisible;
  final Widget child;

  const _AnnouncementVisibilityTracker({
    super.key,
    required this.scrollTick,
    required this.onVisible,
    required this.child,
  });

  @override
  State<_AnnouncementVisibilityTracker> createState() =>
      _AnnouncementVisibilityTrackerState();
}

class _AnnouncementVisibilityTrackerState
    extends State<_AnnouncementVisibilityTracker> {
  bool _hasTriggered = false;

  @override
  void initState() {
    super.initState();
    widget.scrollTick.addListener(_scheduleVisibilityCheck);
    _scheduleVisibilityCheck();
  }

  @override
  void didUpdateWidget(covariant _AnnouncementVisibilityTracker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scrollTick != widget.scrollTick) {
      oldWidget.scrollTick.removeListener(_scheduleVisibilityCheck);
      widget.scrollTick.addListener(_scheduleVisibilityCheck);
    }
    _scheduleVisibilityCheck();
  }

  @override
  void dispose() {
    widget.scrollTick.removeListener(_scheduleVisibilityCheck);
    super.dispose();
  }

  void _scheduleVisibilityCheck() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _checkVisibility();
    });
  }

  void _checkVisibility() {
    if (_hasTriggered) return;

    final itemObject = context.findRenderObject();
    final viewportObject = Scrollable.maybeOf(context)?.context
        .findRenderObject();
    if (itemObject is! RenderBox || viewportObject is! RenderBox) return;
    if (!itemObject.hasSize || !viewportObject.hasSize) return;

    final itemRect = itemObject.localToGlobal(Offset.zero) & itemObject.size;
    final viewportRect =
        viewportObject.localToGlobal(Offset.zero) & viewportObject.size;
    final visibleRect = itemRect.intersect(viewportRect);
    final requiredVisibleHeight = math.min(120.0, itemRect.height * 0.35);

    if (visibleRect.height >= requiredVisibleHeight && visibleRect.width > 0) {
      _hasTriggered = true;
      widget.onVisible();
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

// --- Custom Bottom Nav Item (Hugs content) ---
class _ClassroomNavItem extends StatelessWidget {
  const _ClassroomNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isActive,
    required this.onTap,
    this.hasBadge = false,
  });

  final IconData icon, activeIcon;
  final String label;
  final bool isActive, hasBadge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final item = AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.symmetric(
        horizontal: isActive ? 16 : 12,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: isActive ? AppColor.primaryLight(context) : Colors.transparent,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(
                isActive ? activeIcon : icon,
                color: isActive
                    ? AppColor.primary(context)
                    : AppColor.textSecondary(context),
                size: 22,
              ),
              if (hasBadge)
                const Positioned(
                  right: -4,
                  top: -4,
                  child: SizedBox.square(
                    dimension: 8,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            child: isActive
                ? Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColor.primary(context),
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
    return Semantics(
      button: true,
      selected: isActive,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Stack(
          children: [
            item,
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedOpacity(
                  opacity: isActive ? 1 : 0,
                  duration: const Duration(milliseconds: 250),
                  child: GlassBorder(
                    borderRadius: BorderRadius.circular(24),
                    color: AppColor.primaryLight(context),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
