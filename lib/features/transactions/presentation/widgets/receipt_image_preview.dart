import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';

/// Widget hiển thị xem trước ảnh hóa đơn (hỗ trợ cả file path trên Android lẫn data URI trên Web).
class ReceiptImagePreview extends StatelessWidget {
  const ReceiptImagePreview({
    super.key,
    required this.pathOrDataUri,
    this.height = 180,
    this.onRemove,
  });

  final String pathOrDataUri;
  final double height;
  final VoidCallback? onRemove;

  ImageProvider? _buildProvider() {
    if (pathOrDataUri.startsWith('data:')) {
      final commaIndex = pathOrDataUri.indexOf(',');
      if (commaIndex == -1) return null;
      try {
        final bytes = base64Decode(pathOrDataUri.substring(commaIndex + 1));
        return MemoryImage(bytes);
      } catch (_) {
        return null;
      }
    }
    if (kIsWeb) return null;
    final file = File(pathOrDataUri);
    return FileImage(file);
  }

  void _openFullScreen(BuildContext context, ImageProvider provider) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.all(AppSpacing.md),
        child: Stack(
          children: [
            InteractiveViewer(
              child: Image(
                image: provider,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const _MissingImageFallback(),
              ),
            ),
            Positioned(
              top: AppSpacing.xs,
              right: AppSpacing.xs,
              child: IconButton.filledTonal(
                tooltip: 'Đóng',
                onPressed: () => Navigator.of(dialogContext).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = _buildProvider();
    final colorScheme = Theme.of(context).colorScheme;

    return ClipRRect(
      borderRadius: AppRadius.borderMedium,
      child: Container(
        height: height,
        width: double.infinity,
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest,
          borderRadius: AppRadius.borderMedium,
          border: Border.all(color: colorScheme.outline),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (provider == null)
              const _MissingImageFallback()
            else
              InkWell(
                onTap: () => _openFullScreen(context, provider),
                child: Image(
                  image: provider,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const _MissingImageFallback(),
                ),
              ),
            if (onRemove != null)
              Positioned(
                top: AppSpacing.xs,
                right: AppSpacing.xs,
                child: IconButton.filledTonal(
                  tooltip: 'Gỡ ảnh hóa đơn',
                  onPressed: onRemove,
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MissingImageFallback extends StatelessWidget {
  const _MissingImageFallback();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.broken_image_outlined,
              size: 36,
              color: colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Không thể hiển thị ảnh hóa đơn',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
