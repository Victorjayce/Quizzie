import '../../app/app_elevation.dart';

import 'package:material_ui/material_ui.dart';

import '../../app/app_colors.dart';
import '../../data/models/announcement.dart';
import 'attachment_row.dart';

class AnnouncementCard extends StatelessWidget {
  final AnnouncementModel announcement;
  final String authorRole;
  final String? authorPfpUrl; // ADDED
  final bool isStaff;
  final String classroomId;
  final VoidCallback onPinToggle;
  final Function(String emoji) onReact;

  const AnnouncementCard({
    super.key,
    required this.announcement,
    required this.authorRole,
    this.authorPfpUrl,
    required this.isStaff,
    required this.classroomId,
    required this.onPinToggle,
    required this.onReact,
  });

  @override
  Widget build(BuildContext context) {
    final isPinned = announcement.isPinned;
    final reactionButtons = <_ReactionButton>[
      _ReactionButton(
        emoji: '👍',
        backendKey: 'ThumbsUp',
        count: announcement.reactions['ThumbsUp'] ?? 0,
        myReaction: announcement.myReaction,
        isStaff: isStaff,
        onTap: () => onReact('ThumbsUp'),
      ),
      _ReactionButton(
        emoji: '❤️',
        backendKey: 'Heart',
        count: announcement.reactions['Heart'] ?? 0,
        myReaction: announcement.myReaction,
        isStaff: isStaff,
        onTap: () => onReact('Heart'),
      ),
      _ReactionButton(
        emoji: '🎉',
        backendKey: 'Party',
        count: announcement.reactions['Party'] ?? 0,
        myReaction: announcement.myReaction,
        isStaff: isStaff,
        onTap: () => onReact('Party'),
      ),
      _ReactionButton(
        emoji: '😂',
        backendKey: 'Laugh',
        count: announcement.reactions['Laugh'] ?? 0,
        myReaction: announcement.myReaction,
        isStaff: isStaff,
        onTap: () => onReact('Laugh'),
      ),
      _ReactionButton(
        emoji: '👀',
        backendKey: 'Eyes',
        count: announcement.reactions['Eyes'] ?? 0,
        myReaction: announcement.myReaction,
        isStaff: isStaff,
        onTap: () => onReact('Eyes'),
      ),
      _ReactionButton(
        emoji: '❓',
        backendKey: 'Question',
        count: announcement.reactions['Question'] ?? 0,
        myReaction: announcement.myReaction,
        isStaff: isStaff,
        onTap: () => onReact('Question'),
      ),
    ].where((button) => !isStaff || button.count > 0).toList();

    return Container(
      decoration: BoxDecoration(
        color: AppColor.cardBackground(context),
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppElevation.soft(context),
        border: isPinned
            ? Border.all(color: AppColor.primary(context), width: 1.5)
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isPinned)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: AppColor.primaryLight(context),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(15),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.push_pin_rounded,
                    size: 14,
                    color: AppColor.primary(context),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'PINNED ANNOUNCEMENT',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: AppColor.primary(context),
                      letterSpacing: 0.5,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    _formatTime(announcement.createdAt),
                    style: TextStyle(
                      fontSize: 10,
                      color: AppColor.textSecondary(context),
                    ),
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: AppColor.primaryLight(context),
                      backgroundImage: authorPfpUrl != null
                          ? NetworkImage(authorPfpUrl!)
                          : null,
                      child: authorPfpUrl == null
                          ? Text(
                              announcement.authorName[0].toUpperCase(),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppColor.primary(context),
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            announcement.authorName,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColor.foreground(context),
                            ),
                          ),
                          Text(
                            authorRole,
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColor.textSecondary(context),
                            ),
                          ),
                          if (!announcement.isRead)
                            Padding(
                              padding: const EdgeInsets.only(top: 3),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColor.primaryLight(context),
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: Text(
                                  'UNREAD',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                    color: AppColor.primary(context),
                                    letterSpacing: 0.4,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (!isPinned)
                      Text(
                        _formatTime(announcement.createdAt),
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColor.textSecondary(context),
                        ),
                      ),
                    if (isStaff)
                      IconButton(
                        icon: Icon(
                          isPinned ? Icons.push_pin : Icons.push_pin_outlined,
                          color: isPinned
                              ? AppColor.primary(context)
                              : AppColor.textSecondary(context),
                          size: 20,
                        ),
                        onPressed: onPinToggle,
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                if (announcement.content.isNotEmpty)
                  Text(
                    announcement.content,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: AppColor.foreground(context),
                    ),
                  ),
                const SizedBox(height: 16),
                if (announcement.attachments.isNotEmpty) ...[
                  Column(
                    children: announcement.attachments
                        .map(
                          (att) => AttachmentRowWidget(
                            attachment: att,
                            classroomId: classroomId,
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 16),
                ],
                // If Staff, only show reactions if they exist. If Student, always show.
                if (!isStaff || reactionButtons.isNotEmpty)
                  Wrap(spacing: 8, runSpacing: 8, children: reactionButtons),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}

class _ReactionButton extends StatelessWidget {
  final String emoji;
  final String backendKey;
  final int count;
  final String? myReaction;
  final bool isStaff;
  final VoidCallback onTap;

  const _ReactionButton({
    required this.emoji,
    required this.backendKey,
    required this.count,
    required this.myReaction,
    required this.isStaff,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = myReaction == backendKey;

    // LOGIC: If staff, don't make it interactive.
    return GestureDetector(
      onTap: isStaff ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColor.primaryLight(context)
              : AppColor.background(context),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? AppColor.primary(context)
                : AppColor.border(context),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 14)),
            if (count > 0) ...[
              const SizedBox(width: 6),
              Text(
                count.toString(),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: isSelected
                      ? AppColor.primary(context)
                      : AppColor.textSecondary(context),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
