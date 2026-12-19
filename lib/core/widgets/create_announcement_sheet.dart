// lib/screens/widgets/create_announcement_sheet.dart
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../app/app_colors.dart';
import '../../app/app_elevation.dart';
import '../../core/widgets/app_notification.dart';
import '../../features/classrooms/announcements_notifier.dart';

class CreateAnnouncementSheet extends ConsumerStatefulWidget {
  final String classroomId;
  const CreateAnnouncementSheet({super.key, required this.classroomId});

  @override
  ConsumerState<CreateAnnouncementSheet> createState() =>
      _CreateAnnouncementSheetState();
}

class _CreateAnnouncementSheetState
    extends ConsumerState<CreateAnnouncementSheet> {
  final _controller = TextEditingController();
  final List<PlatformFile> _selectedFiles = [];
  bool _isSubmitting = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool _isImage(String fileName) => [
    '.png',
    '.jpg',
    '.jpeg',
    '.webp',
  ].contains(p.extension(fileName).toLowerCase());
  bool _isDoc(String fileName) => [
    '.pdf',
    '.docx',
    '.txt',
    '.md',
  ].contains(p.extension(fileName).toLowerCase());

  Future<void> _pickFiles() async {
    List<PlatformFile>? files;
    try {
      // FIXED: Using the correct modern API: FilePicker.pickFiles with allowMultiple: true
      files = await FilePicker.pickFiles(type: FileType.any);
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

    if (files.isEmpty) return;

    int currentImages = _selectedFiles.where((f) => _isImage(f.name)).length;
    int currentDocs = _selectedFiles.where((f) => _isDoc(f.name)).length;
    int newImages = 0;
    int newDocs = 0;

    for (final file in files) {
      // Read bytes to get the actual size (no file.size property)
      final bytes = await file.readAsBytes();
      if (bytes.length > 5 * 1024 * 1024) {
        if (mounted) {
          AppNotification.show(
            context,
            message: '${file.name} exceeds the 5MB limit.',
            type: AppNotificationType.error,
          );
        }
        return;
      }
      if (_isImage(file.name)) {
        newImages++;
      } else if (_isDoc(file.name)) {
        newDocs++;
      } else {
        if (mounted) {
          AppNotification.show(
            context,
            message: 'Unsupported file type: ${file.name}',
            type: AppNotificationType.error,
          );
        }
        return;
      }
    }

    if (currentImages + newImages > 5) {
      if (mounted) {
        AppNotification.show(
          context,
          message: 'You can only attach up to 5 images per announcement.',
          type: AppNotificationType.error,
        );
      }
      return;
    }
    if (currentDocs + newDocs > 1) {
      if (mounted) {
        AppNotification.show(
          context,
          message: 'You can only attach 1 document per announcement.',
          type: AppNotificationType.error,
        );
      }
      return;
    }

    setState(() => _selectedFiles.addAll(files!));
  }

  Future<void> _submit() async {
    final text = _controller.text.trim();
    if (text.isEmpty && _selectedFiles.isEmpty) {
      AppNotification.show(
        context,
        message: 'Please enter text or attach a file.',
        type: AppNotificationType.error,
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      await ref
          .read(announcementsProvider(widget.classroomId).notifier)
          .create(text, files: _selectedFiles);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        AppNotification.show(
          context,
          message: 'Failed to post: $e',
          type: AppNotificationType.error,
        );
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedPadding(
      duration: const Duration(milliseconds: 200),
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        decoration: BoxDecoration(
          color: AppColor.cardBackground(context),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(24),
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
              'New Announcement',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColor.foreground(context),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              decoration: BoxDecoration(
                color: AppColor.background(context),
                borderRadius: BorderRadius.circular(12),
                boxShadow: AppElevation.soft(context),
              ),
              child: TextField(
                controller: _controller,
                autofocus: true,
                maxLines: 4,
                minLines: 3,
                style: TextStyle(color: AppColor.foreground(context)),
                decoration: InputDecoration(
                  hintText:
                      'Share updates... (optional if attaching a document)',
                  hintStyle: TextStyle(color: AppColor.textSecondary(context)),
                  filled: false,
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 14,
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
                ),
              ),
            ),
            if (_selectedFiles.isNotEmpty) ...[
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _selectedFiles
                    .map(
                      (f) => Chip(
                        label: Text(
                          f.name,
                          style: const TextStyle(fontSize: 12),
                        ),
                        onDeleted: () =>
                            setState(() => _selectedFiles.remove(f)),
                        deleteIcon: const Icon(Icons.close, size: 16),
                      ),
                    )
                    .toList(),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: AppColor.background(context),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: AppElevation.soft(context),
                  ),
                  child: OutlinedButton.icon(
                    onPressed: _isSubmitting ? null : _pickFiles,
                    icon: const Icon(Icons.attach_file),
                    label: const Text('Attach'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColor.primary(context),
                      side: BorderSide.none,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const Spacer(),
                ElevatedButton(
                  onPressed: _isSubmitting ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColor.primary(context),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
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
                      : const Text(
                          'Post',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
