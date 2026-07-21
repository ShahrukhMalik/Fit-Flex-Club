import 'dart:typed_data';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Renders the trainer/coach image so it cleanly fills its frame.
///
/// The parent is expected to clip/shape it (the home hero wraps this in a
/// rounded [ClipRRect]). Falls back to the app logo when no image is
/// available or on error.
class TrainerImageWidget extends StatelessWidget {
  final Uint8List? mediaBytes;
  final String? mediaUrl;
  final BoxFit fit;

  const TrainerImageWidget({
    super.key,
    this.mediaBytes,
    this.mediaUrl,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(child: _buildImage());
  }

  Widget _fallback() {
    return Image.asset(
      'assets/images/fit_flex_logo.png',
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
    );
  }

  Widget _loading() {
    return Container(
      color: const Color(0xFF3A3E4B),
      child: const Center(
        child: CupertinoActivityIndicator(color: Color(0xFFFFCD7C)),
      ),
    );
  }

  Widget _buildImage() {
    if (mediaBytes != null) {
      return Image.memory(
        mediaBytes!,
        fit: fit,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (context, error, stackTrace) => _fallback(),
      );
    }
    if (mediaUrl != null) {
      return Image.network(
        mediaUrl!,
        fit: fit,
        width: double.infinity,
        height: double.infinity,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return _loading();
        },
        errorBuilder: (context, error, stackTrace) => _fallback(),
      );
    }
    return _fallback();
  }
}
