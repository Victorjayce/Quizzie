import '../../app/app_elevation.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_colors.dart';
import '../../core/network/api_exception.dart';
import '../../data/models/classroom.dart';
import '../auth/auth_notifier.dart';
import 'join_code_notifier.dart';

class JoinClassroomSheet extends ConsumerStatefulWidget {
  const JoinClassroomSheet({super.key});

  static Future<bool> show(BuildContext context, WidgetRef ref) async {
    ref.read(joinByCodeProvider.notifier).reset();
    return await showModalBottomSheet<bool>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          backgroundColor: Colors.transparent,
          builder: (_) => const JoinClassroomSheet(),
        ) ??
        false;
  }

  @override
  ConsumerState<JoinClassroomSheet> createState() => _JoinClassroomSheetState();
}

class _JoinClassroomSheetState extends ConsumerState<JoinClassroomSheet> {
  static const _joinCodeLength = 6;

  final _codeController = TextEditingController();
  final _focusNode = FocusNode();
  bool _lookupStarted = false;
  bool _isSubmitting = false;
  String? _requestError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _focusNode.requestFocus(),
    );
  }

  @override
  void dispose() {
    _codeController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onCodeChanged(String code) {
    setState(() {});
    if (code.length < _joinCodeLength) {
      _lookupStarted = false;
      _requestError = null;
      ref.read(joinByCodeProvider.notifier).reset();
      return;
    }

    if (code.length == _joinCodeLength && !_lookupStarted) {
      _lookupStarted = true;
      FocusScope.of(context).unfocus();
      ref.read(joinByCodeProvider.notifier).findClassroom(code);
    }
  }

  Future<void> _sendRequest(ClassroomModel classroom) async {
    setState(() {
      _isSubmitting = true;
      _requestError = null;
    });

    try {
      await ref.read(joinByCodeProvider.notifier).sendRequest(classroom.id);
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _requestError = _friendlyError(error, forLookup: false);
        });
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _useAnotherCode() {
    setState(() {
      _lookupStarted = false;
      _requestError = null;
    });
    _codeController.clear();
    ref.read(joinByCodeProvider.notifier).reset();
    _focusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final classroomState = ref.watch(joinByCodeProvider);
    final isTutor = ref
        .watch(authProvider)
        .when(
          data: (user) => user?.globalRole?.trim().toLowerCase() == 'tutor',
          loading: () => false,
          error: (_, _) => false,
        );

    return AnimatedPadding(
      duration: const Duration(milliseconds: 180),
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppColor.cardBackground(context),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColor.border(context),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                classroomState.when(
                  loading: _buildLoading,
                  error: (error, _) => _buildLookupError(error),
                  data: (classroom) => classroom == null
                      ? _buildCodeEntry()
                      : _buildPreview(classroom, isTutor),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCodeEntry() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColor.primaryLight(context),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.pin_outlined, color: AppColor.primary(context)),
            ),
            const SizedBox(width: 12),
            Text(
              'Join a Classroom',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppColor.foreground(context),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Enter the 6-character invite code provided by your instructor or department head.',
          style: TextStyle(color: AppColor.textSecondary(context)),
        ),
        const SizedBox(height: 24),

        // Segmented Code Input
        Stack(
          children: [
            Opacity(
              opacity: 0,
              child: TextField(
                controller: _codeController,
                focusNode: _focusNode,
                keyboardType: TextInputType.text,
                textCapitalization: TextCapitalization.characters,
                maxLength: _joinCodeLength,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp('[a-zA-Z0-9]')),
                ],
                onChanged: _onCodeChanged,
              ),
            ),
            GestureDetector(
              onTap: () => _focusNode.requestFocus(),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: List.generate(_joinCodeLength, (index) {
                  final text = _codeController.text;
                  final hasChar = index < text.length;
                  return Container(
                    width: 45,
                    height: 55,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColor.background(context),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: hasChar
                            ? AppColor.primary(context)
                            : AppColor.border(context),
                        width: hasChar ? 2 : 1,
                      ),
                    ),
                    child: Text(
                      hasChar ? text[index].toUpperCase() : '',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: AppColor.foreground(context),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            if (_codeController.text.length == _joinCodeLength)
              const Row(
                children: [
                  Icon(Icons.check_circle, size: 16, color: Color(0xFF10B981)),
                  SizedBox(width: 4),
                  Text(
                    'Code verified',
                    style: TextStyle(color: Color(0xFF10B981), fontSize: 12),
                  ),
                ],
              )
            else
              const SizedBox(),
            TextButton.icon(
              onPressed: () async {
                final data = await Clipboard.getData('text/plain');
                if (data?.text != null) {
                  _codeController.text = data!.text!.trim().toUpperCase();
                  _onCodeChanged(_codeController.text);
                }
              },
              icon: const Icon(Icons.content_paste, size: 16),
              label: const Text('Paste from clipboard'),
              style: TextButton.styleFrom(
                foregroundColor: AppColor.primary(context),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            'Cancel',
            style: TextStyle(color: AppColor.textSecondary(context)),
          ),
        ),
      ],
    );
  }

  Widget _buildLoading() => Padding(
    padding: const EdgeInsets.symmetric(vertical: 40),
    child: Column(
      children: [
        CircularProgressIndicator(color: AppColor.primary(context)),
        const SizedBox(height: 16),
        Text(
          'Looking up classroom…',
          style: TextStyle(color: AppColor.foreground(context)),
        ),
      ],
    ),
  );

  Widget _buildLookupError(Object error) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Icon(
        Icons.error_outline,
        size: 48,
        color: Theme.of(context).colorScheme.error,
      ),
      const SizedBox(height: 16),
      Text(
        'Classroom not found',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: AppColor.foreground(context),
        ),
      ),
      const SizedBox(height: 8),
      Text(
        _friendlyError(error, forLookup: true),
        textAlign: TextAlign.center,
        style: TextStyle(color: AppColor.textSecondary(context)),
      ),
      const SizedBox(height: 24),
      ElevatedButton(
        onPressed: _useAnotherCode,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColor.primary(context),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: const Text('Try another code'),
      ),
    ],
  );

  Widget _buildPreview(ClassroomModel classroom, bool isTutor) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'Classroom found',
        style: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: AppColor.foreground(context),
        ),
      ),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColor.background(context),
          borderRadius: BorderRadius.circular(16),
          boxShadow: AppElevation.soft(context),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColor.primary(context),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.school, color: Colors.white),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          classroom.name,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColor.foreground(context),
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColor.border(context),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          'Room 204', // Mocked, assume backend has room info later
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: AppColor.textSecondary(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tutor: ${classroom.ownerName}', // CHANGED from Instructor
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColor.textSecondary(context),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF59E0B).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.3),
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          size: 14,
                          color: Color(0xFFF59E0B),
                        ),
                        SizedBox(width: 4),
                        Text(
                          "Requires approval before you're let in", // CHANGED from Requires Tutor Approval...
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFF59E0B),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      if (_requestError != null) ...[
        const SizedBox(height: 12),
        Text(
          _requestError!,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
      ],
      const SizedBox(height: 24),
      SizedBox(
        height: 52,
        child: ElevatedButton(
          onPressed: _isSubmitting ? null : () => _sendRequest(classroom),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColor.primary(context),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: _isSubmitting
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Send Join Request',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    SizedBox(width: 8),
                    Icon(Icons.send_rounded, size: 18),
                  ],
                ),
        ),
      ),
      const SizedBox(height: 8),
      TextButton(
        onPressed: _isSubmitting ? null : _useAnotherCode,
        child: Text(
          'Cancel',
          style: TextStyle(color: AppColor.textSecondary(context)),
        ),
      ),
    ],
  );

  String _friendlyError(Object error, {required bool forLookup}) {
    if (error is ApiException) {
      if (forLookup && error.kind == ApiErrorKind.notFound) {
        return 'Check the code and try again.';
      }
      if (error.kind == ApiErrorKind.network) {
        return 'Check your internet connection and try again.';
      }
      return error.responseMessage ?? error.message;
    }
    return forLookup
        ? 'Check the code and try again.'
        : 'Your request could not be sent. Please try again.';
  }
}
