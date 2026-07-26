import 'package:fit_flex_club/src/core/common/theme/app_tokens.dart';
// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fit_flex_club/src/core/common/services/service_locator.dart';
import 'package:fit_flex_club/src/core/common/widgets/fit_flex_header.dart';
import 'package:fit_flex_club/src/features/broadcast/presentation/pages/fit_flex_announcements_page.dart';
import 'package:fit_flex_club/src/features/broadcast/presentation/pages/fit_flex_personalized_notification_page.dart';
import 'package:fit_flex_club/src/features/chat/presentation/pages/fit_flex_one_to_one_chat_page.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class FitFlexTrainerHubPage extends StatelessWidget {
  static const route = '/trainer_hub';
  const FitFlexTrainerHubPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: FitFlexTokens.surface,
      body: FeaturesPage(),
    );
  }
}

class Feature {
  final String title;
  final String description;
  final IconData icon;
  final bool isPremium;
  final String comingSoon;
  final String route;

  const Feature({
    required this.title,
    required this.description,
    required this.icon,
    required this.isPremium,
    this.comingSoon = '',
    required this.route,
  });
}

class FeaturesPage extends StatelessWidget {
  const FeaturesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final List<Feature> features = [
      const Feature(
        title: 'Personalized Notifications',
        description:
            'Send customized reminders, updates, and progress reports to boost client engagement.',
        icon: Icons.notifications_active_rounded,
        isPremium: true,
        route:
            '${FitFlexTrainerHubPage.route}/${FitFlexPersonalizedNotificationPage.route}',
      ),
      const Feature(
        title: 'One-to-One Chat',
        description:
            'Engage clients directly with private messaging for guidance and real-time support.',
        icon: Icons.chat_bubble_rounded,
        isPremium: true,
        route:
            '${FitFlexTrainerHubPage.route}/${FitFlexOneToOneChatPage.route}',
      ),
      const Feature(
        title: 'Announcements',
        description:
            'Share updates, promotions, and events with all clients at once.',
        icon: Icons.campaign_rounded,
        isPremium: true,
        route:
            '${FitFlexTrainerHubPage.route}/${FitFlexAnnouncementsPage.route}',
      ),
    ];

    return Column(
      children: [
        FitFlexHeader(
          title: 'Trainer Hub',
          subtitle: DateFormat('EEEE, MMMM d').format(DateTime.now()),
        ),
        Expanded(
          child: ListView.separated(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              FitFlexTokens.space16,
              FitFlexTokens.space16,
              FitFlexTokens.space16,
              120,
            ),
            itemCount: features.length + 1,
            separatorBuilder: (_, __) =>
                const SizedBox(height: FitFlexTokens.space12),
            itemBuilder: (context, index) {
              if (index == 0) {
                return const Padding(
                  padding: EdgeInsets.only(bottom: FitFlexTokens.space4),
                  child: Text(
                    'Stay connected with your clients through multiple channels.',
                    style: FitFlexTokens.body,
                  ),
                );
              }
              return _FeatureCard(feature: features[index - 1]);
            },
          ),
        ),
      ],
    );
  }
}

class _FeatureCard extends StatelessWidget {
  final Feature feature;
  const _FeatureCard({required this.feature});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: FitFlexTokens.card,
        borderRadius: BorderRadius.circular(FitFlexTokens.radiusLg),
        border: Border.all(color: FitFlexTokens.cardBorder, width: 1),
      ),
      padding: const EdgeInsets.all(FitFlexTokens.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: FitFlexTokens.iconTile,
                height: FitFlexTokens.iconTile,
                decoration: BoxDecoration(
                  color: FitFlexTokens.peachTint,
                  borderRadius: BorderRadius.circular(FitFlexTokens.radiusMd),
                ),
                child: Icon(
                  feature.icon,
                  size: 24,
                  color: FitFlexTokens.peachDeep,
                ),
              ),
              const SizedBox(width: FitFlexTokens.space12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            feature.title,
                            style: FitFlexTokens.titleSm,
                          ),
                        ),
                        if (feature.isPremium) ...[
                          const SizedBox(width: FitFlexTokens.space8),
                          const _PremiumChip(),
                        ],
                      ],
                    ),
                    const SizedBox(height: FitFlexTokens.space4),
                    Text(
                      feature.description,
                      style: FitFlexTokens.caption,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: FitFlexTokens.space16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => context.go(
                feature.route,
                extra: {
                  'currentUserId': getIt<FirebaseAuth>().currentUser?.uid,
                },
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: FitFlexTokens.peach,
                foregroundColor: FitFlexTokens.ink,
                elevation: 0,
                padding:
                    const EdgeInsets.symmetric(vertical: FitFlexTokens.space12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(FitFlexTokens.radiusMd),
                ),
              ),
              child: const Text(
                'Explore Feature',
                style: FitFlexTokens.bodyStrong,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PremiumChip extends StatelessWidget {
  const _PremiumChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: FitFlexTokens.space8, vertical: 4),
      decoration: BoxDecoration(
        color: FitFlexTokens.peachTint,
        borderRadius: BorderRadius.circular(FitFlexTokens.radiusSm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: const [
          Icon(Icons.star_rounded, size: 13, color: FitFlexTokens.peachTextDeep),
          SizedBox(width: 3),
          Text(
            'Premium',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: FitFlexTokens.peachTextDeep,
            ),
          ),
        ],
      ),
    );
  }
}
