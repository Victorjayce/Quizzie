import 'glass_border.dart';

import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../app/app_colors.dart';
import '../../app/providers.dart';
import '../../core/widgets/app_notification.dart';
import '../../core/widgets/image_viewer.dart';
import '../../features/attachments/attachment_store_notifier.dart';
import '../../data/models/announcement.dart';
import '../../data/models/attachment_row.dart';

enum _AttachmentMenuAction { delete, save }

class AttachmentRowWidget extends ConsumerStatefulWidget {
  final AttachmentModel attachment;
  final String classroomId;
  final bool showActions;

  const AttachmentRowWidget({
    super.key,
    required this.attachment,
    required this.classroomId,
    this.showActions = false,
  });

  @override
  ConsumerState<AttachmentRowWidget> createState() => _AttachmentRowState();
}

class _AttachmentRowState extends ConsumerState<AttachmentRowWidget> {
  static const _openWithChannel = MethodChannel('quizzie/open_with');
  bool _isDownloading = false;
  double _progress = 0.0;
  late Future<String?> _imageUrlFuture;

  // NEW: Cache the local path so we don't rely on async provider states
  String? _localPath;

  @override
  void initState() {
    super.initState();
    _imageUrlFuture = _resolveImageUrl(widget.attachment);
    _syncLocalPath();
    // Auto-download image attachments in the background
    if (widget.attachment.kind.toLowerCase() == 'image' && _localPath == null) {
      _ensureDownloaded(widget.attachment).catchError((_) => '');
    }
  }

  void _syncLocalPath() {
    final localState = ref.read(attachmentStoreNotifierProvider).value;
    if (localState != null) {
      final localRow = localState[widget.attachment.id];
      if (localRow != null && localRow.downloadState == 'downloaded') {
        if (File(localRow.relativePath).existsSync()) {
          _localPath = localRow.relativePath;
        }
      }
    }
  }

