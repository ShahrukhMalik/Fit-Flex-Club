import 'package:fit_flex_club/src/core/common/theme/workout_theme.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/week_model.dart';
import 'package:flutter/material.dart';

class WeekTile extends StatelessWidget {
  final ValueNotifier<WeekModel?> currentWeek;
  final Function(int) onWeekTap;
  final int weekNumber;
  final WeekModel? week;

  const WeekTile({
    super.key,
    required this.weekNumber,
    required this.currentWeek,
    required this.onWeekTap,
    this.week,
  });

  bool get _isCompleted {
    final w = week;
    if (w == null) return false;
    final exercises = w.days.expand((d) => d.exercises).toList();
    if (exercises.isEmpty) return false;
    return exercises.every((e) => e.completed ?? false);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: currentWeek,
      builder: (context, current, _) {
        final isCurrent = current?.weekNumber == weekNumber;
        final completed = _isCompleted;

        final Color bg;
        final Color labelColor;
        final Color numberColor;
        Border? border;

        if (isCurrent) {
          bg = FitFlexWorkoutTokens.ink;
          labelColor = FitFlexWorkoutTokens.peach;
          numberColor = FitFlexWorkoutTokens.onInk;
        } else if (completed) {
          bg = FitFlexWorkoutTokens.peach;
          labelColor = FitFlexWorkoutTokens.peachTextDeep;
          numberColor = FitFlexWorkoutTokens.ink;
        } else {
          bg = FitFlexWorkoutTokens.card;
          labelColor = FitFlexWorkoutTokens.peachTextSoft;
          numberColor = FitFlexWorkoutTokens.inkSoft;
          border = Border.all(color: FitFlexWorkoutTokens.cardBorder, width: 1);
        }

        return GestureDetector(
          onTap: () => onWeekTap(weekNumber - 1),
          child: Container(
            width: 60,
            margin: const EdgeInsets.symmetric(horizontal: 5),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(16),
              border: border,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Wk',
                  style: TextStyle(
                    fontSize: 11,
                    color: labelColor,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$weekNumber',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: numberColor,
                  ),
                ),
                const SizedBox(height: 4),
                Icon(
                  completed && !isCurrent
                      ? Icons.check_circle_rounded
                      : (isCurrent
                          ? Icons.bolt_rounded
                          : Icons.circle_outlined),
                  size: 15,
                  color: isCurrent
                      ? FitFlexWorkoutTokens.peach
                      : (completed
                          ? FitFlexWorkoutTokens.ink
                          : FitFlexWorkoutTokens.peachTintBorder),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
