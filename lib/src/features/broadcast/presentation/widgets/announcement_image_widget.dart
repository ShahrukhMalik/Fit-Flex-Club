import 'dart:typed_data';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

class AnnouncementImageWidget extends StatelessWidget {
  final Uint8List? mediaBytes;
  final String? mediaUrl;

  const AnnouncementImageWidget({
    super.key,
    this.mediaBytes,
    this.mediaUrl,
  });

  @override
  Widget build(BuildContext context) {
    // The image already fills the frame with BoxFit.cover, so the previous
    // frosted-glass BackdropFilter behind it was never visible — and on iOS
    // (Impeller) that BackdropFilter rendered the image color-inverted
    // ("negative"). Render the image directly on a solid backdrop instead.
    return ClipRRect(
      child: Container(
        color: Colors.black,
        alignment: Alignment.center,
        child: _buildImage(),
      ),
    );
  }

  Widget _buildImage() {
    if (mediaBytes != null) {
      return Image.memory(
        mediaBytes!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (context, error, stackTrace) =>
            const Icon(Icons.broken_image, size: 48),
      );
    } else if (mediaUrl != null) {
      return CachedNetworkImage(
        imageUrl: mediaUrl!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        placeholder: (context, url) => _SkeletonPlaceholder(),
        errorWidget: (context, url, error) =>
            const Icon(Icons.broken_image, size: 48),
      );
    } else {
      return const Icon(Icons.image_not_supported, size: 48);
    }
  }
}

/// Simple skeleton placeholder for lazy-loaded images
class _SkeletonPlaceholder extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Center(
        child: CupertinoActivityIndicator(
          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
        ),
      ),
    );
  }
}
