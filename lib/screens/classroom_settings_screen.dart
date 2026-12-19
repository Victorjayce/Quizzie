// lib/screens/classroom_settings_screen.dart

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as p;

import '../app/app_colors.dart';
import '../app/app_elevation.dart';
import '../app/providers.dart';
import '../core/widgets/app_dialog.dart';
import '../core/widgets/app_notification.dart';
import '../core/widgets/image_viewer.dart';
import '../features/classrooms/classrooms_notifier.dart';
import '../data/models/classroom.dart';
import '../features/auth/auth_notifier.dart';

class ClassroomSettingsScreen extends ConsumerStatefulWidget {
  final String classroomId;
  const ClassroomSettingsScreen({super.key, required this.classroomId});

  @override
  ConsumerState<ClassroomSettingsScreen> createState() =>
      _ClassroomSettingsScreenState();
}

class _ClassroomSettingsScreenState
    extends ConsumerState<ClassroomSettingsScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _entranceController;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;
  bool _isVisible = false;
  bool _isUploadingImage = false;

  @override
  void initState() {
    super.initState();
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

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  Future<void> _handleImageUpload(ClassroomModel classroom) async {
    PlatformFile? file;
    try {
      file = await FilePicker.pickFile(
        type: FileType.image,
        allowedExtensions: ['png', 'jpg', 'jpeg', 'webp'],
      );
    } on PlatformException {
      if (mounted) {
        AppNotification.show(
          context,
          message: 'Could not open file picker.',
          type: AppNotificationType.error,
        );
      }
      return;
    }
    if (file == null) return;

    const maxImageBytes = 5 * 1024 * 1024;

    setState(() => _isUploadingImage = true);
    try {
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        throw StateError('The selected image is empty.');
      }
      if (bytes.length > maxImageBytes) {
        if (mounted) {
          AppNotification.show(
            context,
            message: 'Image exceeds the 5MB limit.',
            type: AppNotificationType.error,
          );
        }
        setState(() => _isUploadingImage = false);
        return;
      }

      final ext = p.extension(file.name).toLowerCase();
      final contentType = switch (ext) {
        '.png' => 'image/png',
        '.jpg' || '.jpeg' => 'image/jpeg',
        '.webp' => 'image/webp',
        _ => 'image/jpeg',
      };

      final updated = await ref
          .read(classroomControllerProvider)
          .uploadImage(
            classroomId: classroom.id,
            bytes: bytes,
            contentType: contentType,
          );

      final refreshError = await _refreshAfterMutation(updated);

      if (mounted) {
        AppNotification.show(
          context,
          message: refreshError == null
              ? 'Classroom image updated.'
              : 'Image updated, but classroom refresh failed: $refreshError',
          type: refreshError == null
              ? AppNotificationType.success
              : AppNotificationType.info,
        );
      }
    } catch (e) {
      if (mounted) {
        AppNotification.show(
          context,
          message: 'Failed to update image: $e',
          type: AppNotificationType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _isUploadingImage = false);
    }
  }

  void _storeClassroom(ClassroomModel classroom) {
    ref
        .read(classroomDetailProvider(widget.classroomId).notifier)
        .replaceClassroom(classroom);
    ref.read(classroomsProvider.notifier).replaceClassroom(classroom);
  }

  Future<String?> _refreshAfterMutation(ClassroomModel fallback) async {
    _storeClassroom(fallback);
    String? refreshError;

    var refreshed = false;
    for (var attempt = 0; attempt < 2 && !refreshed; attempt++) {
      try {
        final classroom = await ref
            .read(classroomControllerProvider)
            .get(widget.classroomId);
        _storeClassroom(classroom);
        refreshed = true;
        refreshError = null;
      } catch (error) {
        refreshError = error.toString();
      }
    }

    try {
      await ref.read(classroomsProvider.notifier).refresh();
    } catch (_) {
      try {
        final classrooms = await ref
            .read(classroomControllerProvider)
            .listMine();
        ref.read(classroomsProvider.notifier).replaceAll(classrooms);
      } catch (error) {
        refreshError = error.toString();
      }
    }

    return refreshError;
  }

  Future<void> _handleNameChange(ClassroomModel classroom) async {
    var newNameValue = classroom.name;
    final formKey = GlobalKey<FormState>();

    final newName = await AppDialog.show<String>(
      context: context,
      title: 'Change Classroom Name',
      formKey: formKey,
      content: _ClassroomNameField(
        initialName: classroom.name,
        onChanged: (value) => newNameValue = value,
      ),
      confirmText: 'Save',
      onConfirm: () async => newNameValue.trim(),
    );

    if (newName == null || newName == classroom.name || !mounted) return;

    try {
      final updated = await ref
          .read(classroomControllerProvider)
          .updateName(classroomId: classroom.id, name: newName);
      final refreshError = await _refreshAfterMutation(updated);
      if (mounted) {
        AppNotification.show(
          context,
          message: refreshError == null
              ? 'Name updated.'
              : 'Name updated, but classroom refresh failed: $refreshError',
          type: refreshError == null
              ? AppNotificationType.success
              : AppNotificationType.info,
        );
      }
    } catch (e) {
      if (mounted) {
        AppNotification.show(
          context,
          message: 'Failed to update name: $e',
          type: AppNotificationType.error,
        );
      }
    }
  }

  Future<void> _handleDelete(ClassroomModel classroom) async {
    final deleted = await AppDialog.show<bool>(
      context: context,
      title: 'Delete Classroom',
      content: Text(
        'Are you sure you want to permanently delete "${classroom.name}"? All announcements, questions, and quizzes will be lost. This action cannot be undone.',
        style: TextStyle(
          fontSize: 15,
          color: AppColor.textSecondary(context),
          height: 1.5,
        ),
      ),
      confirmText: 'Delete',
      onConfirm: () async {
        try {
          await ref.read(classroomControllerProvider).delete(classroom.id);
          return true;
        } catch (e) {
          if (mounted) {
            AppNotification.show(
              context,
              message: 'Failed to delete classroom: $e',
              type: AppNotificationType.error,
            );
          }
          throw Exception('Failed');
        }
      },
    );

    if (deleted != true || !mounted) return;
    context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final detailState = ref.watch(classroomDetailProvider(widget.classroomId));
    final classroom = detailState.value?.classroom;
    final currentUserId = ref.watch(authProvider).value?.id;
    final isOwner =
        currentUserId != null && currentUserId == classroom?.ownerId;

    if (classroom == null) {
      return Scaffold(
        backgroundColor: AppColor.background(context),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: Text(
            'Settings',
            style: TextStyle(
              color: AppColor.foreground(context),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        body: detailState.hasError && !detailState.isLoading
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.cloud_off_outlined,
                        size: 44,
                        color: AppColor.textSecondary(context),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Could not load classroom settings.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColor.foreground(context)),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () async {
                          try {
                            await ref
                                .read(
                                  classroomDetailProvider(widget.classroomId)
                                      .notifier,
                                )
                                .refresh();
                          } catch (_) {}
                        },
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              )
            : const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: AppColor.background(context),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_rounded,
            color: AppColor.primary(context),
          ),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Settings',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: AppColor.primary(context),
          ),
        ),
      ),
      body: AnimatedOpacity(
        opacity: _isVisible ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 150),
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: SlideTransition(
            position: _slideAnimation,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
              children: [
                // --- Profile Info Box (Transparent) ---
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    children: [
                      Stack(
                        children: [
                          GestureDetector(
                            onTap: () {
                              if (classroom.imageUrl != null) {
                                ImageViewer.show(
                                  context,
                                  classroom.imageUrl!,
                                  'classroom_image_${classroom.id}',
                                );
                              } else {
                                AppNotification.show(
                                  context,
                                  message: 'No image to view. Tap the camera to add one.',
                                  type: AppNotificationType.info,
                                );
                              }
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColor.border(context),
                                  width: 2,
                                ),
                              ),
                              child: Hero(
                                tag: 'classroom_image_${classroom.id}',
                                child: CircleAvatar(
                                  radius: 38,
                                  backgroundColor: AppColor.primaryLight(
                                    context,
                                  ),
                                  backgroundImage: classroom.imageUrl != null
                                      ? NetworkImage(classroom.imageUrl!)
                                      : null,
                                  child: classroom.imageUrl == null
                                      ? Icon(
                                          Icons.school_outlined,
                                          size: 32,
                                          color: AppColor.primary(context),
                                        )
                                      : null,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: AppColor.primary(context),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColor.background(context),
                                  width: 2,
                                ),
                              ),
                              child: _isUploadingImage
                                  ? const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : GestureDetector(
                                      onTap: _isUploadingImage
                                          ? null
                                          : () => _handleImageUpload(classroom),
                                      child: const Icon(
                                        Icons.camera_alt,
                                        size: 14,
                                        color: Colors.white,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Flexible(
                                  child: Text(
                                    classroom.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w700,
                                      color: AppColor.foreground(context),
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Edit classroom name',
                                  visualDensity: VisualDensity.compact,
                                  icon: Icon(
                                    Icons.edit_outlined,
                                    size: 18,
                                    color: AppColor.textSecondary(context),
                                  ),
                                  onPressed: () => _handleNameChange(classroom),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Icon(
                                  Icons.vpn_key_outlined,
                                  size: 14,
                                  color: AppColor.textSecondary(context),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Class Code: ${classroom.joinCode ?? 'N/A'}',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: AppColor.textSecondary(context),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),

                // --- Academics Section (Individual Containers) ---
                Text(
                  'Academics',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColor.foreground(context),
                  ),
                ),
                const SizedBox(height: 12),
                _SettingsRow(
                  icon: Icons.list_alt_outlined,
                  title: 'Question Bank',
                  subtitle: 'Manage your curriculum questions',
                  onTap: () =>
                      context.push('/classrooms/${classroom.id}/questions'),
                ),
                const SizedBox(height: 12),
                _SettingsRow(
                  icon: Icons.analytics_outlined,
                  title: 'Class Analytics',
                  subtitle: 'View student performance data',
                  onTap: () =>
                      context.push('/classrooms/${classroom.id}/analytics'),
                ),

                // --- Delete Button (Only for Owner) ---
                if (isOwner) ...[
                  const SizedBox(height: 48),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColor.background(context),
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: AppElevation.medium(context),
                      ),
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFE53935),
                          side: BorderSide.none,
                          backgroundColor: Colors.transparent,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 14,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                        ),
                        onPressed: () => _handleDelete(classroom),
                        icon: const Icon(
                          Icons.delete_forever_rounded,
                          size: 20,
                        ),
                        label: const Text(
                          'Delete Classroom',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// --- Reusable UI Component: Individual Settings Row ---
class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final String title, subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColor.background(context), // Transparent background
        borderRadius: BorderRadius.circular(24), // Very round edges
        border: Border.all(color: Colors.transparent),
        boxShadow: AppElevation.soft(context),
      ),
      child: ListTile(
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppColor.primaryLight(context),
            shape: BoxShape.circle, // Completely circular
          ),
          child: Icon(icon, size: 20, color: AppColor.primary(context)),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppColor.foreground(context),
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              color: AppColor.textSecondary(context),
            ),
          ),
        ),
        trailing: onTap == null
            ? null
            : Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: AppColor.textSecondary(context),
              ),
      ),
    );
  }
}

class _ClassroomNameField extends StatefulWidget {
  final String initialName;
  final ValueChanged<String> onChanged;

  const _ClassroomNameField({
    required this.initialName,
    required this.onChanged,
  });

  @override
  State<_ClassroomNameField> createState() => _ClassroomNameFieldState();
}

class _ClassroomNameFieldState extends State<_ClassroomNameField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: _controller,
      autofocus: true,
      onChanged: widget.onChanged,
      style: TextStyle(color: AppColor.foreground(context)),
      decoration: InputDecoration(
        labelText: 'Classroom Name',
        filled: true,
        fillColor: AppColor.background(context),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColor.border(context)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColor.primary(context), width: 2),
        ),
      ),
      validator: (value) {
        final name = value?.trim() ?? '';
        if (name.isEmpty) return 'Name cannot be empty';
        if (name.length < 3) return 'Name must be at least 3 characters';
        if (name.length > 120) return 'Name cannot exceed 120 characters';
        return null;
      },
    );
  }
}
