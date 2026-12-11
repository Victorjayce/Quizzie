// lib/features/classrooms/classroom_attachments_notifier.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/models/announcement.dart';

class ClassroomAttachmentsNotifier
    extends AsyncNotifier<List<AttachmentModel>> {
  ClassroomAttachmentsNotifier(this.classroomId);
  final String classroomId;

  @override
  Future<List<AttachmentModel>> build() {
    return ref
        .read(attachmentControllerProvider)
        .listClassroomAttachments(classroomId);
  }
}

final classroomAttachmentsProvider =
    AsyncNotifierProvider.family<
      ClassroomAttachmentsNotifier,
      List<AttachmentModel>,
      String
    >(ClassroomAttachmentsNotifier.new);
