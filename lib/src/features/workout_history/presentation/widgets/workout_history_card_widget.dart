import 'package:fit_flex_club/src/core/common/theme/app_tokens.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/exercise_model.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/set_model.dart';
import 'package:flutter/material.dart';

// --- Shared completion logic (used by the card and the history feed summary) ---

bool historyTracks(ExerciseModel ex, String key) => ex.parameters?[key] == true;

String _numStr(num? v) {
  if (v == null) return '0';
  return v == v.roundToDouble() ? v.toInt().toString() : v.toString();
}

/// Completion of a single set (0–100) against its tracked targets.
double historySetCompletion(ExerciseModel ex, SetModel set) {
  final ratios = <double>[];
  if (historyTracks(ex, 'reps') && (set.targetReps ?? 0) > 0) {
    ratios.add((set.actualReps ?? 0) / set.targetReps!);
  }
  if (historyTracks(ex, 'weight') && (set.targetWeight ?? 0) > 0) {
    ratios.add((set.actualWeight ?? 0) / set.targetWeight!);
  }
  if (historyTracks(ex, 'duration') && (set.targetTime?.inSeconds ?? 0) > 0) {
    ratios.add((set.actualTime?.inSeconds ?? 0) / set.targetTime!.inSeconds);
  }
  if (ratios.isEmpty) return 0;
  final avg = ratios.reduce((a, b) => a + b) / ratios.length * 100;
  return avg.clamp(0, 100).toDouble();
}

/// Average completion (0–100) across an exercise's sets.
double historyExerciseCompletion(ExerciseModel ex) {
  if (ex.sets.isEmpty) return 0;
  return ex.sets.map((s) => historySetCompletion(ex, s)).reduce((a, b) => a + b) /
      ex.sets.length;
}

String historySetActual(ExerciseModel ex, SetModel set) {
  if (historyTracks(ex, 'weight') && historyTracks(ex, 'reps')) {
    return '${_numStr(set.actualWeight)}kg × ${set.actualReps ?? 0}';
  }
  if (historyTracks(ex, 'reps')) return '${set.actualReps ?? 0} reps';
  if (historyTracks(ex, 'duration')) {
    return '${(set.actualTime ?? Duration.zero).inMinutes} min';
  }
  if (historyTracks(ex, 'weight')) return '${_numStr(set.actualWeight)}kg';
  return '';
}

/// A single logged exercise in the workout-history feed.
///
/// Collapsed by default to a scannable summary row (icon · name · %); tapping
/// expands the per-set breakdown (progressive disclosure). Shared by the client
/// and trainer history screens.
class WorkoutHistoryCard extends StatefulWidget {
  final ExerciseModel exercise;

  const WorkoutHistoryCard({super.key, required this.exercise});

  @override
  State<WorkoutHistoryCard> createState() => _WorkoutHistoryCardState();
}

class _WorkoutHistoryCardState extends State<WorkoutHistoryCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final exercise = widget.exercise;
    final overall = historyExerciseCompletion(exercise);
    final isDurationOnly = historyTracks(exercise, 'duration') &&
        !historyTracks(exercise, 'weight') &&
        !historyTracks(exercise, 'reps');

    return Container(
      margin: const EdgeInsets.only(bottom: FitFlexTokens.space12),
      decoration: BoxDecoration(
        color: FitFlexTokens.card,
        borderRadius: BorderRadius.circular(FitFlexTokens.radiusLg),
        border: Border.all(color: FitFlexTokens.cardBorder, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.all(FitFlexTokens.space12),
              child: Row(
                children: [
                  Container(
                    width: FitFlexTokens.iconTile,
                    height: FitFlexTokens.iconTile,
                    decoration: BoxDecoration(
                      color: FitFlexTokens.peachTint,
                      borderRadius:
                          BorderRadius.circular(FitFlexTokens.radiusMd),
                    ),
                    child: Icon(
                      isDurationOnly
                          ? Icons.timer_outlined
                          : Icons.fitness_center_rounded,
                      color: FitFlexTokens.peachDeep,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: FitFlexTokens.space12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(exercise.name ?? '',
                            style: FitFlexTokens.bodyStrong),
                        Text(
                          '${exercise.sets.length} set${exercise.sets.length == 1 ? '' : 's'}'
                          '${(exercise.muscleGroup ?? '').isNotEmpty ? ' · ${exercise.muscleGroup}' : ''}',
                          style: FitFlexTokens.caption,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: FitFlexTokens.space8),
                  _CompletionBadge(percent: overall.round()),
                  const SizedBox(width: FitFlexTokens.space4),
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: FitFlexTokens.inkSoft,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            alignment: Alignment.topCenter,
            child: _expanded
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(
                      FitFlexTokens.space12,
                      0,
                      FitFlexTokens.space12,
                      FitFlexTokens.space8,
                    ),
                    child: Column(
                      children: [
                        const Divider(
                            height: 1,
                            thickness: 1,
                            color: FitFlexTokens.cardBorder),
                        const SizedBox(height: FitFlexTokens.space8),
                        ...exercise.sets.asMap().entries.map((entry) {
                          final pct =
                              historySetCompletion(exercise, entry.value)
                                  .round();
                          return _SetRow(
                            index: entry.key,
                            actual: historySetActual(exercise, entry.value),
                            percent: pct,
                          );
                        }),
                      ],
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

class _CompletionBadge extends StatelessWidget {
  final int percent;
  const _CompletionBadge({required this.percent});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: FitFlexTokens.space8, vertical: FitFlexTokens.space4),
      decoration: BoxDecoration(
        color: FitFlexTokens.peachTint,
        borderRadius: BorderRadius.circular(FitFlexTokens.radiusSm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.verified_rounded,
              size: 14, color: FitFlexTokens.peachTextDeep),
          const SizedBox(width: FitFlexTokens.space4),
          Text(
            '$percent%',
            style: FitFlexTokens.overline
                .copyWith(color: FitFlexTokens.peachTextDeep),
          ),
        ],
      ),
    );
  }
}

class _SetRow extends StatelessWidget {
  final int index;
  final String actual;
  final int percent;
  const _SetRow(
      {required this.index, required this.actual, required this.percent});

  @override
  Widget build(BuildContext context) {
    final done = percent > 0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: FitFlexTokens.space4),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: done ? FitFlexTokens.peach : FitFlexTokens.neutralSurface,
            ),
            child: Icon(
              done ? Icons.check_rounded : Icons.remove_rounded,
              size: 14,
              color: done ? FitFlexTokens.ink : FitFlexTokens.neutralText,
            ),
          ),
          const SizedBox(width: FitFlexTokens.space8),
          SizedBox(
            width: 46,
            child: Text('Set ${index + 1}', style: FitFlexTokens.label),
          ),
          Expanded(
            child: Text(
              actual,
              style:
                  FitFlexTokens.label.copyWith(color: FitFlexTokens.inkSoft),
            ),
          ),
          Text(
            '$percent%',
            style: FitFlexTokens.label.copyWith(
              color: percent >= 100
                  ? FitFlexTokens.peachTextDeep
                  : FitFlexTokens.coralTextDeep,
            ),
          ),
        ],
      ),
    );
  }
}
