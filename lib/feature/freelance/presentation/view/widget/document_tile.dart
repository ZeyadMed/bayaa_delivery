import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../../core/helpers/logger.dart';
import '../../../../../extensions/context_extension.dart';
import '../../../../shared/widgets/driver_colors.dart';

/// Server limits for every uploaded photo.
const int maxPhotoBytes = 5 * 1024 * 1024;
const List<String> allowedPhotoExtensions = ['jpg', 'jpeg', 'png', 'webp'];

/// Camera or gallery, then resized and re-encoded (≤ 1600 px, JPEG 75%) so
/// a phone photo fits well under 5 MB. Returns null when cancelled or when
/// the result still breaks the server's rules (the reason is shown).
Future<File?> pickDocumentPhoto(BuildContext context, String label) async {
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('صوّر بالكاميرا'),
              onTap: () => Navigator.of(ctx).pop(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('اختار من الصور'),
              onTap: () => Navigator.of(ctx).pop(ImageSource.gallery),
            ),
          ],
        ),
      ),
    ),
  );
  if (source == null) return null;

  final XFile? picked;
  try {
    picked = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 75,
    );
  } catch (e) {
    // Permission denied, or no camera (simulator).
    loggerError('Picking a document photo failed: $e');
    if (context.mounted) {
      context.showErrorMessage('مش قادرين نفتح الكاميرا أو الصور');
    }
    return null;
  }
  if (picked == null) return null;

  final file = File(picked.path);
  final ext = picked.path.split('.').last.toLowerCase();
  if (!allowedPhotoExtensions.contains(ext)) {
    if (context.mounted) {
      context.showErrorMessage('الصورة لازم تكون jpg أو png أو webp');
    }
    return null;
  }
  if (await file.length() > maxPhotoBytes) {
    if (context.mounted) {
      context.showErrorMessage('الصورة أكبر من 5 ميجا، اختار صورة تانية');
    }
    return null;
  }
  return file;
}

/// One of the 7 document photos: preview (the picked file, else the
/// uploaded [url]), its label, and a check mark once it's there.
class DocumentTile extends StatelessWidget {
  const DocumentTile({
    super.key,
    required this.label,
    required this.onTap,
    this.file,
    this.url,
    this.enabled = true,
  });

  final String label;
  final File? file;

  /// The photo already on the server (edit mode).
  final String? url;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final hasPhoto = file != null || url != null;
    final Widget preview;
    if (file != null) {
      preview = Image.file(file!, fit: BoxFit.cover);
    } else if (url != null) {
      preview = CachedNetworkImage(
        imageUrl: url!,
        fit: BoxFit.cover,
        errorWidget: (_, _, _) =>
            const Icon(Icons.broken_image_outlined, color: DriverColors.muted),
      );
    } else {
      preview = const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.add_a_photo_outlined,
            size: 30,
            color: DriverColors.primary,
          ),
          SizedBox(height: 6),
          Text(
            'اضغط واختار',
            style: TextStyle(fontSize: 11.5, color: DriverColors.muted),
          ),
        ],
      );
    }

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: file != null
                  ? DriverColors.available
                  : DriverColors.border,
              width: file != null ? 2 : 1.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ColoredBox(color: DriverColors.background, child: preview),
                    if (hasPhoto)
                      PositionedDirectional(
                        top: 6,
                        end: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'تغيير',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                child: Row(
                  children: [
                    Icon(
                      hasPhoto ? Icons.check_circle : Icons.circle_outlined,
                      size: 18,
                      color: hasPhoto
                          ? DriverColors.available
                          : DriverColors.border,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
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
}