  @override
  void didUpdateWidget(covariant AttachmentRowWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.classroomId != widget.classroomId ||
        oldWidget.attachment.id != widget.attachment.id ||
        oldWidget.attachment.imageUrl != widget.attachment.imageUrl ||
        oldWidget.attachment.kind != widget.attachment.kind) {
      _imageUrlFuture = _resolveImageUrl(widget.attachment);
      _localPath = null;
      _syncLocalPath();
    }
  }

  Future<String?> _resolveImageUrl(AttachmentModel attachment) async {
    if (attachment.kind.toLowerCase() != 'image') return null;
    final existingUrl = attachment.imageUrl;
    if (existingUrl != null && existingUrl.isNotEmpty) return existingUrl;

    try {
      return await ref
          .read(attachmentControllerProvider)
          .getDownloadUrl(
            classroomId: widget.classroomId,
            attachmentId: attachment.id,
          );
    } catch (_) {
      return null;
    }
  }

  Future<String> _ensureDownloaded(
    AttachmentModel attachment, {
    void Function(int, int)? onProgress,
  }) async {
    final store = await ref.read(attachmentStoreProvider.future);
    final existing = await store.getById(attachment.id);
    if (existing != null &&
        existing.downloadState == 'downloaded' &&
        await File(existing.relativePath).exists()) {
      if (mounted) setState(() => _localPath = existing.relativePath);
      return existing.relativePath;
    }

    final controller = ref.read(attachmentControllerProvider);
    final url = await controller.getDownloadUrl(
      classroomId: widget.classroomId,
      attachmentId: attachment.id,
    );
    final path = await controller.downloadFileToLocal(
      url: url,
      attachmentId: attachment.id,
      fileName: attachment.fileName,
      onProgress: onProgress,
    );
    await ref
        .read(attachmentStoreNotifierProvider.notifier)
        .upsert(
          AttachmentRow(
            attachmentId: attachment.id,
            relativePath: path,
            downloadState: 'downloaded',
            downloadedAt: DateTime.now(),
            sizeBytes: attachment.sizeBytes,
          ),
        );

    // Set local path immediately upon successful download
    if (mounted) setState(() => _localPath = path);
    return path;
  }

  Future<bool> _openFile(String path) async {
    if (Platform.isWindows) {
      return await _openWithChannel.invokeMethod<bool>('openWith', path) ??
          false;
    }
    final result = await OpenFilex.open(path);
    return result.type == ResultType.done;
  }

  Future<void> _handleTap() async {
    if (widget.attachment.kind.toLowerCase() == 'image') {
      await _openImage();
      return;
    }

    if (_isDownloading) return;
    setState(() => _isDownloading = true);
    try {
      final path = await _ensureDownloaded(
        widget.attachment,
        onProgress: (received, total) {
          if (total > 0 && mounted) {
            setState(() => _progress = received / total);
          }
        },
      );

      if (mounted) {
        setState(() => _isDownloading = false);
        final opened = await _openFile(path);
        if (!mounted) return;
        if (!opened) {
          AppNotification.show(
            context,
            message: 'File downloaded but could not be opened.',
            type: AppNotificationType.info,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isDownloading = false);
        AppNotification.show(
          context,
          message: e.toString(),
          type: AppNotificationType.error,
        );
      }
    }
  }

  Future<void> _handleMenuAction(_AttachmentMenuAction action) async {
    try {
      if (action == _AttachmentMenuAction.delete) {
        await ref
            .read(attachmentStoreNotifierProvider.notifier)
            .delete(widget.attachment.id);
        if (mounted) {
          setState(() => _localPath = null); // Clear cache
          AppNotification.show(
            context,
            message: '${widget.attachment.fileName} removed from app storage.',
            type: AppNotificationType.success,
          );
        }
        return;
      }

      if (_isDownloading) return;
      setState(() => _isDownloading = true);
      final localPath = await _ensureDownloaded(widget.attachment);
      final savedPath = await _saveToDownloads(localPath);
      if (mounted) {
        setState(() => _isDownloading = false);
        AppNotification.show(
          context,
          message: '${widget.attachment.fileName} saved to $savedPath',
          type: AppNotificationType.success,
        );
      }
    } catch (error) {
      if (mounted) {
        setState(() => _isDownloading = false);
        AppNotification.show(
          context,
          message:
              'Could not ${action == _AttachmentMenuAction.delete ? 'delete' : 'save'} attachment: $error',
          type: AppNotificationType.error,
        );
      }
    }
  }

  Future<String> _saveToDownloads(String sourcePath) async {
    final fileName = p.basename(widget.attachment.fileName);
    if (Platform.isAndroid) {
      final path = await const MethodChannel('quizzie/attachment_storage')
          .invokeMethod<String>('saveToDownloads', {
            'sourcePath': sourcePath,
            'fileName': fileName,
            'contentType': widget.attachment.contentType,
          });
      if (path == null || path.isEmpty) {
        throw StateError('Android did not return the Downloads location.');
      }
      return path;
    }

    final directory = await getDownloadsDirectory();
    if (directory == null) {
      throw StateError('The Downloads folder is unavailable on this device.');
    }
    await directory.create(recursive: true);
    final destination = await _availableDownloadPath(directory.path, fileName);
    await File(sourcePath).copy(destination);
    return destination;
  }

  Future<String> _availableDownloadPath(
    String directory,
    String fileName,
  ) async {
    var destination = p.join(directory, fileName);
    if (!await File(destination).exists()) return destination;

    final extension = p.extension(fileName);
    final baseName = p.basenameWithoutExtension(fileName);
    var suffix = 1;
    do {
      destination = p.join(directory, '$baseName ($suffix)$extension');
      suffix++;
    } while (await File(destination).exists());
    return destination;
  }

  String get _imageHeroTag =>
      'attachment_image_${widget.classroomId}_${widget.attachment.id}';

  Future<void> _openImage() async {
    try {
      final imagePath = await _ensureDownloaded(widget.attachment);
      if (mounted) {
        setState(() => _localPath = imagePath);
        ImageViewer.showFile(context, imagePath, _imageHeroTag);
      }
    } catch (error) {
      if (mounted) {
        AppNotification.show(
          context,
          message: 'Could not load this image: $error',
          type: AppNotificationType.error,
        );
      }
    }
  }

  Widget _buildImageCard(
    BuildContext context,
    Map<String, AttachmentRow> localRows,
  ) {
    final localRow = localRows[widget.attachment.id];
    // Prioritize the cached path, fallback to provider
    final pathToUse =
        _localPath ??
        (localRow != null && localRow.downloadState == 'downloaded'
            ? localRow.relativePath
            : null);

    final localImage = pathToUse != null && File(pathToUse).existsSync();

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GlassBorder(
      borderRadius: BorderRadius.circular(12),
      color: AppColor.glassSurface(context),
      child: Container(
        decoration: BoxDecoration(
          color: AppColor.background(context),
          borderRadius: BorderRadius.circular(12),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: double.infinity,
              height: 190,
              child: GestureDetector(
                onTap: _openImage,
                child: localImage
                    ? Hero(
                        tag: _imageHeroTag,
                        // FIXED: Always uses Image.file if downloaded
                        child: Image.file(
                          File(pathToUse),
                          fit: BoxFit.cover,
                          width: double.infinity,
                          errorBuilder: (_, _, _) => _imagePlaceholder(context),
                        ),
                      )
                    : FutureBuilder<String?>(
                        future: _imageUrlFuture,
                        builder: (context, snapshot) {
                          final imageUrl = snapshot.data;
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return Center(
                              child: CircularProgressIndicator(
                                color: AppColor.primary(context),
                              ),
                            );
                          }
                          if (imageUrl == null || imageUrl.isEmpty) {
                            return _imagePlaceholder(context);
                          }
                          return Hero(
                            tag: _imageHeroTag,
                            child: Image.network(
                              imageUrl,
                              fit: BoxFit.cover,
                              width: double.infinity,
                              errorBuilder: (_, _, _) =>
                                  _imagePlaceholder(context),
                            ),
                          );
                        },
                      ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Icon(
                    Icons.image_outlined,
                    size: 18,
                    color: AppColor.primary(context),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.attachment.fileName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColor.foreground(context),
                      ),
                    ),
                  ),
                  if (widget.showActions)
                    _buildActionMenu(localImage)
                  else
                    Icon(
                      Icons.open_in_full_rounded,
                      size: 16,
                      color: AppColor.textSecondary(context),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildActionMenu(bool isDownloaded) {
    if (!isDownloaded) return const SizedBox.shrink();

    return PopupMenuButton<_AttachmentMenuAction>(
      enabled: !_isDownloading,
      tooltip: 'Attachment actions',
      onSelected: _handleMenuAction,
      itemBuilder: (context) => [
        PopupMenuItem(
          value: _AttachmentMenuAction.save,
          child: Row(
            children: [
              Icon(
                Icons.download_for_offline_outlined,
                size: 18,
                color: AppColor.primary(context),
              ),
              const SizedBox(width: 12),
              Text(
                'Save to Downloads',
                style: TextStyle(color: AppColor.foreground(context)),
              ),
            ],
          ),
        ),
        PopupMenuItem(
          value: _AttachmentMenuAction.delete,
          child: const Row(
            children: [
              Icon(Icons.delete_outline_rounded, size: 18, color: Colors.red),
              SizedBox(width: 12),
              Text('Delete', style: TextStyle(color: Colors.red)),
            ],
          ),
        ),
      ],
      icon: const Icon(Icons.more_vert_rounded),
    );
  }

  Widget _imagePlaceholder(BuildContext context) {
    return ColoredBox(
      color: AppColor.cardBackground(context),
      child: Center(
        child: Icon(
          Icons.broken_image_outlined,
          size: 42,
          color: AppColor.textSecondary(context),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final localState = ref.watch(attachmentStoreNotifierProvider).value ?? {};
    final localRow = localState[widget.attachment.id];
    final isDownloaded =
        localRow != null && localRow.downloadState == 'downloaded';
    final isPdf = widget.attachment.contentType.contains('pdf');
    final isImage = widget.attachment.kind.toLowerCase() == 'image';

    if (isImage) return _buildImageCard(context, localState);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GlassBorder(
        borderRadius: BorderRadius.circular(8),
        color: AppColor.glassSurface(context),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColor.background(context),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: _handleTap,
              child: Row(
                children: [
                  Icon(
                    isPdf ? Icons.picture_as_pdf : Icons.insert_drive_file,
                    color: isPdf ? Colors.red : AppColor.primary(context),
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.attachment.fileName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColor.foreground(context),
                          ),
                        ),
                        Text(
                          '${(widget.attachment.sizeBytes / 1024).toStringAsFixed(1)} KB',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColor.textSecondary(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (_isDownloading)
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        value: _progress == 0 ? null : _progress,
                        strokeWidth: 2,
                        color: AppColor.primary(context),
                      ),
                    )
                  else if (isDownloaded || _localPath != null)
                    const Icon(
                      Icons.check_circle,
                      color: Color(0xFF10B981),
                      size: 24,
                    )
                  else
                    Icon(
                      Icons.download_rounded,
                      color: AppColor.primary(context),
                      size: 24,
                    ),
                ],
              ),
            ),
          ),
          if (widget.showActions) ...[
            const SizedBox(width: 4),
            _buildActionMenu(isDownloaded || _localPath != null),
          ],
        ],
          ),
        ),
      ),
    );
  }
}
