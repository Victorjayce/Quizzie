// lib/features/classrooms/announcements_notifier.dart
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../app/providers.dart';
import '../../data/models/announcement.dart';
import '../../data/models/attachment_row.dart';
import '../attachments/attachment_store_notifier.dart';
import 'classrooms_notifier.dart';

class AnnouncementsNotifier extends AsyncNotifier<List<AnnouncementModel>> {
  static const int _pageSize = 50;

  AnnouncementsNotifier(this.classroomId);
  final String classroomId;

  bool _hasMore = true;
  bool _isMarkingAllRead = false;
  Completer<void>? _loadMoreCompleter;
  Timer? _classroomsRefreshTimer;
  final List<void Function(List<AnnouncementModel>)> _pendingHubMutations = [];
  final Set<String> _pendingPostedIds = {};

  @override
  Future<List<AnnouncementModel>> build() async {
    _hasMore = true;
    ref.onDispose(() => _classroomsRefreshTimer?.cancel());
    final announcements = await ref
        .read(announcementControllerProvider)
        .list(classroomId, fetched: 0);
    for (final mutate in _pendingHubMutations) { mutate(announcements); }
    _pendingHubMutations.clear();
    _pendingPostedIds.clear();
    return announcements;
  }

  Future<void> loadMore() async {
    if (!_hasMore || _isMarkingAllRead) return;
    final inFlight = _loadMoreCompleter;
    if (inFlight != null) {
      await inFlight.future;
      return;
    }

    final completer = Completer<void>();
    _loadMoreCompleter = completer;
    final current = state.value ?? [];
    try {
      final nextBatch = await ref
          .read(announcementControllerProvider)
          .list(classroomId, fetched: current.length);
      if (nextBatch.isNotEmpty) {
        state = AsyncData([...current, ...nextBatch]);
      }
      _hasMore = nextBatch.length == _pageSize;
    } catch (_) {
      /* Log or ignore */
    } finally {
      _loadMoreCompleter = null;
      completer.complete();
    }
  }

  /// Orchestrates the entire creation pipeline.
  Future<AnnouncementModel> create(
    String content, {
    List<PlatformFile> files = const [],
  }) async {
    // 1. Create the announcement shell
    final newAnnouncement = await ref
        .read(announcementControllerProvider)
        .create(
          classroomId: classroomId,
          content: content,
          hasAttachments: files.isNotEmpty,
        );
    var completedAnnouncement = newAnnouncement;

    // 2. If there are files, process them
    if (files.isNotEmpty) {
      final fileData =
          <({PlatformFile file, Uint8List bytes, String contentType})>[];
      for (final f in files) {
        final ext = p.extension(f.name).toLowerCase();
        final contentType = switch (ext) {
          '.pdf' => 'application/pdf',
          '.docx' => 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
          '.txt' => 'text/plain',
          '.md' => 'text/markdown',
          '.png' => 'image/png',
          '.jpg' || '.jpeg' => 'image/jpeg',
          '.webp' => 'image/webp',
          _ => 'application/octet-stream',
        };
        final bytes = await f.readAsBytes();
        fileData.add((file: f, bytes: bytes, contentType: contentType));
      }

      // Request URLs
      final fileDeclarations = fileData
          .map((d) => {'fileName': d.file.name, 'sizeBytes': d.bytes.length})
          .toList();

      final uploadUrls = await ref
          .read(attachmentControllerProvider)
          .requestUploadUrls(
            classroomId: classroomId,
            announcementId: newAnnouncement.id,
            files: fileDeclarations,
          );

      // Upload to SAS
      final registeredFiles = <Map<String, dynamic>>[];
      for (int i = 0; i < fileData.length; i++) {
        final d = fileData[i];
        final urlData = uploadUrls[i];
        await ref
            .read(blobClientProvider)
            .uploadToSas(
              uploadUrl: urlData['uploadUrl'],
              bytes: d.bytes,
              contentType: d.contentType,
            );
        registeredFiles.add({
          'fileName': d.file.name,
          'blobPath': urlData['blobPath'],
        });
      }

      // Complete attachment upload
      completedAnnouncement = await ref
          .read(attachmentControllerProvider)
          .completeAttachments(
            classroomId: classroomId,
            announcementId: newAnnouncement.id,
            files: registeredFiles,
          );

      // Save locally
      for (int i = 0; i < completedAnnouncement.attachments.length; i++) {
        final att = completedAnnouncement.attachments[i];
        final d = fileData[i];
        final dir = await getApplicationDocumentsDirectory();
        final path = p.join(
          dir.path,
          'attachments',
          '${att.id}${p.extension(d.file.name)}',
        );
        await File(path).create(recursive: true);
        await File(path).writeAsBytes(d.bytes);

        await ref
            .read(attachmentStoreNotifierProvider.notifier)
            .upsert(
              AttachmentRow(
                attachmentId: att.id,
                relativePath: path,
                downloadState: 'downloaded',
                downloadedAt: DateTime.now(),
                sizeBytes: d.bytes.length,
              ),
            );
      }
    }

    // 3. Update UI State only after everything is successful
    _upsert(completedAnnouncement);
    return completedAnnouncement;
  }

