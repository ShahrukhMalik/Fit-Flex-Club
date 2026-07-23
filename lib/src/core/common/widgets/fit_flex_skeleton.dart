import 'package:fit_flex_club/src/core/common/theme/app_tokens.dart';
import 'package:flutter/material.dart';

/// Shared skeleton-loading system for Fit Flex Club.
///
/// Instead of a single flat shimmer box, compose the real layout out of
/// [SkeletonBox] / [SkeletonLine] / [SkeletonCircle] placeholders and wrap the
/// whole thing in a [FitFlexSkeleton]. A single highlight band then sweeps
/// across every placeholder at once, so the loading state mirrors the shapes
/// and forms of the content that is about to appear.
///
/// Use `dark: true` when the placeholders sit on a dark ink surface (e.g. a
/// momentum header) so the shimmer tones read correctly against it.
class FitFlexSkeleton extends StatefulWidget {
  final Widget child;
  final bool dark;

  const FitFlexSkeleton({
    super.key,
    required this.child,
    this.dark = false,
  });

  @override
  State<FitFlexSkeleton> createState() => _FitFlexSkeletonState();
}

class _FitFlexSkeletonState extends State<FitFlexSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color base =
        widget.dark ? const Color(0xFF3C4051) : const Color(0xFFEAE1D3);
    final Color highlight =
        widget.dark ? const Color(0xFF515670) : const Color(0xFFF8F3EA);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            final slide = (_controller.value * 2 - 1) * bounds.width;
            return LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [base, highlight, base],
              stops: const [0.30, 0.5, 0.70],
              transform: _SlideTransform(slide),
            ).createShader(bounds);
          },
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

/// Slides a gradient horizontally so the highlight band sweeps across.
class _SlideTransform extends GradientTransform {
  final double dx;
  const _SlideTransform(this.dx);

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues(dx, 0, 0);
}

/// Base placeholder color (the shimmer recolors it while animating; this is
/// what shows if a placeholder is used outside a [FitFlexSkeleton]).
const Color kSkeletonShape = Color(0xFFEAE1D3);

/// A rounded rectangular placeholder block.
class SkeletonBox extends StatelessWidget {
  final double? width;
  final double height;
  final double radius;

  const SkeletonBox({
    super.key,
    this.width,
    this.height = 16,
    this.radius = 8,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: kSkeletonShape,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// A short placeholder line for a run of text (fully rounded ends).
class SkeletonLine extends StatelessWidget {
  final double? width;
  final double height;

  const SkeletonLine({super.key, this.width, this.height = 12});

  @override
  Widget build(BuildContext context) =>
      SkeletonBox(width: width, height: height, radius: height / 2);
}

/// A circular placeholder (avatar / icon tile / progress ring).
class SkeletonCircle extends StatelessWidget {
  final double size;

  const SkeletonCircle({super.key, required this.size});

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          color: kSkeletonShape,
          shape: BoxShape.circle,
        ),
      );
}

/// A soft card placeholder for a list row: a leading tile/avatar, two text
/// lines, and an optional trailing block — matching the app's list-card shape.
class SkeletonListCard extends StatelessWidget {
  final double leadingSize;
  final bool leadingCircle;
  final bool trailing;
  final EdgeInsetsGeometry margin;

  const SkeletonListCard({
    super.key,
    this.leadingSize = 48,
    this.leadingCircle = false,
    this.trailing = false,
    this.margin = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: FitFlexTokens.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: FitFlexTokens.cardBorder),
      ),
      child: Row(
        children: [
          leadingCircle
              ? SkeletonCircle(size: leadingSize)
              : SkeletonBox(
                  width: leadingSize, height: leadingSize, radius: 12),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonLine(width: 150, height: 13),
                SizedBox(height: 8),
                SkeletonLine(width: 90, height: 11),
              ],
            ),
          ),
          if (trailing) ...[
            const SizedBox(width: 10),
            const SkeletonBox(width: 36, height: 24, radius: 8),
          ],
        ],
      ),
    );
  }
}

/// A non-scrolling column of [SkeletonListCard]s wrapped in one shimmer — a
/// drop-in loading state for list screens.
class SkeletonList extends StatelessWidget {
  final int itemCount;
  final EdgeInsetsGeometry padding;
  final bool leadingCircle;
  final bool trailing;

  const SkeletonList({
    super.key,
    this.itemCount = 6,
    this.padding = const EdgeInsets.all(16),
    this.leadingCircle = false,
    this.trailing = false,
  });

  @override
  Widget build(BuildContext context) {
    return FitFlexSkeleton(
      child: ListView.separated(
        padding: padding,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: itemCount,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (_, __) => SkeletonListCard(
          leadingCircle: leadingCircle,
          trailing: trailing,
        ),
      ),
    );
  }
}
