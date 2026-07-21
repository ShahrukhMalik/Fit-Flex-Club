import 'dart:math' as math;

import 'package:fit_flex_club/src/core/common/theme/workout_theme.dart';
import 'package:flutter/material.dart';

/// The "momentum" header for the client's assigned workout plan.
///
/// A dark ink band with a progress ring that answers, at a glance, the
/// questions a training app should lead with: how far through the plan am I,
/// where am I today, and how much is left.
class WorkoutProgressHeader extends StatelessWidget {
  final String planName;
  final int currentWeekNumber;
  final int totalWeeks;
  final int currentDayNumber;
  final int exercisesDoneToday;
  final int exercisesTotalToday;
  final int overallCompleted;
  final int overallTotal;

  const WorkoutProgressHeader({
    super.key,
    required this.planName,
    required this.currentWeekNumber,
    required this.totalWeeks,
    required this.currentDayNumber,
    required this.exercisesDoneToday,
    required this.exercisesTotalToday,
    required this.overallCompleted,
    required this.overallTotal,
  });

  @override
  Widget build(BuildContext context) {
    final fraction = overallTotal == 0 ? 0.0 : overallCompleted / overallTotal;
    final percent = (fraction * 100).round();
    final allDoneToday =
        exercisesTotalToday > 0 && exercisesDoneToday >= exercisesTotalToday;

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: FitFlexWorkoutTokens.ink,
        borderRadius: BorderRadius.circular(22),
        boxShadow: FitFlexWorkoutTokens.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (planName.isNotEmpty)
            Text(
              planName,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: FitFlexWorkoutTokens.peach,
              ),
            ),
          if (planName.isNotEmpty) const SizedBox(height: 14),
          Row(
            children: [
              _ProgressRing(fraction: fraction, percent: percent),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Week $currentWeekNumber of $totalWeeks · Day $currentDayNumber',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: FitFlexWorkoutTokens.onInk,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      exercisesTotalToday == 0
                          ? 'Rest day — nothing scheduled'
                          : allDoneToday
                              ? 'All $exercisesTotalToday exercises done today'
                              : '$exercisesDoneToday of $exercisesTotalToday exercises done today',
                      style: const TextStyle(
                        fontSize: 13,
                        color: FitFlexWorkoutTokens.onInkMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          allDoneToday
                              ? Icons.check_circle_rounded
                              : Icons.bolt_rounded,
                          size: 15,
                          color: FitFlexWorkoutTokens.peach,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          allDoneToday
                              ? 'Day complete — great work'
                              : 'Keep the momentum going',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: FitFlexWorkoutTokens.peach,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProgressRing extends StatelessWidget {
  final double fraction;
  final int percent;
  const _ProgressRing({required this.fraction, required this.percent});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 60,
      height: 60,
      child: CustomPaint(
        painter: _RingPainter(fraction),
        child: Center(
          child: Text(
            '$percent%',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: FitFlexWorkoutTokens.onInk,
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double fraction;
  _RingPainter(this.fraction);

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 6.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - stroke) / 2;

    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = const Color(0xFF4A4E5A);
    canvas.drawCircle(center, radius, track);

    if (fraction > 0) {
      final progress = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = FitFlexWorkoutTokens.peach;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * fraction.clamp(0.0, 1.0),
        false,
        progress,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      oldDelegate.fraction != fraction;
}
