import 'package:fit_flex_club/src/core/common/theme/app_tokens.dart';
import 'package:flutter/material.dart';

/// The app's standard header — a dark ink band with a rounded bottom, a title
/// (+ optional subtitle), an optional back button and trailing [actions], and
/// an optional [bottom] widget rendered inside the band (e.g. a date strip).
///
/// Placed at the top of a page body (not `Scaffold.appBar`) so it can carry a
/// subtitle / bottom content and the rounded bottom. Use [FitFlexHeader.action]
/// for consistent circular action buttons.
class FitFlexHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool showBack;
  final VoidCallback? onBack;
  final List<Widget> actions;
  final Widget? bottom;

  /// Optional widget shown before the title (e.g. an icon tile or avatar).
  final Widget? leading;

  const FitFlexHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.showBack = false,
    this.onBack,
    this.actions = const [],
    this.bottom,
    this.leading,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: FitFlexTokens.ink,
        borderRadius: BorderRadius.vertical(
            bottom: Radius.circular(FitFlexTokens.radiusXl)),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                FitFlexTokens.space12,
                FitFlexTokens.space12,
                FitFlexTokens.space16,
                0,
              ),
              child: Row(
                children: [
                  if (showBack) ...[
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: onBack ?? () => Navigator.of(context).maybePop(),
                      child: const SizedBox(
                        width: 44,
                        height: 44,
                        child: Icon(Icons.arrow_back_rounded,
                            color: FitFlexTokens.onInk, size: 22),
                      ),
                    ),
                    const SizedBox(width: FitFlexTokens.space4),
                  ] else
                    const SizedBox(width: FitFlexTokens.space4),
                  if (leading != null) ...[
                    leading!,
                    const SizedBox(width: FitFlexTokens.space12),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: FitFlexTokens.title
                              .copyWith(color: FitFlexTokens.onInk),
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: FitFlexTokens.caption
                                .copyWith(color: FitFlexTokens.onInkMuted),
                          ),
                        ],
                      ],
                    ),
                  ),
                  for (final a in actions)
                    Padding(
                      padding: const EdgeInsets.only(left: FitFlexTokens.space8),
                      child: a,
                    ),
                ],
              ),
            ),
            if (bottom != null) ...[
              const SizedBox(height: FitFlexTokens.space16),
              bottom!,
            ],
            const SizedBox(height: FitFlexTokens.space16),
          ],
        ),
      ),
    );
  }
}

/// A consistent circular header action button (icon + tap).
class FitFlexHeaderAction extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const FitFlexHeaderAction({super.key, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: FitFlexTokens.onInk.withValues(alpha: 0.10),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: FitFlexTokens.onInk, size: 20),
      ),
    );
  }
}
