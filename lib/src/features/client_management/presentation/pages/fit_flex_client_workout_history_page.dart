import 'package:firebase_auth/firebase_auth.dart';
import 'package:fit_flex_club/src/core/common/services/service_locator.dart';
import 'package:fit_flex_club/src/core/common/theme/app_tokens.dart';
import 'package:fit_flex_club/src/core/common/widgets/platfom_loader.dart';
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
          final complete = state is GetWorkoutHistoryComplete;
          final histories = complete
              ? (state.workoutHistory ?? const <WorkoutHistoryModel?>[])
                  .whereType<WorkoutHistoryModel>()
                  .toList()
              : <WorkoutHistoryModel>[];
          return Column(
            children: [
              _header(histories.length),
              Expanded(
                child: complete
                    ? WorkoutHistoryFeed(histories: histories)
                    : _loading(),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _header(int count) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: FitFlexTokens.ink,
        borderRadius: BorderRadius.vertical(
            bottom: Radius.circular(FitFlexTokens.radiusXl)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            FitFlexTokens.space20,
            FitFlexTokens.space16,
            FitFlexTokens.space20,
            FitFlexTokens.space16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Workout history',
                  style:
                      FitFlexTokens.title.copyWith(color: FitFlexTokens.onInk)),
              const SizedBox(height: FitFlexTokens.space4),
              Text(
                '$count session${count == 1 ? '' : 's'} logged',
                style: FitFlexTokens.caption
                    .copyWith(color: FitFlexTokens.onInkMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _loading() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(FitFlexTokens.space16),
      child: Column(
        children: List.generate(
          5,
          (index) => Padding(
            padding: const EdgeInsets.only(bottom: FitFlexTokens.space12),
            child: PlatformLoader().buildLoader(
              type: LoaderType.shimmer,
              height: 100,
            ),
          ),
        ),
      ),
    );
  }
}
