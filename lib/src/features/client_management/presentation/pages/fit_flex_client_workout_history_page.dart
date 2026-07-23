import 'package:firebase_auth/firebase_auth.dart';
import 'package:fit_flex_club/src/core/common/services/service_locator.dart';
import 'package:fit_flex_club/src/core/common/theme/app_tokens.dart';
import 'package:fit_flex_club/src/core/common/widgets/fit_flex_skeleton.dart';
import 'package:fit_flex_club/src/features/workout_history/data/models/workout_history_model.dart';
import 'package:fit_flex_club/src/features/workout_history/presentation/bloc/workout_history_bloc.dart';
import 'package:fit_flex_club/src/features/workout_history/presentation/widgets/workout_history_feed_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class FitFlexClientWorkoutHistoryPage extends StatefulWidget {
  static const String route = '/fit-flex-client-history';

  const FitFlexClientWorkoutHistoryPage({super.key});
  @override
  State<FitFlexClientWorkoutHistoryPage> createState() =>
      _FitFlexClientWorkoutHistoryPageState();
}

class _FitFlexClientWorkoutHistoryPageState
    extends State<FitFlexClientWorkoutHistoryPage> {
  @override
  void initState() {
    super.initState();
    context.read<WorkoutHistoryBloc>().add(
          GetWorkoutHistoryEvent(
            cliendId: getIt<FirebaseAuth>().currentUser?.uid,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FitFlexTokens.surface,
      body: BlocBuilder<WorkoutHistoryBloc, WorkoutHistoryState>(
        builder: (context, state) {
          if (state is GetWorkoutHistoryComplete) {
            final histories =
                (state.workoutHistory ?? const <WorkoutHistoryModel?>[])
                    .whereType<WorkoutHistoryModel>()
                    .toList();
            return WorkoutHistoryFeed(
              title: 'Workout history',
              histories: histories,
            );
          }
          return _loading();
        },
      ),
    );
  }

  Widget _loading() {
    return Column(
      children: [
        // Header placeholder matching WorkoutHistoryFeed's ink FitFlexHeader
        // (title/subtitle + calendar action + date strip) so the header stays
        // put and only the list swaps when data arrives.
        FitFlexSkeleton(
          dark: true,
          child: Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              color: FitFlexTokens.ink,
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular(FitFlexTokens.radiusXl),
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                    child: Row(
                      children: const [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SkeletonLine(width: 160, height: 18),
                              SizedBox(height: 8),
                              SkeletonLine(width: 120, height: 12),
                            ],
                          ),
                        ),
                        SizedBox(width: 8),
                        SkeletonCircle(size: 42),
                      ],
                    ),
                  ),
                  const SizedBox(height: FitFlexTokens.space16),
                  // Date strip of day chips.
                  SizedBox(
                    height: 60,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(
                          horizontal: FitFlexTokens.space16),
                      children: const [
                        SkeletonBox(width: 52, height: 52, radius: 14),
                        SizedBox(width: FitFlexTokens.space8),
                        SkeletonBox(width: 52, height: 52, radius: 14),
                        SizedBox(width: FitFlexTokens.space8),
                        SkeletonBox(width: 52, height: 52, radius: 14),
                        SizedBox(width: FitFlexTokens.space8),
                        SkeletonBox(width: 52, height: 52, radius: 14),
                        SizedBox(width: FitFlexTokens.space8),
                        SkeletonBox(width: 52, height: 52, radius: 14),
                      ],
                    ),
                  ),
                  const SizedBox(height: FitFlexTokens.space16),
                ],
              ),
            ),
          ),
        ),
        const Expanded(child: SkeletonList(itemCount: 6)),
      ],
    );
  }
}
