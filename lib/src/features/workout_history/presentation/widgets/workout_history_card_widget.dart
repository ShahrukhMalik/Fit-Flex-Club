import 'package:fit_flex_club/src/core/common/theme/app_tokens.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/exercise_model.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/set_model.dart';
import 'package:flutter/material.dart';

/// A single logged exercise in the workout-history view.
///
/// Shared by the client and trainer history screens so both stay identical and
/// consistent with the exercise/plan card language (token scales + type roles).
class WorkoutHistoryCard extends StatelessWidget {
  final ExerciseModel exercise;

  const WorkoutHistoryCard({super.key, required this.exercise});

  bool _tracks(String key) => exercise.parameters?[key] == true;

  String _numStr(num? v) {
    if (v == null) return '0';
    return v == v.roundToDouble() ? v.toInt().toString() : v.toString();
  }

  double _setCompletion(SetModel set) {
    final ratios = <double>[];
    if (_tracks('reps') && (set.targetReps ?? 0) > 0) {
      ratios.add((set.actualReps ?? 0) / set.targetReps!);
    }
    if (_tracks('weight') && (set.targetWeight ?? 0) > 0) {
      ratios.add((set.actualWeight ?? 0) / set.targetWeight!);
    }
    if (_tracks('duration') && (set.targetTime?.inSeconds ?? 0) > 0) {
      ratios.add((set.actualTime?.inSeconds ?? 0) / set.targetTime!.inSeconds);
    }
    if (ratios.isEmpty) return 0;
    final avg = ratios.reduce((a, b) => a + b) / ratios.length * 100;
    return avg.clamp(0, 100).toDouble();
  }

  String _setActual(SetModel set) {
    if (_tracks('weight') && _tracks('reps')) {
      return '${_numStr(set.actualWeight)}kg × ${set.actualReps ?? 0}';
    }
    if (_tracks('reps')) return '${set.actualReps ?? 0} reps';
    if (_tracks('duration')) {
      return '${(set.actualTime ?? Duration.zero).inMinutes} min';
    }
    if (_tracks('weight')) return '${_numStr(set.actualWeight)}kg';
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final sets = exercise.sets;
    final overall = sets.isEmpty
        ? 0.0
        : sets.map(_setCompletion).reduce((a, b) => a + b) / sets.length;
    final isDurationOnly =
        _tracks('duration') && !_tracks('weight') && !_tracks('reps');

    return Container(
      margin: const EdgeInsets.only(bottom: FitFlexTokens.space12),
      padding: const EdgeInsets.all(FitFlexTokens.cardPadding),
      decoration: BoxDecoration(
        color: FitFlexTokens.card,
        borderRadius: BorderRadius.circular(FitFlexTokens.radiusLg),
        border: Border.all(color: FitFlexTokens.cardBorder, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: FitFlexTokens.iconTile,
                height: FitFlexTokens.iconTile,
                decoration: BoxDecoration(
                  color: FitFlexTokens.peachTint,
                  borderRadius: BorderRadius.circular(FitFlexTokens.radiusMd),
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
                    Text(exercise.name ?? '', style: FitFlexTokens.bodyStrong),
                    if ((exercise.muscleGroup ?? '').isNotEmpty)
                      Text(exercise.muscleGroup!, style: FitFlexTokens.caption),
                  ],
                ),
              ),
              _CompletionBadge(percent: overall.round()),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: FitFlexTokens.space12),
            child: Divider(
                height: 1, thickness: 1, color: FitFlexTokens.cardBorder),
          ),
          ...sets.asMap().entries.map((entry) {
            final pct = _setCompletion(entry.value).round();
            return _SetRow(index: entry.key, actual: _setActual(entry.value), percent: pct);
          }),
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