  bool upsertRealtime(AnnouncementModel announcement) {
    final exists = (state.value ?? const <AnnouncementModel>[])
            .any((item) => item.id == announcement.id) ||
        _pendingPostedIds.contains(announcement.id);
    if (state.value == null) {
      _pendingPostedIds.add(announcement.id);
      _pendingHubMutations.add((items) => _upsertIn(items, announcement));
    } else {
      _upsert(announcement);
    }
    if (!announcement.isRead) _scheduleClassroomUnreadRefresh();
    return !exists;
  }

  void applyPinnedRealtime(String id, bool pinned) {
    _mutateRealtime((items) {
      for (var i = 0; i < items.length; i++) {
        final item = items[i];
        if (item.id == id) {
          items[i] = item.copyWith(isPinned: pinned);
        } else if (pinned && item.isPinned) {
          items[i] = item.copyWith(isPinned: false);
        }
      }
    });
  }

  void applyReactionsRealtime(String id, Map<String, int> reactions) {
    _mutateRealtime((items) {
      final index = items.indexWhere((item) => item.id == id);
      if (index >= 0) items[index] = items[index].copyWith(reactions: reactions);
    });
  }

  Future<void> removeRealtime(String id) async {
    final current = state.value;
    if (current == null) {
      _mutateRealtime((items) => items.removeWhere((item) => item.id == id));
      return;
    }
    AnnouncementModel? removed;
    for (final item in current) {
      if (item.id == id) { removed = item; break; }
    }
    _mutateRealtime((items) => items.removeWhere((item) => item.id == id));
    if (removed != null) await _cleanupAttachments(removed);
  }

  Future<void> delete(String id) async {
    await ref.read(announcementControllerProvider).delete(
      classroomId: classroomId,
      announcementId: id,
    );
    await removeRealtime(id);
  }

  Future<void> _cleanupAttachments(AnnouncementModel announcement) async {
    final store = ref.read(attachmentStoreNotifierProvider.notifier);
    for (final attachment in announcement.attachments) {
      try { await store.delete(attachment.id); } catch (_) {}
    }
  }

  void _mutateRealtime(void Function(List<AnnouncementModel>) mutate) {
    final current = state.value;
    if (current == null) {
      _pendingHubMutations.add(mutate);
      return;
    }
    final updated = List<AnnouncementModel>.from(current);
    mutate(updated);
    state = AsyncData(updated);
  }

  void _upsert(AnnouncementModel announcement) {
    _mutateRealtime((items) => _upsertIn(items, announcement));
  }

  void _upsertIn(List<AnnouncementModel> items, AnnouncementModel announcement) {
    final index = items.indexWhere((item) => item.id == announcement.id);
    if (index < 0) {
      items.add(announcement);
    } else {
      items[index] = announcement;
    }
  }

  Future<void> markRead(String id) async {
    if (_isMarkingAllRead) return;

    final current = state.value ?? [];
    final index = current.indexWhere((a) => a.id == id);
    if (index == -1 || current[index].isRead) return;

    try {
      await ref
          .read(announcementControllerProvider)
          .markRead(classroomId: classroomId, announcementId: id);
    } catch (_) {
      // A failed read can be retried on the next list load; keep UI errors silent.
      return;
    }

    _setLocallyRead(id);
    _scheduleClassroomUnreadRefresh();
  }

