import 'package:quizzie/core/widgets/app_button.dart';

import 'glass_border.dart';

import 'package:material_ui/material_ui.dart';

import '../../app/app_colors.dart';
import '../../app/app_elevation.dart';

class AppDialog {
  static Future<T?> show<T>({
    required BuildContext context,
    required String title,
    required Widget content,
    required String confirmText,
    required Future<T?> Function() onConfirm,
    String cancelText = 'Cancel',
    GlobalKey<FormState>? formKey,
  }) {
    return showGeneralDialog<T>(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      transitionDuration: const Duration(milliseconds: 350),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return _AppDialogWrapper<T>(
          title: title,
          content: content,
          confirmText: confirmText,
          cancelText: cancelText,
          onConfirm: onConfirm,
          formKey: formKey,
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final curvedAnimation = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutQuart,
          reverseCurve: Curves.easeInQuart,
        );

        return FadeTransition(
          opacity: curvedAnimation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.08),
              end: Offset.zero,
            ).animate(curvedAnimation),
            child: ScaleTransition(
              scale: Tween<double>(
                begin: 0.9,
                end: 1.0,
              ).animate(curvedAnimation),
              child: child,
            ),
          ),
        );
      },
    );
  }
}

class _AppDialogWrapper<T> extends StatefulWidget {
  final String title;
  final Widget content;
  final String confirmText;
  final String cancelText;
  final Future<T?> Function() onConfirm;
  final GlobalKey<FormState>? formKey;

  const _AppDialogWrapper({
    required this.title,
    required this.content,
    required this.confirmText,
    required this.cancelText,
    required this.onConfirm,
    this.formKey,
  });

  @override
  State<_AppDialogWrapper<T>> createState() => _AppDialogWrapperState<T>();
}

class _AppDialogWrapperState<T> extends State<_AppDialogWrapper<T>> {
  bool _isLoading = false;
  bool _showValidationMessage = false;

  Future<void> _handleConfirm() async {
    if (widget.formKey != null && !widget.formKey!.currentState!.validate()) {
      setState(() => _showValidationMessage = true);
      return;
    }

    // Clear focus to prevent _dependents.isEmpty assertion
    FocusManager.instance.primaryFocus?.unfocus();

    setState(() => _isLoading = true);

    try {
      final result = await widget.onConfirm();
      if (mounted) {
        Navigator.pop(context, result);
      }
    } catch (e) {
      // If error, stop loading and let user try again
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Material(
            color: Colors.transparent,
            child: GlassBorder(
              borderRadius: BorderRadius.circular(24),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 400),
                decoration: BoxDecoration(
                  color: AppColor.cardBackground(context),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF3B36D9).withValues(alpha: 0.1),
                      blurRadius: 40,
                      offset: const Offset(0, 16),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        widget.title,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppColor.foreground(context),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Disable interaction with content while loading
                      AbsorbPointer(
                        absorbing: _isLoading,
                        child: Opacity(
                          opacity: _isLoading ? 0.5 : 1.0,
                          child: widget.formKey != null
                              ? Form(
                                  key: widget.formKey,
                                  onChanged: () {
                                    if (_showValidationMessage) {
                                      setState(
                                        () => _showValidationMessage = false,
                                      );
                                    }
                                  },
                                  child: widget.content,
                                )
                              : widget.content,
                        ),
                      ),

                      if (_showValidationMessage) ...[
                        const SizedBox(height: 8),
                        const Row(
                          children: [
                            Icon(
                              Icons.error_outline_rounded,
                              color: Color(0xFFE53935),
                              size: 18,
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Please complete the required fields and fix the highlighted errors.',
                                style: TextStyle(
                                  color: Color(0xFFE53935),
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],

                      const SizedBox(height: 28),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          AppButton.text(
                            onPressed: _isLoading
                                ? null
                                : () {
                                    FocusManager.instance.primaryFocus
                                        ?.unfocus();
                                    Navigator.pop(context);
                                  },
                            style: TextButton.styleFrom(
                              foregroundColor: AppColor.textSecondary(context),
                            ),
                            child: Text(
                              widget.cancelText,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          AppButton.filled(
                            onPressed: _isLoading ? null : _handleConfirm,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColor.primary(context),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 12,
                              ),
                              elevation: 2,
                              disabledBackgroundColor: AppColor.primary(context)
                                  .withValues(alpha: 0.6),
                            ),
                            child: _isLoading
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    widget.confirmText,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Reusable Text Field for Dialogs
class AppDialogField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String? Function(String?)? validator;
  final bool obscureText;

  const AppDialogField({
    super.key,
    required this.label,
    required this.controller,
    this.validator,
    this.obscureText = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColor.foreground(context),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: AppColor.background(context),
            borderRadius: BorderRadius.circular(12),
            boxShadow: AppElevation.soft(context),
          ),
          child: TextFormField(
            controller: controller,
            obscureText: obscureText,
            validator: validator,
            style: TextStyle(color: AppColor.foreground(context)),
            decoration: InputDecoration(
              filled: false,
              contentPadding: const EdgeInsets.symmetric(
                vertical: 18,
                horizontal: 16,
              ),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: AppColor.primary(context),
                  width: 2,
                ),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Color(0xFFE53935),
                  width: 1,
                ),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Color(0xFFE53935),
                  width: 2,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
