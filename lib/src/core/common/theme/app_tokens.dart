import 'package:flutter/material.dart';

/// App-wide design tokens for the Fit Flex Club UI revamp.
///
/// These are derived entirely from the existing [globalColorScheme] identity
/// (peachy-orange primary, warm ink, warm neutrals, coral-red accents) — no
/// new hues are introduced. They exist to give every screen a consistent,
/// modern "soft surface" language instead of the old 2px-outline look,
/// without each widget hand-rolling the same hex values.
class FitFlexTokens {
  FitFlexTokens._();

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

  // --- Full-palette parity with globalColorScheme ---
  // Exact values mirrored from the app ColorScheme so the whole app can route
  // through FitFlexTokens without any color shift. Prefer the semantic members
  // above (ink/peach/card/…) for new work; these cover the remaining scheme
  // roles (reds, errors, warm neutrals, on-color foregrounds).

  /// Warm surface used as the themed scaffold/background (ColorScheme.surface).
  static const Color surface = Color(0xFFFFF4E6);

  /// White foreground used on strong/saturated fills (on-secondary/error/etc).
  static const Color onStrong = Color(0xFFFFFFFF);

  /// Warm borders/dividers.
  static const Color outline = Color(0xFFE8D5C4);
  static const Color outlineVariant = Color(0xFFDBC4B1);

  /// Light peach (ColorScheme.inversePrimary).
  static const Color peachSoft = Color(0xFFFFE2B0);

  /// Coral / red family (ColorScheme secondary/tertiary shades).
  static const Color coralDeep = Color(0xFFFF5252);
  static const Color red = Color(0xFFE64A4A);
  static const Color redDeep = Color(0xFFD32F2F);

  /// Error family.
  static const Color error = Color(0xFFB71C1C);
  static const Color errorTint = Color(0xFFFFEBEE);
  static const Color errorTextDeep = Color(0xFF932121);

  /// Elevation shadow color (ColorScheme.shadow ≈ black @ 10%).
  static const Color shadowColor = Color(0x1A000000);

  /// A subtle elevation used sparingly on the momentum header.
  static List<BoxShadow> get softShadow => [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.06),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
      ];
}