  Future<void> markAllRead() async {
    if (_isMarkingAllRead) return;
    _isMarkingAllRead = true;

    try {
      await _loadMoreCompleter?.future;

      var batchHasUnread = false;
      do {
        if (!_hasMore) break;

        final current = state.value ?? [];
        List<AnnouncementModel> nextBatch;
        try {
          nextBatch = await ref
              .read(announcementControllerProvider)
              .list(classroomId, fetched: current.length);
        } catch (_) {
          break;
        }

        if (nextBatch.isEmpty) {
          _hasMore = false;
          break;
        }
        state = AsyncData([...current, ...nextBatch]);
        batchHasUnread = nextBatch.any((announcement) => !announcement.isRead);
        _hasMore = nextBatch.length == _pageSize;
      } while (batchHasUnread && _hasMore);

      final current = state.value ?? [];
      final unread = current.where((a) => !a.isRead).toList();
      if (unread.isEmpty) return;

      final controller = ref.read(announcementControllerProvider);
      for (final announcement in unread) {
        try {
          await controller.markRead(
            classroomId: classroomId,
            announcementId: announcement.id,
          );
          _setLocallyRead(announcement.id);
        } catch (_) {
          // Continue so one failed request does not block the other reads.
        }
      }

      _classroomsRefreshTimer?.cancel();
      ref.invalidate(classroomsProvider);
    } finally {
      _isMarkingAllRead = false;
    }
  }

  void _setLocallyRead(String id) {
    final current = state.value ?? [];
    final index = current.indexWhere((a) => a.id == id);
    if (index == -1 || current[index].isRead) return;

    final updated = List<AnnouncementModel>.from(current);
    updated[index] = updated[index].copyWith(isRead: true);
    state = AsyncData(updated);
  }

  void _scheduleClassroomUnreadRefresh() {
    _classroomsRefreshTimer?.cancel();
    _classroomsRefreshTimer = Timer(const Duration(milliseconds: 500), () {
      ref.invalidate(classroomsProvider);
    });
  }

  Future<void> togglePin(String id, bool pinned) async {
    final current = state.value ?? [];
    final index = current.indexWhere((a) => a.id == id);
    if (index == -1) return;
    final original = current[index];
    final updated = original.copyWith(isPinned: pinned);

    var newList = List<AnnouncementModel>.from(current);
    if (pinned) {
      newList = newList
          .map((a) => a.id == id ? updated : a.copyWith(isPinned: false))
          .toList();
    } else {
      newList[index] = updated;
    }
    state = AsyncData(newList);

    try {
      await ref
          .read(announcementControllerProvider)
          .setPinned(classroomId: classroomId, id: id, pinned: pinned);
    } catch (e) {
      state = AsyncData(current); // Revert on failure
      rethrow;
    }
  }

  Future<void> react(String id, String emoji) async {
    final current = state.value ?? [];
    final index = current.indexWhere((a) => a.id == id);
    if (index == -1) return;
    final original = current[index];
    final newReactions = Map<String, int>.from(original.reactions);

    if (original.myReaction != null) {
      newReactions[original.myReaction!] =
          (newReactions[original.myReaction!] ?? 1) - 1;
      if (newReactions[original.myReaction!]! <= 0) {
        newReactions.remove(original.myReaction);
      }
    }

    String? newMyReaction;
    if (original.myReaction != emoji) {
      newMyReaction = emoji;
      newReactions[emoji] = (newReactions[emoji] ?? 0) + 1;
    }

    final updated = original.copyWith(
      reactions: newReactions,
      myReaction: newMyReaction,
      clearMyReaction: newMyReaction == null,
    );
    final newList = List<AnnouncementModel>.from(current);
    newList[index] = updated;
    state = AsyncData(newList);

    try {
      await ref
          .read(announcementControllerProvider)
          .setReaction(classroomId: classroomId, id: id, emoji: emoji);
    } catch (e) {
      state = AsyncData(current); // Revert on failure
    }
  }
}

final announcementsProvider =
    AsyncNotifierProvider.family<
      AnnouncementsNotifier,
      List<AnnouncementModel>,
      String
    >(AnnouncementsNotifier.new);
