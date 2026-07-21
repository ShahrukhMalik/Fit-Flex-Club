import 'package:fit_flex_club/src/core/common/theme/app_tokens.dart';
import 'package:flutter/material.dart';

class FitFlexClientMeasurePage extends StatelessWidget {
  static const String route = '/fit-flex-client-measure';
  const FitFlexClientMeasurePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FitFlexTokens.surface,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 88,
                height: 88,
                decoration: const BoxDecoration(
                  color: FitFlexTokens.peachTint,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.straighten_rounded,
                  size: 42,
                  color: FitFlexTokens.peachDeep,
                ),
              ),
              const SizedBox(height: 22),
              const Text(
                'Body measurements',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: FitFlexTokens.ink,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Track your measurements over time. This is coming soon.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: FitFlexTokens.inkSoft,
                ),
              ),
              const SizedBox(height: 20),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: FitFlexTokens.peach,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Coming soon',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: FitFlexTokens.peachTextDeep,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
