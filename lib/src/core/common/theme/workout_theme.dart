import 'package:flutter/material.dart';

/// Design tokens for the workout feature revamp.
///
/// These are derived entirely from the existing [globalColorScheme] identity
/// (peachy-orange primary, warm ink, warm neutrals, coral-red accents) — no
/// new hues are introduced. They exist to give the redesigned workout screens
/// a consistent, modern "soft surface" language instead of the old 2px-outline
/// look, without every widget hand-rolling the same hex values.
class FitFlexWorkoutTokens {
  FitFlexWorkoutTokens._();

  /// Deep warm ink — used for the momentum header and strong/selected states.
  static const Color ink = Color(0xFF2D3142);
  static const Color inkSoft = Color(0xFF6C6F80);
  static const Color onInk = Color(0xFFFFF4E6);
  static const Color onInkMuted = Color(0xFFB8BBC6);

  /// Brand peach — the "accomplished / active" accent.
  static const Color peach = Color(0xFFFFCD7C);
  static const Color peachDeep = Color(0xFFFFB84D);

  /// Warm surfaces.
  static const Color canvas = Color(0xFFFFF8EF);
  static const Color card = Colors.white;
  static const Color cardBorder = Color(0xFFF0E0CC);

  /// Peach tints for icon tiles and completed surfaces.
  static const Color peachTint = Color(0xFFFCEECF);
  static const Color peachTintBorder = Color(0xFFF0D9BC);
  static const Color peachTextDeep = Color(0xFF7A5A1E);
  static const Color peachTextSoft = Color(0xFFA98A5C);

  /// Neutral / locked surfaces.
  static const Color neutralSurface = Color(0xFFEDE7DE);
  static const Color neutralText = Color(0xFF9A9C86);

  /// Coral-red accent (muscle group / category tags).
  static const Color coral = Color(0xFFFF7C7C);
  static const Color coralTint = Color(0xFFFAECE7);
  static const Color coralTextDeep = Color(0xFF993C1D);

  /// A subtle elevation used sparingly on the momentum header.
  static List<BoxShadow> get softShadow => [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.06),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
      ];
}
