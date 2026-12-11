import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/models/attachment_row.dart';

class AttachmentStoreNotifier
    extends AsyncNotifier<Map<String, AttachmentRow>> {
  @override
  Future<Map<String, AttachmentRow>> build() async {
    final store = await ref.read(attachmentStoreProvider.future);
    final rows = await store.getAll();
    return {for (var row in rows) row.attachmentId: row};
  }

  Future<void> upsert(AttachmentRow row) async {
    final store = await ref.read(attachmentStoreProvider.future);
    await store.upsert(row);
    state = AsyncData({...state.value ?? {}, row.attachmentId: row});
  }

  Future<void> delete(String attachmentId) async {
    final store = await ref.read(attachmentStoreProvider.future);
    await store.delete(attachmentId);
    final current = Map<String, AttachmentRow>.from(state.value ?? {});
    current.remove(attachmentId);
    state = AsyncData(current);
  }
}

final attachmentStoreNotifierProvider =
    AsyncNotifierProvider<AttachmentStoreNotifier, Map<String, AttachmentRow>>(
      AttachmentStoreNotifier.new,
    );
