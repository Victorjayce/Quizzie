import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_colors.dart';
import '../../core/network/api_exception.dart';
import '../../data/models/classroom.dart';
import 'classrooms_notifier.dart';

class CreateClassroomSheet extends ConsumerStatefulWidget {
  const CreateClassroomSheet({super.key});

  static Future<ClassroomModel?> show(BuildContext context) {
    return showModalBottomSheet<ClassroomModel>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const CreateClassroomSheet(),
    );
  }

  @override
  ConsumerState<CreateClassroomSheet> createState() =>
      _CreateClassroomSheetState();
}

class _CreateClassroomSheetState extends ConsumerState<CreateClassroomSheet> {
  final _nameController = TextEditingController();
  bool _isCreating = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _createClassroom() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Enter a classroom name.');
      return;
    }

    setState(() {
      _isCreating = true;
      _error = null;
    });

    try {
      final classroom = await ref
          .read(classroomsProvider.notifier)
          .create(name);
      if (mounted) Navigator.of(context).pop(classroom);
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error is ApiException
              ? error.responseMessage ?? error.message
              : 'Could not create the classroom. Please try again.';
        });
      }
    } finally {
      if (mounted) setState(() => _isCreating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isCreating,
      child: AnimatedPadding(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppColor.cardBackground(context),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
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
                  Text(
                    'Create Classroom',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColor.foreground(context),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Choose a name for your classroom. You can invite students with a code once it is created.',
                    style: TextStyle(color: AppColor.textSecondary(context)),
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: _nameController,
                    autofocus: true,
                    enabled: !_isCreating,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.done,
                    style: TextStyle(color: AppColor.foreground(context)),
                    decoration: InputDecoration(
                      labelText: 'Classroom Name',
                      hintText: 'e.g. AP Physics C - Period 4',
                      filled: true,
                      fillColor: AppColor.background(context),
                      labelStyle: TextStyle(
                        color: AppColor.textSecondary(context),
                      ),
                      hintStyle: TextStyle(
                        color: AppColor.textSecondary(context),
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: AppColor.border(context)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: AppColor.border(context)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: AppColor.primary(context),
                          width: 2,
                        ),
                      ),
                    ),
                    onSubmitted: (_) => _createClassroom(),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _isCreating ? null : _createClassroom,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColor.primary(context),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: _isCreating
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Create Classroom',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
