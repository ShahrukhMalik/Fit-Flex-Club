import 'package:fit_flex_club/src/core/common/theme/app_tokens.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_appbar.dart';
import 'package:fit_flex_club/src/features/client_profile/domain/entities/client_entity.dart';
import 'package:fit_flex_club/src/features/workout_history/data/models/workout_history_model.dart';
import 'package:fit_flex_club/src/features/workout_history/presentation/widgets/workout_history_feed_widget.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class FitFlexTrainerHistoryPage extends StatelessWidget {
  static const String route = 'trainer-history';

  final List<WorkoutHistoryModel> histories;
  final ClientEntity client;

  const FitFlexTrainerHistoryPage({
    super.key,
    required this.histories,
    required this.client,
  });

  @override
  Widget build(BuildContext context) {
    final name = client.username;
    return Scaffold(
      backgroundColor: FitFlexTokens.surface,
      appBar: PlatformAppbar.basicAppBar(
        title: name == null ? 'Workout history' : "$name's history",
        context: context,
        onLeadingPressed: () => context.pop(),
        backgroundColor: FitFlexTokens.ink,
      ),
      body: WorkoutHistoryFeed(histories: histories),
    );
  }
}
