import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../app/app_colors.dart';
import '../app/app_elevation.dart';
import '../core/network/api_exception.dart';
import '../core/widgets/app_dialog.dart';
import '../core/widgets/app_notification.dart';
import '../core/widgets/image_viewer.dart';
import '../features/auth/auth_notifier.dart';
import '../features/profile/user_profile_notifier.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.05), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _animationController,
            curve: Curves.easeOutCubic,
          ),
        );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );

    Future.delayed(const Duration(milliseconds: 350), () {
      if (mounted) {
        _animationController.forward();
      }
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).value;
    final operation = ref.watch(userProfileProvider);
    final colors = Theme.of(context).colorScheme;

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
          onPressed: () => context.go('/home'),
        ),
        title: Text(
          'Profile',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: AppColor.primary(context),
          ),
        ),
      ),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: SlideTransition(
          position: _slideAnimation,
          child: user == null
              ? Center(
                  child: Text(
                    'Sign in to view your profile',
                    style: TextStyle(color: AppColor.foreground(context)),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
                  children: [
                    // --- Profile Info Box (Transparent) ---
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: () {
                              if (user.pfpUrl != null) {
                                ImageViewer.show(
                                  context,
                                  user.pfpUrl!,
                                  'profile_avatar_${user.userName}',
                                );
                              } else {
                                AppNotification.show(
                                  context,
                                  message: 'No profile picture to view. Tap the pencil to add one.',
                                  type: AppNotificationType.info,
                                );
                              }
                            },
                            child: Stack(
                              children: [
                                if (operation.isLoading)
                                  Container(
                                    width: 80,
                                    height: 80,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: AppColor.background(context),
                                      border: Border.all(
                                        color: AppColor.foreground(context),
                                        width: 1.5,
                                      ),
                                    ),
                                    child: Center(
                                      child: SizedBox(
                                        width: 24,
                                        height: 24,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          color: AppColor.primary(context),
                                        ),
                                      ),
                                    ),
                                  )
                                else
                                  Container(
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: AppColor.foreground(context),
                                        width: 0.1,
                                      ),
                                    ),
                                    child: Hero(
                                      tag: 'profile_avatar_${user.userName}',
                                      child: CircleAvatar(
                                        radius: 38,
                                        backgroundColor: AppColor.primaryLight(
                                          context,
                                        ),
                                        backgroundImage: user.pfpUrl == null
                                            ? null
                                            : NetworkImage(user.pfpUrl!),
                                        child: user.pfpUrl == null
                                            ? Text(
                                                _initials(user.userName),
                                                style: TextStyle(
                                                  fontSize: 26,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColor.primary(
                                                    context,
                                                  ),
                                                ),
                                              )
                                            : null,
                                      ),
                                    ),
                                  ),
                                if (!operation.isLoading)
                                  Positioned(
                                    bottom: 0,
                                    right: 0,
                                    child: GestureDetector(
                                      onTap: () =>
                                          _selectProfilePicture(context, ref),
                                      child: Container(
                                        padding: const EdgeInsets.all(6),
                                        decoration: BoxDecoration(
                                          color: AppColor.primary(context),
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: AppColor.background(context),
                                            width: 1.5,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.edit,
                                          size: 14,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Name + Superscript Role
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        user.userName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 22,
                                          fontWeight: FontWeight.w700,
                                          color: AppColor.foreground(context),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColor.primaryLight(context),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        (user.globalRole ?? 'STUDENT')
                                            .toUpperCase(),
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                          color: AppColor.primary(context),
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                // Email
                                if (user.email != null)
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.alternate_email,
                                        size: 14,
                                        color: AppColor.textSecondary(context),
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          user.email!,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: AppColor.textSecondary(
                                              context,
                                            ),
                                            fontWeight: FontWeight.w500,
                                          ),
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

                    // --- Account & Security Settings ---
                    Text(
                      'Account & Security',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColor.foreground(context),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _SettingsRow(
                      icon: Icons.person_outline_rounded,
                      title: 'Username',
                      subtitle: user.userName,
                      onTap: () => _editUsername(context, ref, user.userName),
                    ),
                    const SizedBox(height: 12),
                    _SettingsRow(
                      icon: Icons.alternate_email_rounded,
                      title: 'Email address',
                      subtitle: user.email ?? 'Not provided',
                    ),
                    const SizedBox(height: 12),
                    _SettingsRow(
                      icon: Icons.lock_reset_rounded,
                      title: 'Change password',
                      subtitle: 'Update your account password',
                      onTap: () => _changePassword(context, ref),
                    ),

                    if (operation.hasError) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: colors.errorContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${operation.error}',
                          style: TextStyle(color: colors.onErrorContainer),
                        ),
                      ),
                    ],

                    const SizedBox(height: 48),

                    // --- Logout Button (elevated, medium) ---
                    Align(
                      alignment: Alignment.centerRight,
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
                          onPressed: () => _confirmLogout(context, ref),
                          icon: const Icon(Icons.logout_rounded, size: 20),
                          label: const Text(
                            'Logout',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
        ),
      ),
    );
  }

  // --- Logic Helpers ---

  static String _initials(String value) => value
      .trim()
      .split(RegExp(r'\s+'))
      .take(2)
      .map((part) => part.isEmpty ? '' : part[0].toUpperCase())
      .join();

  static Future<void> _confirmLogout(
    BuildContext context,
    WidgetRef ref,
  ) async {
    await AppDialog.show<void>(
      context: context,
      title: 'Log Out',
      content: Text(
        'Are you sure you want to log out of Quizzie?',
        style: TextStyle(
          fontSize: 16,
          color: AppColor.foreground(context),
          height: 1.4,
        ),
      ),
      confirmText: 'Log Out',
      onConfirm: () async {
        await ref.read(authProvider.notifier).logout();
        return;
      },
    );
  }

  static Future<void> _editUsername(
    BuildContext context,
    WidgetRef ref,
    String current,
  ) async {
    final formKey = GlobalKey<FormState>();
    final controller = TextEditingController(text: current);

    await AppDialog.show<String>(
      context: context,
      title: 'Change Username',
      formKey: formKey,
      content: AppDialogField(
        label: 'Username',
        controller: controller,
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return 'Username is required';
          }
          if (value.trim() == current) {
            return 'Must be different from current username';
          }
          return null;
        },
      ),
      confirmText: 'Save',
      onConfirm: () async {
        final next = controller.text.trim();
        if (next == current) return null;

        final ok = await ref
            .read(userProfileProvider.notifier)
            .changeUsername(next);

        if (!context.mounted) return null;
        if (ok) {
          AppNotification.show(
            context,
            message: 'Username updated',
            type: AppNotificationType.success,
          );
          return next;
        } else {
          final error = ref.read(userProfileProvider).error;
          AppNotification.show(
            context,
            message: error is ApiException
                ? error.responseMessage ?? 'Failed to update username'
                : 'Failed to update username',
            type: AppNotificationType.error,
          );
          throw Exception('Failed');
        }
      },
    );

    controller.dispose();
  }

  static Future<void> _selectProfilePicture(
    BuildContext context,
    WidgetRef ref,
  ) async {
    const maxBytes = 5 * 1024 * 1024;

    void notify(String message, AppNotificationType type) {
      if (context.mounted) {
        AppNotification.show(context, message: message, type: type);
      }
    }

    PlatformFile? file;
    try {
      file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['png', 'jpg', 'jpeg', 'webp'],
      );
    } on PlatformException {
      notify(
        'Could not open the image picker. Please try again.',
        AppNotificationType.error,
      );
      return;
    }

    if (file == null || !context.mounted) return;

    final extension = (file.extension ?? file.name.split('.').last)
        .toLowerCase();
    final contentType = switch (extension) {
      'png' => 'image/png',
      'jpg' || 'jpeg' => 'image/jpeg',
      'webp' => 'image/webp',
      _ => null,
    };

    if (contentType == null) {
      notify(
        'Choose a PNG, JPG, JPEG, or WebP image.',
        AppNotificationType.error,
      );
      return;
    }

    final Uint8List bytes;
    try {
      bytes = await file.readAsBytes();
    } on Exception {
      notify(
        'Could not read the selected image. Please try another file.',
        AppNotificationType.error,
      );
      return;
    }

    if (bytes.isEmpty) {
      notify(
        'The selected image is empty. Please try another file.',
        AppNotificationType.error,
      );
      return;
    }
    if (bytes.length > maxBytes) {
      notify(
        'Image is too large. Maximum size is 5 MB.',
        AppNotificationType.error,
      );
      return;
    }

    if (!context.mounted) return;

    final uploaded = await ref
        .read(userProfileProvider.notifier)
        .uploadPfp(bytes: bytes, contentType: contentType);
    if (!context.mounted) return;

    if (uploaded) {
      notify('Profile picture updated.', AppNotificationType.success);
      return;
    }

    final error = ref.read(userProfileProvider).error;
    notify(
      error is ApiException
          ? error.responseMessage ?? 'Could not update your profile picture.'
          : 'Could not update your profile picture. Please try again.',
      AppNotificationType.error,
    );
  }

  static Future<void> _changePassword(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final formKey = GlobalKey<FormState>();
    final currentController = TextEditingController();
    final newController = TextEditingController();

    await AppDialog.show<(String, String)>(
      context: context,
      title: 'Change Password',
      formKey: formKey,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppDialogField(
            label: 'Current Password',
            controller: currentController,
            obscureText: true,
            validator: (value) => (value == null || value.isEmpty)
                ? 'Current password is required'
                : null,
          ),
          const SizedBox(height: 16),
          AppDialogField(
            label: 'New Password',
            controller: newController,
            obscureText: true,
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'New password is required';
              }
              if (value.length < 8) {
                return 'Password must be at least 8 characters';
              }
              if (value == currentController.text) {
                return 'New password must be different';
              }
              return null;
            },
          ),
        ],
      ),
      confirmText: 'Update',
      onConfirm: () async {
        final current = currentController.text;
        final next = newController.text;

        final ok = await ref
            .read(userProfileProvider.notifier)
            .changePassword(currentPassword: current, newPassword: next);

        if (!context.mounted) return null;
        if (ok) {
          AppNotification.show(
            context,
            message: 'Password updated',
            type: AppNotificationType.success,
          );
          return (current, next);
        } else {
          final error = ref.read(userProfileProvider).error;
          AppNotification.show(
            context,
            message: error is ApiException
                ? error.responseMessage ?? 'Failed to update password'
                : 'Failed to update password',
            type: AppNotificationType.error,
          );
          throw Exception('Failed');
        }
      },
    );

    currentController.dispose();
    newController.dispose();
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
        color: AppColor.background(context),
        borderRadius: BorderRadius.circular(24),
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
            shape: BoxShape.circle,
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
                Icons.edit_outlined,
                size: 20,
                color: AppColor.textSecondary(context),
              ),
      ),
    );
  }
}
