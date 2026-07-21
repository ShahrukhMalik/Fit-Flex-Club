import 'package:fit_flex_club/src/core/common/theme/workout_theme.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/exercise_model.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/set_model.dart';
import 'package:flutter/material.dart';

class ExerciseTileWidget extends StatelessWidget {
  final bool isClientSideView;
  final ExerciseModel exercise;
  final int index;

  const ExerciseTileWidget({
    super.key,
    required this.exercise,
    required this.index,
    required this.isClientSideView,
  });

  bool get _showReps => exercise.parameters?['reps'] == true;
  bool get _showWeight => exercise.parameters?['weight'] == true;
  bool get _showTime => exercise.parameters?['duration'] == true;

  bool get _isCompleted => (exercise.completed ?? false) && isClientSideView;

  /// A compact "8–10" style rep summary from the target reps across sets.
  String? _repSummary() {
    if (!_showReps) return null;
    final reps = exercise.sets
        .map((s) => s.targetReps)
        .whereType<int>()
        .where((r) => r > 0)
        .toList();
    if (reps.isEmpty) return null;
    final min = reps.reduce((a, b) => a < b ? a : b);
    final max = reps.reduce((a, b) => a > b ? a : b);
    return min == max ? '$min' : '$min–$max';
  }

  String? _weightSummary() {
    if (!_showWeight) return null;
    final weights = exercise.sets
        .map((s) => s.targetWeight)
        .whereType<double>()
        .where((w) => w > 0)
        .toList();
    if (weights.isEmpty) return null;
    final max = weights.reduce((a, b) => a > b ? a : b);
    final asInt = max == max.roundToDouble();
    return '${asInt ? max.toInt().toString() : max.toStringAsFixed(1)}kg';
  }

  String? _durationSummary() {
    if (!_showTime) return null;
    final durs = exercise.sets
        .map((s) => s.targetTime)
        .whereType<Duration>()
        .where((d) => d.inSeconds > 0)
        .toList();
    if (durs.isEmpty) return null;
    final longest = durs.reduce((a, b) => a > b ? a : b);
    if (longest.inMinutes >= 1) return '${longest.inMinutes} min';
    return '${longest.inSeconds}s';
  }

  /// For a completed exercise, summarise what was actually logged.
  String _loggedSummary() {
    final sets = exercise.sets;
    final logged = sets.firstWhere(
      (s) => (s.actualReps ?? 0) > 0 || (s.actualWeight ?? 0) > 0,
      orElse: () => sets.isNotEmpty ? sets.first : const SetModel(id: '', exerciseId: ''),
    );
    final parts = <String>[];
    if (_showReps || (logged.actualReps ?? 0) > 0) {
      parts.add('${sets.length} × ${logged.actualReps ?? logged.targetReps ?? 0}');
    } else if (_showTime) {
      parts.add('${sets.length} sets');
    } else {
      parts.add('${sets.length} sets');
    }
    return '${parts.join(' ')} logged';
  }

  @override
  Widget build(BuildContext context) {
    final completed = _isCompleted;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: completed ? FitFlexWorkoutTokens.peachTint : FitFlexWorkoutTokens.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: completed
              ? FitFlexWorkoutTokens.peachTintBorder
              : FitFlexWorkoutTokens.cardBorder,
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _LeadingTile(completed: completed),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        exercise.name ?? '',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: FitFlexWorkoutTokens.ink,
                          decoration:
                              completed ? TextDecoration.lineThrough : null,
                          decorationColor: FitFlexWorkoutTokens.inkSoft,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _TrailingTag(
                      completed: completed,
                      category: exercise.category,
                    ),
                  ],
                ),
                if ((exercise.muscleGroup ?? '').isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    exercise.muscleGroup!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: FitFlexWorkoutTokens.peachTextSoft,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                completed ? _buildLoggedRow() : _buildTargetRow(),
              ],
            ),
          ),
          if (!completed && isClientSideView) ...[
            const SizedBox(width: 4),
            const Icon(
              Icons.chevron_right,
              color: FitFlexWorkoutTokens.peachTextSoft,
              size: 22,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTargetRow() {
    final chips = <Widget>[
      _MetaChip(icon: Icons.layers_outlined, label: '${exercise.sets.length} sets'),
      if (_repSummary() != null)
        _MetaChip(icon: Icons.repeat_rounded, label: _repSummary()!),
      if (_durationSummary() != null)
        _MetaChip(icon: Icons.timer_outlined, label: _durationSummary()!),
      if (_weightSummary() != null)
        _MetaChip(icon: Icons.fitness_center_rounded, label: _weightSummary()!),
    ];
    return Wrap(spacing: 14, runSpacing: 6, children: chips);
  }

  Widget _buildLoggedRow() {
    return Row(
      children: [
        Text(
          _loggedSummary(),
          style: const TextStyle(
            fontSize: 13,
            color: FitFlexWorkoutTokens.peachTextDeep,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _LeadingTile extends StatelessWidget {
  final bool completed;
  const _LeadingTile({required this.completed});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: completed
            ? FitFlexWorkoutTokens.peach
            : FitFlexWorkoutTokens.peachTint,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        completed ? Icons.check_rounded : Icons.fitness_center_rounded,
        color:
            completed ? FitFlexWorkoutTokens.ink : FitFlexWorkoutTokens.peachDeep,
        size: 24,
      ),
    );
  }
}

class _TrailingTag extends StatelessWidget {
  final bool completed;
  final String? category;
  const _TrailingTag({required this.completed, this.category});

  @override
  Widget build(BuildContext context) {
    if (completed) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: FitFlexWorkoutTokens.peach,
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Text(
          'Done',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: FitFlexWorkoutTokens.peachTextDeep,
          ),
        ),
      );
    }
    if (category == null || category!.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: FitFlexWorkoutTokens.coralTint,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        category!,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: FitFlexWorkoutTokens.coralTextDeep,
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _MetaChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: FitFlexWorkoutTokens.inkSoft),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: FitFlexWorkoutTokens.inkSoft,
          ),
        ),
      ],
    );
  }
}
