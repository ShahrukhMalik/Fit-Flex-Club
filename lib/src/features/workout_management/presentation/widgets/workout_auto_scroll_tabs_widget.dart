import 'package:fit_flex_club/src/core/common/theme/basic_theme.dart';
import 'package:fit_flex_club/src/core/common/theme/workout_theme.dart';
import 'package:fit_flex_club/src/features/client_management/presentation/pages/fit_flex_client_assigned_workout_plan_page.dart';
import 'package:fit_flex_club/src/features/client_management/presentation/pages/fit_flex_client_profile_page.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/day_model.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/exercise_model.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/week_model.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/workout_plan_model.dart';
import 'package:fit_flex_club/src/features/workout_management/presentation/widgets/workout_exercise_tile_widget.dart';
import 'package:fit_flex_club/src/features/workout_tracking/presentation/pages/fit_flex_workout_tracker_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:go_router/go_router.dart';

class AutoScrollTabsWidget extends StatefulWidget {
  final bool isClientSideView;
  final ValueNotifier<List<DayModel>> days;
  final ValueNotifier<List<WeekModel>> weeks;
  final ValueNotifier<List<ExerciseModel>> exercises;
  final ValueNotifier<DayModel?> currentDay;
  final ValueNotifier<WeekModel?> currentWeek;
  final Function(int) onDayTap;
  final Function(ExerciseModel editExercise, bool edit, bool delete) onDrag;
  final Function(ExerciseModel completedExercise)? onEditSets;

  final WorkoutPlanModel? workoutPlan;

  const AutoScrollTabsWidget({
    super.key,
    required this.days,
    required this.weeks,
    required this.exercises,
    required this.currentDay,
    required this.currentWeek,
    required this.onDayTap,
    this.onEditSets,
    required this.onDrag,
    this.workoutPlan,
    this.isClientSideView = false,
  });

  @override
  _AutoScrollTabsWidgetState createState() => _AutoScrollTabsWidgetState();
}

class _AutoScrollTabsWidgetState extends State<AutoScrollTabsWidget> {
  final ScrollController horizontalScrollController = ScrollController();
  final GlobalKey tabsRowWidthKey = GlobalKey();
  List<GlobalKey> tabKeys = [];

  @override
  void initState() {
    super.initState();
    tabKeys = List.generate(widget.days.value.length, (index) => GlobalKey());
  }

