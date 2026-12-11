import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class AttachmentRow {
  final String attachmentId;
  final String relativePath;
  final String downloadState; // downloaded | downloading | notDownloaded
  final DateTime? downloadedAt;
  final int? sizeBytes;

  AttachmentRow({
    required this.attachmentId,
    required this.relativePath,
    required this.downloadState,
    this.downloadedAt,
    this.sizeBytes,
  });

  Map<String, dynamic> toJson() => {
        'attachmentId': attachmentId,
        'relativePath': relativePath,
        'downloadState': downloadState,
        'downloadedAt': downloadedAt?.toIso8601String(),
        'sizeBytes': sizeBytes,
      };

  factory AttachmentRow.fromJson(Map<String, dynamic> j) => AttachmentRow(
        attachmentId: j['attachmentId'] as String,
        relativePath: j['relativePath'] as String,
        downloadState: j['downloadState'] as String,
        downloadedAt: j['downloadedAt'] == null
            ? null
            : DateTime.tryParse(j['downloadedAt'] as String),
        sizeBytes: j['sizeBytes'] as int?,
      );
}

class AttachmentStore {
  final File _file;
  final Map<String, AttachmentRow> _rows;

  AttachmentStore._(this._file, this._rows);

  static Future<AttachmentStore> open() async {
    final dir = await getApplicationSupportDirectory();
    final file = File(p.join(dir.path, 'attachments.json'));
    Map<String, AttachmentRow> rows = {};

    if (await file.exists()) {
      try {
        final raw = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
        rows = raw.map((k, v) =>
            MapEntry(k, AttachmentRow.fromJson(v as Map<String, dynamic>)));
      } catch (_) {
        // corrupt file → start fresh
        rows = {};
      }
    }

    return AttachmentStore._(file, rows);
  }

  Future<void> _flush() async {
    final map = _rows.map((k, v) => MapEntry(k, v.toJson()));
    // write to temp then rename → atomic, so a crash mid-write can't corrupt the file
    final tmp = File('${_file.path}.tmp');
    await tmp.writeAsString(jsonEncode(map));
    await tmp.rename(_file.path);
  }

  Future<void> upsert(AttachmentRow row) async {
    _rows[row.attachmentId] = row;
    await _flush();
  }

  Future<AttachmentRow?> getById(String attachmentId) async => _rows[attachmentId];

  Future<void> delete(String attachmentId) async {
    final row = _rows[attachmentId];
    if (row != null) {
      final file = File(row.relativePath);
      if (await file.exists()) await file.delete();
      _rows.remove(attachmentId);
    }
    await _flush();
  }

  Future<List<AttachmentRow>> getAll() async => _rows.values.toList();

  Future<void> clear() async {
    _rows.clear();
    await _flush();
  }
}
