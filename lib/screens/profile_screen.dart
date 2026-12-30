import 'package:quizzie/core/widgets/app_button.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../app/app_colors.dart';
import '../core/network/api_exception.dart';
import '../core/widgets/app_dialog.dart';
import '../core/widgets/quizzie_bg.dart';
import '../core/widgets/floating_icon_button.dart';
import '../core/widgets/app_profile_avatar.dart';
import '../core/widgets/app_reveal.dart';
import '../core/widgets/app_notification.dart';
import '../core/widgets/image_viewer.dart';
import '../features/auth/auth_notifier.dart';
import '../features/profile/user_profile_notifier.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).value;
    final operation = ref.watch(userProfileProvider);
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: AppColor.background(context),
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: user == null
                  ? Center(
                      child: Text(
                        'Sign in to view your profile',
                        style: TextStyle(color: AppColor.foreground(context)),
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(20, 64, 20, 32),
                      children: [
                        QuizzieBg(
                          borderRadius: BorderRadius.circular(24),
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Stack(
                                    clipBehavior: Clip.none,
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
                                        child: AppProfileAvatar(
                                          name: user.userName,
                                          imageUrl: user.pfpUrl,
                                          radius: 38,
                                        ),
                                      ),
                                      if (operation.isLoading)
                                        const Positioned.fill(
                                          child: Center(
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          ),
                                        )
                                      else
                                        Positioned(
                                          right: -3,
                                          bottom: -3,
                                          child: FloatingIconButton(
                                            tooltip: 'Change profile picture',
                                            size: 36,
                                            onPressed: () =>
                                                _selectProfilePicture(
                                                  context,
                                                  ref,
                                                ),
                                            icon: Icons.edit_rounded,
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          user.userName,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 24,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.white.withValues(
                                              alpha: 0.16,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                          ),
                                          child: Text(
                                            user.globalRole ?? 'Student',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              if (user.email != null) ...[
                                const SizedBox(height: 18),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.alternate_email_rounded,
                                      color: Colors.white70,
                                      size: 17,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        user.email!,
                                        style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 28),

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
                        AppReveal(
                          delay: const Duration(milliseconds: 300),
                          start: 0.2,
                          child: _SettingsRow(
                            icon: Icons.person_outline_rounded,
                            title: 'Username',
                            subtitle: user.userName,
                            onTap: () =>
                                _editUsername(context, ref, user.userName),
                          ),
                        ),
                        const SizedBox(height: 12),
                        AppReveal(
                          delay: const Duration(milliseconds: 300),
                          start: 0.35,
                          child: _SettingsRow(
                            icon: Icons.alternate_email_rounded,
                            title: 'Email address',
                            subtitle: user.email ?? 'Not provided',
                          ),
                        ),
                        const SizedBox(height: 12),
                        AppReveal(
                          delay: const Duration(milliseconds: 300),
                          start: 0.5,
                          child: _SettingsRow(
                            icon: Icons.lock_reset_rounded,
                            title: 'Change password',
                            subtitle: 'Update your account password',
                            onTap: () => _changePassword(context, ref),
                          ),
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

                        Align(
                          alignment: Alignment.centerRight,
                          child: AppButton.outlined(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFFE53935),
                              side: BorderSide.none,
                              backgroundColor: AppColor.background(context),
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
                        const SizedBox(height: 24),
                      ],
                    ),
            ),
            Positioned(
              top: 8,
              left: 20,
              child: FloatingIconButton(
                icon: Icons.arrow_back_rounded,
                tooltip: 'Back',
                onPressed: () =>
                    context.canPop() ? context.pop() : context.go('/home'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- Logic Helpers ---

  static Future<void> _confirmLogout(
    BuildContext context,
    WidgetRef ref,
  ) async {
    var logoutRequested = false;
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
        logoutRequested = true;
        try {
          await ref.read(authProvider.notifier).logout();
        } catch (error, stackTrace) {
          FlutterError.reportError(
            FlutterErrorDetails(
              exception: error,
              stack: stackTrace,
              library: 'quizzie',
              context: ErrorDescription('while logging out'),
            ),
          );
        }
      },
    );
    if (logoutRequested && context.mounted) {
      context.go('/auth');
    }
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
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(24)),
      child: QuizzieBg(
        variant: true,
        variation: QuizzieBgVariation.subtle,
        borderRadius: BorderRadius.circular(24),
        child: ListTile(
          onTap: onTap,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 8,
          ),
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
      ),
    );
  }
}