  void scrollToTab(int index) {
    final RenderBox? renderBox =
        tabsRowWidthKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return;

    final viewportWidth = renderBox.constraints.maxWidth;
    final tabWidth = tabKeys[index].currentContext?.size?.width ?? 0.0;

    double scrollOffset =
        (index * tabWidth) - (viewportWidth / 2) + (tabWidth / 2);

    scrollOffset = scrollOffset.clamp(
      0.0,
      horizontalScrollController.position.maxScrollExtent,
    );

    horizontalScrollController.animateTo(
      scrollOffset,
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Builder(builder: (context) {
        return Column(
          children: [
            SizedBox(
              key: tabsRowWidthKey,
              height: 44,
              child: ListView.builder(
                controller: horizontalScrollController,
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                itemCount: tabKeys.length,
                itemBuilder: (context, index) {
                  return GestureDetector(
                    key: tabKeys[index],
                    onTap: () {
                      scrollToTab(index);
                      widget.onDayTap(index);
                    },
                    child: ValueListenableBuilder(
                      valueListenable: widget.currentDay,
                      builder: (context, currentDay, _) {
                        final isSelected = currentDay?.dayNumber == (index + 1);
                        final days = widget.days.value;
                        final day = index < days.length ? days[index] : null;
                        final dayCompleted = day != null &&
                            day.exercises.isNotEmpty &&
                            day.exercises.every((e) => e.completed ?? false);
                        return Container(
                          alignment: Alignment.center,
                          padding:
                              const EdgeInsets.symmetric(horizontal: 16),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(22),
                            color: isSelected
                                ? FitFlexWorkoutTokens.ink
                                : FitFlexWorkoutTokens.card,
                            border: Border.all(
                              width: 1,
                              color: isSelected
                                  ? FitFlexWorkoutTokens.ink
                                  : FitFlexWorkoutTokens.cardBorder,
                            ),
                          ),
                          margin: const EdgeInsets.symmetric(horizontal: 5),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (dayCompleted && !isSelected) ...[
                                const Icon(
                                  Icons.check_circle_rounded,
                                  size: 15,
                                  color: FitFlexWorkoutTokens.peachDeep,
                                ),
                                const SizedBox(width: 5),
                              ],
                              Text(
                                'Day ${index + 1}',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: isSelected
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: isSelected
                                      ? FitFlexWorkoutTokens.onInk
                                      : FitFlexWorkoutTokens.inkSoft,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: ValueListenableBuilder(
                  valueListenable: widget.exercises,
                  builder: (context, exercises, _) {
                    if (exercises.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                color: FitFlexWorkoutTokens.peachTint,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                widget.isClientSideView
                                    ? Icons.self_improvement_rounded
                                    : Icons.add_circle_outline_rounded,
                                size: 32,
                                color: FitFlexWorkoutTokens.peachDeep,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              widget.isClientSideView
                                  ? 'Rest day'
                                  : 'No exercises yet',
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                                color: FitFlexWorkoutTokens.ink,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              widget.isClientSideView
                                  ? 'No exercises scheduled for this day.'
                                  : 'Add exercises to build this day.',
                              style: const TextStyle(
                                fontSize: 13,
                                color: FitFlexWorkoutTokens.inkSoft,
                              ),
                            ),
                          ],
                        ),
                      );
                    } else {
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: ListView.builder(
                          itemCount: exercises.length,
                          itemBuilder: (context, index) {
                            if (!widget.isClientSideView) {
                              return Slidable(
                                key: UniqueKey(),
                                startActionPane: ActionPane(
                                  extentRatio: 0.25,
                                  motion: const ScrollMotion(),
                                  children: [
                                    SlidableAction(
                                      padding: EdgeInsets.zero,
                                      onPressed: (context) => widget.onDrag(
                                          exercises[index], true, false),
                                      backgroundColor: Colors.transparent,
                                      foregroundColor:
                                          globalColorScheme.onPrimaryContainer,
                                      icon: Icons.edit_note,
                                    ),
                                    SlidableAction(
                                      padding: EdgeInsets.zero,
                                      onPressed: (context) => widget.onDrag(
                                          exercises[index], false, true),
                                      backgroundColor: Colors.transparent,
                                      foregroundColor:
                                          globalColorScheme.onErrorContainer,
                                      icon: Icons.delete,
                                    ),
                                  ],
                                ),
                                child: ExerciseTileWidget(
                                  isClientSideView: widget.isClientSideView,
                                  index: index,
                                  exercise: exercises[index],
                                ),
                              );
                            } else {
                              return GestureDetector(
                                onTap: () async {
                                  if (exercises[index].completed ?? false) {
                                  } else {
                                    final result = await context.push(
                                      '${FitFlexClientProfilePage.route}/${FitFlexClientAssignedWorkoutPlanPage.route}/${FitFlexWorkoutTrackerPage.route}',
                                      extra: {
                                        'exercise': exercises[index],
                                        'workoutPlan': widget.workoutPlan,
                                        'week': widget.currentWeek.value,
                                        'day': widget.currentDay.value,
                                      },
                                    );

                                    if (result != null &&
                                        widget.isClientSideView) {
                                      widget
                                          .onEditSets!(result as ExerciseModel);
                                      // print(result.toString());
                                    }
                                  }
                                },
                                child: ExerciseTileWidget(
                                  isClientSideView: widget.isClientSideView,
                                  index: index,
                                  exercise: exercises[index],
                                ),
                              );
                            }
                          },
                        ),
                      );
                    }
                  },
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}
