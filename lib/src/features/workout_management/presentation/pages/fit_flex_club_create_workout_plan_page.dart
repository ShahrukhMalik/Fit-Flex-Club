import 'dart:async';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:fit_flex_club/src/core/common/services/service_locator.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_bottomsheet.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_dialog.dart';
import 'package:fit_flex_club/src/core/util/sharedpref/shared_prefs_util.dart';
import 'package:fit_flex_club/src/features/client_management/presentation/pages/fit_flex_client_assigned_workout_plan_page.dart';
import 'package:fit_flex_club/src/features/client_management/presentation/pages/fit_flex_client_profile_page.dart';
import 'package:fit_flex_club/src/features/client_profile/domain/entities/client_entity.dart';
import 'package:fit_flex_club/src/features/trainer_profile/presentation/pages/fit_flex_trainer_client_details_page.dart';
import 'package:fit_flex_club/src/features/trainer_profile/presentation/pages/fit_flex_trainer_profile_page.dart';
import 'package:fit_flex_club/src/features/trainer_profile/presentation/pages/fit_flex_trainer_workout_page.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/day_model.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/exercise_model.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/set_model.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/week_model.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/workout_plan_model.dart';
import 'package:fit_flex_club/src/features/workout_management/domain/entities/exercise_bp_entity.dart';
import 'package:fit_flex_club/src/features/workout_management/presentation/bloc/workout_management_bloc.dart';
import 'package:fit_flex_club/src/features/workout_management/presentation/pages/fit_flex_diet_plan_page.dart';
import 'package:fit_flex_club/src/features/workout_management/presentation/widgets/workout_add_exercise_bottom_sheet.dart';
import 'package:fit_flex_club/src/features/workout_management/presentation/widgets/workout_auto_scroll_tabs_widget.dart';
import 'package:fit_flex_club/src/features/workout_management/presentation/widgets/workout_auto_scrollweeks_widget.dart';
import 'package:fit_flex_club/src/features/workout_management/presentation/widgets/workout_exercise_picker_widget.dart';
import 'package:fit_flex_club/src/features/workout_management/presentation/widgets/workout_name_bottom_sheet_android.dart';
import 'package:fit_flex_club/src/features/workout_management/presentation/widgets/workout_name_bottom_sheet_ios_widget.dart';
import 'package:flutter/material.dart';

import 'dart:io';

import 'package:fit_flex_club/src/core/common/theme/basic_theme.dart';
import 'package:fit_flex_club/src/core/common/theme/workout_theme.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_appbar.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:go_router/go_router.dart';

import 'package:uuid_v4/uuid_v4.dart';

enum ConcludeEvent {
  submit,
  goback,
}

class FitFlexClubCreateWorkoutPlanPage extends StatefulWidget {
  static const String route = "create-workout-plan";
  final bool update;
  final WorkoutPlanModel? workoutPlanModel;
  final ClientEntity? clientEntity;
  final bool showDietPlan;
  final List<ExerciseEntity>? exercises;
  const FitFlexClubCreateWorkoutPlanPage({
    super.key,
    required this.update,
    this.workoutPlanModel,
    this.clientEntity,
    this.exercises,
    this.showDietPlan = false,
  });

  @override
  // ignore: library_private_types_in_public_api
  _FitFlexClubCreateWorkoutPlanPageState createState() =>
      _FitFlexClubCreateWorkoutPlanPageState();
}

class _FitFlexClubCreateWorkoutPlanPageState
    extends State<FitFlexClubCreateWorkoutPlanPage>
    with SingleTickerProviderStateMixin {
  ValueNotifier<bool> isProgramEdited = ValueNotifier(false);
  late ValueNotifier<WorkoutPlanModel> _workoutPlanBp = ValueNotifier(
    WorkoutPlanModel(name: "", weeks: [], uid: '', dietPlanBase64: null),
  );
  // final ValueNotifier<List<ExerciseEntity> ?> = ValueNotifier(null);
  final ValueNotifier<List<DayModel>> _days = ValueNotifier([]);
  final ValueNotifier<List<WeekModel>> _weeks = ValueNotifier([]);
  final ValueNotifier<List<ExerciseModel>> _exercises = ValueNotifier([]);
  final ValueNotifier<DayModel?> _currentDay = ValueNotifier(null);
  final ValueNotifier<WeekModel?> _currentWeek = ValueNotifier(null);
  List<ExerciseEntity>? exercises;

  final TextEditingController workoutProgramNameController =
      TextEditingController();

  void _show(BuildContext context) {
    if (Platform.isIOS) {
      showCupertinoModalPopup(
        barrierDismissible: false,
        context: context,
        builder: (BuildContext context) {
          return CupertinoWorkoutBottomSheet(
            controller: workoutProgramNameController,
          );
        },
      );
    } else {
      showModalBottomSheet(
        context: context,
        isDismissible: false, // Prevent dismissing by tapping outside
        builder: (BuildContext context) {
          return MaterialWorkoutBottomSheet(
            controller: workoutProgramNameController,
          );
        },
      );
    }
  }

  // Future _showExerciseSetSheet(
  //   BuildContext context, [
  //   ExerciseBpModel? exercise,
  //   ExerciseModel? editExercise,
  // ]) {
  //   // if (Platform.isIOS) {
  //   return PlatformDialog.showCustomDialog(
  //     barrierDismissible: false,
  //     onlyUseContent: true,
  //     actions: [],
  //     context: context,
  //     title: 'Workout Plan',
  //     content: AddExerciseBottomSheetWidget(
  //       editExercise: editExercise,
  //       dayId: _currentDay.value!.id,
  //       reps: exercise?.parameters?['reps'] ??
  //           editExercise?.parameters?['reps'] ??
  //           false,
  //       duration: exercise?.parameters?['duration'] ??
  //           editExercise?.parameters?['duration'] ??
  //           false,
  //       exercise: exercise,
  //       sets: exercise?.parameters?['sets'] ??
  //           editExercise?.parameters?['sets'] ??
  //           false,
  //       weight: exercise?.parameters?['weight'] ??
  //           editExercise?.parameters?['weight'] ??
  //           false,
  //     ),
  //   );
  // }

  void _updateDaysForCurrentWeek({
    required String weekId,
  }) {
    final getCurrentWeek = _weeks.value.firstWhere((week) => week.id == weekId);
    final getDaysforCurrentWeek = getCurrentWeek.days;
    _days.value = getDaysforCurrentWeek;
    _currentDay.value = _days.value.first;
  }

  void _updateExerciseListView({
    required String weekId,
    String? dayId,
  }) {
    final getCurrentWeek = _weeks.value.firstWhere((week) => week.id == weekId);
    final getCurrentDay = getCurrentWeek.days.firstWhere(
      (day) => dayId != null ? day.id == dayId : day.dayNumber == 1,
    );
    final getExercisesForCurrentDay = getCurrentDay.exercises;
    _exercises.value = getExercisesForCurrentDay
        .map(
          (e) => e,
        )
        .toList();
  }

  int selectedWeek = 0;
  late TabController _tabController;
  final int _currentTabIndex = 0;

  Future _showExerciseSheet(
    BuildContext context,
    List<ExerciseEntity> exercises,
  ) {
    if (Platform.isIOS) {
      return showCupertinoModalPopup(
        context: context,
        builder: (context) {
          return SafeArea(
            child: ExercisePickerBottomSheet(
              exercises: exercises,
            ),
          );
        },
      );
    } else {
      return showModalBottomSheet(
        context: context,
        builder: (context) {
          return SafeArea(
            child: ExercisePickerBottomSheet(
              exercises: exercises,
            ),
          );
        },
      );
    }
  }

  List<WeekModel> _copyExercisesFromFirstWeek(List<WeekModel> weeks) {
    if (weeks.isEmpty || weeks.first.days.isEmpty) {
      return weeks;
    }

    final firstWeek = weeks.first;

    // Copy exercises from the first week to all other weeks
    return weeks.map((week) {
      // Skip the first week as it is the source
      if (week == firstWeek) {
        return week;
      }

      // Update each day in the current week based on the first week's days
      final updatedDays = week.days.asMap().entries.map((entry) {
        final dayIndex = entry.key;
        final targetDay = entry.value;

        // Skip if the source week doesn't have a corresponding day
        if (dayIndex >= firstWeek.days.length) {
          return targetDay;
        }

        final sourceDay = firstWeek.days[dayIndex];

        // Create new exercises with unique IDs and sets
        final copiedExercises = sourceDay.exercises.map((exercise) {
          final newExerciseId = UUIDv4().toString();
          return ExerciseModel(
            id: newExerciseId,
            code: exercise.code,
            name: exercise.name,
            category: exercise.category,
            muscleGroup: exercise.muscleGroup,
            parameters: exercise.parameters,
            dayId: targetDay.id, // Assign to the target day
            exercise.sets.map((set) {
              print('--------------------------------------');
              print('In Minutes');
              print(set.targetTime?.inMinutes);
              print('In Seconds');
              print(set.targetTime?.inSeconds);
              return SetModel(
                id: UUIDv4().toString(),
                targetReps: set.targetReps,
                targetWeight: set.targetWeight,
                targetTime: set.targetTime,
                exerciseId: newExerciseId, // Link to the new exercise
              );
            }).toList(),
          );
        }).toList();

        // Return the updated day with new exercises
        return targetDay.copyWith(exercises: copiedExercises);
      }).toList();

      // Return the updated week with new days
      return week.copyWith(days: updatedDays);
    }).toList();
  }

  void _createWorkOutBpObject() {
    final workoutPlanModel = widget.workoutPlanModel;
    if (workoutPlanModel == null) {
      final workoutPlanId = UUIDv4().toString();
      final weeks = List<WeekModel>.generate(
        4,
        (index) {
          final weekId = UUIDv4().toString();
          final days = List<DayModel>.generate(
            5,
            (dayIndex) {
              return DayModel(
                weekId: weekId,
                dayNumber: dayIndex + 1,
                exercises: [],
                id: UUIDv4().toString(),
              );
            },
          );
          return WeekModel(
            workoutPlanId: workoutPlanId,
            weekNumber: index + 1,
            days: days,
            id: weekId,
          );
        },
      );
      _weeks.value = weeks;
      _workoutPlanBp = ValueNotifier(
        WorkoutPlanModel(
          name: '',
          weeks: weeks,
          uid: workoutPlanId,
          dietPlanBase64: workoutPlanModel?.dietPlanBase64,
        ),
      );
    } else {
      _workoutPlanBp.value = workoutPlanModel;
      _weeks.value = workoutPlanModel.weeks;
    }

    _currentWeek.value = _weeks.value.firstWhere(
      (element) => element.weekNumber == 1,
    );
    _currentDay.value = _currentWeek.value?.days.firstWhere(
      (element) => element.dayNumber == 1,
    );
    _days.value = _currentWeek.value!.days;
    _exercises.value = _weeks.value
        .firstWhere(
          (element) => element.weekNumber == 1,
        )
        .days
        .firstWhere(
          (element) => element.dayNumber == 1,
        )
        .exercises;
    _tabController = TabController(length: 6, vsync: this);
    workoutProgramNameController.addListener(
      () {
        _workoutPlanBp.value = _workoutPlanBp.value.copyWith(
          name: workoutProgramNameController.text,
        );
      },
    );
  }

  @override
  void initState() {
    super.initState();

    exercises = widget.exercises;

    WidgetsBinding.instance.addPostFrameCallback(
      (timeStamp) {
        if (!widget.update) {
          PlatformDialog.showCustomDialog(
            barrierDismissible: false,
            actions: [],
            context: context,
            title: 'Workout Plan',
            content: Platform.isIOS
                ? CupertinoWorkoutBottomSheet(
                    controller: workoutProgramNameController,
                  )
                : MaterialWorkoutBottomSheet(
                    controller: workoutProgramNameController,
                  ),
          );
        }
      },
    );
    _createWorkOutBpObject();
    // _showAddNameDialog();

    // WidgetsBinding.instance.addPostFrameCallback(
    //   (timeStamp) {
    //     if (!widget.update) _show(context);
    //   },
    // );

    // _exercises.addListener(
    //   () {
    //     isProgramEdited = true;
    //   },
    // );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _updateExercises(
    ExerciseModel exercise, [
    bool edit = false,
    bool delete = false,
  ]) async {
    final day = _currentDay.value!;

    final week = _weeks.value.firstWhere(
      (element) => element.id == day.weekId,
    );

    final deletedExeciseList = day.exercises
        .where(
          (element) => element.id != exercise.id,
        )
        .toList();

    final newExerciseList = day.exercises.map(
      (e) {
        if (e.id == exercise.id) {
          return e.copyWith(sets: exercise.sets);
        } else {
          return e;
        }
      },
    ).toList();

    if (!edit) newExerciseList.add(exercise);

    final updatedDay = day.copyWith(
      exercises: delete ? deletedExeciseList : newExerciseList,
    );

    _currentDay.value = updatedDay;

    final updatedWeeksList = _weeks.value.map(
      (weekElement) {
        if (weekElement.id == week.id) {
          return week.copyWith(
            days: week.days.map(
              (dayElement) {
                if (dayElement.id == updatedDay.id) {
                  return updatedDay;
                }
                return dayElement;
              },
            ).toList(),
          );
        }
        return weekElement;
      },
    ).toList();
    _weeks.value = updatedWeeksList;
    await Future.delayed(Duration(seconds: 0));
    _updateExerciseListView(
      weekId: week.id,
      dayId: day.id,
    );
    _workoutPlanBp.value = _workoutPlanBp.value.copyWith(weeks: _weeks.value);
    if (widget.update ||
        widget.clientEntity != null ||
        widget.workoutPlanModel != null) {
      isProgramEdited.value = true;
    }
  }

  bool _isFirstWeekValid(List<WeekModel> weeks) {
    if (weeks.isEmpty) {
      return false; // No weeks available.
    }

    final firstWeek = weeks.first;

    for (final day in firstWeek.days) {
      if (day.exercises.isEmpty) {
        return false; // Found a day in the first week with no exercises.
      }
    }
    return true; // All days in the first week have at least one exercise.
  }

  bool _areAllDaysPopulatedWithExercises(List<WeekModel> weeks) {
    for (final week in weeks) {
      for (final day in week.days) {
        if (day.exercises.isEmpty) {
          return false; // Found a day with no exercises.
        }
      }
    }
    return true; // All days have at least one exercise.
  }

  void _onSubmit(ConcludeEvent event) {
    final bool isFirstWeekIsComplete = _isFirstWeekValid(_weeks.value);

    if (isFirstWeekIsComplete) {
      final bool isProgramReady =
          _areAllDaysPopulatedWithExercises(_weeks.value);

      if (isProgramReady) {
        if (widget.update) {
          if (isProgramEdited.value) {
            if (widget.clientEntity == null) {
              context.read<WorkoutManagementBloc>().add(
                    UpdateWorkoutPlanEvent(
                      workoutPlan: _workoutPlanBp.value,
                    ),
                  );
            } else {
              context.read<WorkoutManagementBloc>().add(
                    UpdateAssignedPlanEvent(
                      workoutPlan: _workoutPlanBp.value,
                    ),
                  );
            }
          } else {
            PlatformDialog.showAlertDialog(
              context: context,
              title: "Add Workout Plan",
              message: "You haven't updated a program, you wish to cancel?",
              cancelText: 'No',
              confirmText: 'Yes',
              onConfirm: () {
                if (widget.clientEntity == null) {
                  context.pop();
                } else {
                  context.pop();
                }
              },
            );
          }
        } else {
          _workoutPlanBp.value =
              _workoutPlanBp.value.copyWith(weeks: _weeks.value);
          context.read<WorkoutManagementBloc>().add(
                CreateWorkoutPlanEvent(
                  workoutPlan: _workoutPlanBp.value,
                ),
              );
        }
      } else {
        PlatformDialog.showAlertDialog(
          context: context,
          title: "Add Workout Plan",
          message:
              "You haven't added exercises for all the weeks, would you like to continue with 1st week program for all other weeks. If you cancel your progress will be lost",
          cancelText: 'Cancel',
          onCancel: () {
            context.pop();
            context.read<WorkoutManagementBloc>().add(GetWorkoutPlansEvent());
          },
          confirmText: 'Continue',
          onConfirm: () {
            final updatedWeeks = _copyExercisesFromFirstWeek(_weeks.value);
            _weeks.value = updatedWeeks;
            _workoutPlanBp.value =
                _workoutPlanBp.value.copyWith(weeks: _weeks.value);
            if (widget.update) {
              if (isProgramEdited.value) {
                context.read<WorkoutManagementBloc>().add(
                      UpdateWorkoutPlanEvent(
                        workoutPlan: _workoutPlanBp.value,
                      ),
                    );
              } else {
                PlatformDialog.showAlertDialog(
                  context: context,
                  title: "Add Workout Plan",
                  message: "You haven't updated a program, you wish to cancel?",
                  cancelText: 'No',
                  confirmText: 'Yes',
                  onConfirm: () {
                    context.pop();
                  },
                );
              }
            } else {
              _workoutPlanBp.value =
                  _workoutPlanBp.value.copyWith(weeks: _weeks.value);
              context.read<WorkoutManagementBloc>().add(
                    CreateWorkoutPlanEvent(
                      workoutPlan: _workoutPlanBp.value,
                    ),
                  );
            }
          },
        );
      }
    } else {
      PlatformDialog.showAlertDialog(
        context: context,
        title: "Add Workout Plan",
        message: event == ConcludeEvent.submit
            ? "You haven't completed setting up your workout program, want to exit?"
            : "You haven't completed setting up your workout program, if you continue your progress will be lost.",
        cancelText: event == ConcludeEvent.submit ? 'No' : 'Cancel',
        onCancel: () {
          context.pop();
        },
        confirmText: event == ConcludeEvent.submit ? 'Yes' : 'Continue',
        onConfirm: () {
          context.pop();
          if (context.canPop()) context.pop();
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = globalColorScheme;

    return PopScope(
      // canPop: false,
      // onPopInvokedWithResult: (didPop, result) {
      //   context.pop();
      // },
      child: SafeArea(
        bottom: true,
        top: false,
        child: Scaffold(
          backgroundColor: FitFlexWorkoutTokens.canvas,
          resizeToAvoidBottomInset: true,
          floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
          floatingActionButton: FloatingActionButton(
            heroTag: 'addWorkout',
            splashColor: globalColorScheme.tertiary,
            backgroundColor: FitFlexWorkoutTokens.peach,
            onPressed: () async {
              if (exercises == null || (exercises?.isEmpty ?? true)) {
                context.read<WorkoutManagementBloc>().add(GetExercisesEvent());
              } else {
                final result = await _showExerciseSheet(context, exercises!);
                if (result != null) {
                  // ignore: use_build_context_synchronously
                  if (result != null) {
                    final exercise = result;
                    // ignore: use_build_context_synchronously
                    context.push<ExerciseModel>(
                        '${FitFlexTrainerWorkoutPage.route}/${FitFlexClubCreateWorkoutPlanPage.route}/${FitFlexAddExercisePage.route}',
                        extra: {
                          'dayId': _currentDay.value!.id,
                          'reps': exercise?.parameters?['reps'] ?? false,
                          'duration':
                              exercise?.parameters?['duration'] ?? false,
                          'exercise': exercise,
                          'sets': exercise?.parameters?['sets'] ?? false,
                          'weight': exercise?.parameters?['weight'] ?? false,
                        }).then(
                      (value) async {
                        if (value != null) {
                          await _updateExercises(
                            value,
                          );
                        }
                      },
                    );
                    // _showExerciseSetSheet(context, result).then(
                    //   (value) async {
                    //     await _updateExercises(
                    //       value,
                    //     );
                    //   },
                    // );
                  }
                }
              }
            },
            child: Icon(
              Icons.add,
              color: FitFlexWorkoutTokens.ink,
            ),
          ),
          appBar: PlatformAppbar.basicAppBar(
            title: "Workout Plan",
            context: context,
            backgroundColor: colorScheme.onPrimaryContainer,
            onLeadingPressed: () => _onSubmit(ConcludeEvent.goback),
          ),
          body: BlocListener<WorkoutManagementBloc, WorkoutManagementState>(
            listener: (context, state) {
              if (state is UpdateWorkoutLoading) {
                PlatformDialog.showLoadingDialog(
                  context: context,
                  message: "Processing your request...",
                );
              }
              if (state is WorkoutManagementLoading) {
                PlatformDialog.showLoadingDialog(
                  context: context,
                  message: "Processing your request...",
                );
              }

              if (state is WorkoutManagementError) {
                Navigator.of(context, rootNavigator: true)
                    .pop(); // Dismiss loading dialog
                PlatformDialog.showAlertDialog(
                  context: context,
                  title: "Add Workout Plan",
                  message: state.failures.message ?? "Something Went Wrong!",
                );
              }

              if (state is CreateWorkoutComplete) {
                Navigator.of(context, rootNavigator: true)
                    .pop(); // Dismiss loading dialog
                PlatformDialog.showAlertDialog(
                  context: context,
                  title: "Add Workout Plan",
                  message: "Workout Plan Created Successfully!",
                  onConfirm: () {
                    // Dispatch the refresh BEFORE popping: after context.pop()
                    // this element is deactivated and context.read() no longer
                    // reliably reaches the bloc, leaving the list stale until
                    // an app restart.
                    context
                        .read<WorkoutManagementBloc>()
                        .add(GetWorkoutPlansEvent());
                    context.pop();
                  },
                );
              }
              if (state is UpdateWorkoutComplete) {
                Navigator.of(context, rootNavigator: true)
                    .pop(); // Dismiss loading dialog
                PlatformDialog.showAlertDialog(
                  context: context,
                  title: "Add Workout Plan",
                  message: "Workout Plan updated Successfully!",
                  onConfirm: () {
                    // Dispatch the refresh BEFORE popping so the event reaches
                    // the bloc on a live context; otherwise the trainer's
                    // workouts list stays stale until an app restart.
                    context
                        .read<WorkoutManagementBloc>()
                        .add(GetWorkoutPlansEvent());
                    context.pop();
                  },
                );
              }

              if (state is UpdateAssignedWorkoutComplete) {
                Navigator.of(context, rootNavigator: true)
                    .pop(); // Dismiss loading dialog
                PlatformDialog.showAlertDialog(
                  context: context,
                  title: "Add Workout Plan",
                  message: "Workout Plan updated Successfully!",
                  onConfirm: () {
                    context.pop(true);
                  },
                );
              }
            },
            child: _buildContent(context, isProgramEdited),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(
      BuildContext context, ValueNotifier<bool> isProgramEdited) {
    return Column(
      children: [
        Expanded(
          child: Column(
            children: [
              // Workout Program Header
              ValueListenableBuilder(
                valueListenable: _workoutPlanBp,
                builder: (context, workoutPlan, _) {
                  if (workoutPlan.name.isEmpty) return const SizedBox();
                  return Container(
                    margin: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: FitFlexWorkoutTokens.ink,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: FitFlexWorkoutTokens.softShadow,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: FitFlexWorkoutTokens.peach,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.assignment_rounded,
                            color: FitFlexWorkoutTokens.ink,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                workoutPlan.name,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600,
                                  color: FitFlexWorkoutTokens.peach,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                widget.update
                                    ? 'Editing plan'
                                    : 'Building plan',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: FitFlexWorkoutTokens.onInkMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),

              //
              if (widget.showDietPlan)
                DietPlanWidget(
                  workoutPlanModel: _workoutPlanBp,
                  isAssignedWorkoutPage: false,
                  onPop: () => _createWorkOutBpObject(),
                  onEdit: () {
                    isProgramEdited.value = true;
                  },
                ),
              // Week Selector
              AutoScrollWeeksWidget(
                weeks: _weeks,
                currentWeek: _currentWeek,
                updateDays: _updateDaysForCurrentWeek,
                updateExercises: _updateExerciseListView,
              ),

              // Day Tabs
              ValueListenableBuilder(
                valueListenable: _days,
                builder: (context, days, _) {
                  return AutoScrollTabsWidget(
                    onDrag: (editExercise, edit, delete) => {
                      if (delete)
                        _updateExercises(editExercise, edit, delete)
                      else
                        context.push<ExerciseModel>(
                            '${FitFlexTrainerWorkoutPage.route}/${FitFlexClubCreateWorkoutPlanPage.route}/${FitFlexAddExercisePage.route}',
                            extra: {
                              'dayId': _currentDay.value!.id,
                              'reps': editExercise.parameters?['reps'] ?? false,
                              'duration':
                                  editExercise.parameters?['duration'] ?? false,
                              'editExercise': editExercise,
                              'sets': editExercise.parameters?['sets'] ?? false,
                              'weight':
                                  editExercise.parameters?['weight'] ?? false,
                            }).then(
                          (value) async {
                            if (value != null) {
                              await _updateExercises(value, true);
                            }
                          },
                        )

                      // _showExerciseSetSheet(context, null, editExercise).then(
                      //   (value) {
                      //     if (value != null) {
                      //       _updateExercises(value, edit, delete);
                      //     }
                      //   },
                      // )
                    },
                    key: UniqueKey(),
                    currentDay: _currentDay,
                    currentWeek: _currentWeek,
                    days: _days,
                    exercises: _exercises,
                    weeks: _weeks,
                    onDayTap: (index) {
                      _updateDaysForCurrentWeek(
                        weekId: _currentWeek.value!.id,
                      );
                      _updateExerciseListView(
                        weekId: _currentWeek.value!.id,
                        dayId: _days.value[index].id,
                      );
                      _currentDay.value = _days.value[index];
                    },
                  );
                },
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => _onSubmit(ConcludeEvent.submit),
              style: ElevatedButton.styleFrom(
                backgroundColor: FitFlexWorkoutTokens.peach,
                foregroundColor: FitFlexWorkoutTokens.ink,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Text(
                widget.update ? "Save plan" : "Create plan",
                style: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class DietPlanWidget extends StatefulWidget {
  final ValueNotifier<WorkoutPlanModel?> workoutPlanModel;
  final VoidCallback onPop;
  final bool isAssignedWorkoutPage;
  final VoidCallback onEdit;
  const DietPlanWidget({
    super.key,
    required this.workoutPlanModel,
    this.isAssignedWorkoutPage = false,
    required this.onPop,
    required this.onEdit,
  });

  @override
  State<DietPlanWidget> createState() => _DietPlanWidgetState();
}

class _DietPlanWidgetState extends State<DietPlanWidget> {
  final ValueNotifier<WorkoutPlanModel?> _workout = ValueNotifier(null);
  @override
  void initState() {
    super.initState();
    _workout.value = widget.workoutPlanModel.value;
  }

  Future<String?> _pickAndConvertPdfToBase64() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (result != null) {
        File file = File(result.files.single.path!);
        List<int> fileBytes = await file.readAsBytes();
        String base64String = base64Encode(fileBytes);
        return base64String;
      } else {
        // User canceled the picker
        return null;
      }
    } catch (e) {
      print("Error picking file: $e");
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isTrainer =
        getIt<SharedPrefsUtil>().getAuthEntity()?.isTrainer ?? false;
    return ValueListenableBuilder(
      valueListenable: _workout,
      builder: (context, workOutPlan, _) {
        if (isTrainer) {
          return Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: FitFlexWorkoutTokens.card,
              border: Border.all(
                width: 1,
                color: FitFlexWorkoutTokens.cardBorder,
              ),
            ),
            margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    isTrainer ? "Diet Plan" : 'Checkout Your Diet Plan',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: FitFlexWorkoutTokens.ink,
                    ),
                  ),
                ),
                Row(
                  children: [
                    if (workOutPlan?.dietPlanBase64 != null) ...[
                      IconButton(
                        style: IconButton.styleFrom(
                          backgroundColor: FitFlexWorkoutTokens.peachTint,
                          foregroundColor: FitFlexWorkoutTokens.ink,
                        ),
                        onPressed: () {
                          PlatformBottomSheet.show(
                            context,
                            onUpload: () async {
                              final dietPlanBase64 =
                                  await _pickAndConvertPdfToBase64();
                              if (dietPlanBase64 != null) {
                                widget.workoutPlanModel.value = widget
                                    .workoutPlanModel.value!
                                    .copyWith(dietPlanBase64: dietPlanBase64);
                                _workout.value = _workout.value!
                                    .copyWith(dietPlanBase64: dietPlanBase64);
                                widget.onEdit();
                                context.pop();
                                Fluttertoast.showToast(
                                  msg:
                                      "Diet plan is added, kindly submit to save the changes.",
                                  backgroundColor: globalColorScheme.secondary,
                                  textColor:
                                      globalColorScheme.onPrimaryContainer,
                                  fontSize: 18,
                                  gravity: ToastGravity.TOP,
                                );
                              } else {
                                Fluttertoast.showToast(
                                  msg: "File type is not supported",
                                  backgroundColor: globalColorScheme.secondary,
                                  textColor:
                                      globalColorScheme.onPrimaryContainer,
                                  fontSize: 18,
                                  gravity: ToastGravity.TOP,
                                );
                              }
                            },
                            onDelete: () {
                              widget.workoutPlanModel.value =
                                  widget.workoutPlanModel.value!.copyWith(
                                dietPlanBase64: null,
                              );
                              context.pop();
                              widget.onEdit();
                              Fluttertoast.showToast(
                                msg:
                                    "Diet plan is deleted, kindly submit to save the changes.",
                                backgroundColor: globalColorScheme.secondary,
                                textColor: globalColorScheme.onPrimaryContainer,
                                fontSize: 18,
                                gravity: ToastGravity.TOP,
                              );
                            },
                          );
                        },
                        icon: Icon(
                          Icons.edit,
                        ),
                      ),
                      IconButton(
                        style: IconButton.styleFrom(
                            backgroundColor: FitFlexWorkoutTokens.peachTint,
                            foregroundColor: FitFlexWorkoutTokens.ink),
                        onPressed: () async {
                          final dietPlan = _workout.value?.dietPlanBase64;
                          if (dietPlan != null) {
                            await context.push(
                              '${FitFlexTrainerProfilePage.route}/${FitFlexTrainerClientDetailsPage.route}/${FitFlexClubCreateWorkoutPlanPage.route}/${FitFlexDietPlanPage.route}',
                              extra: {
                                'dietPlan': dietPlan,
                              },
                            ).then(
                              (value) {
                                widget.onPop();
                              },
                            );
                          } else {
                            Fluttertoast.showToast(
                              msg: 'No diet plan available',
                              backgroundColor: globalColorScheme.secondary,
                              textColor: globalColorScheme.onPrimaryContainer,
                              fontSize: 18,
                              gravity: ToastGravity.TOP,
                            );
                          }
                        },
                        icon: Icon(
                          Icons.arrow_forward_ios,
                        ),
                      ),
                    ] else
                      IconButton(
                        style: IconButton.styleFrom(
                          backgroundColor: FitFlexWorkoutTokens.peachTint,
                          foregroundColor: FitFlexWorkoutTokens.ink,
                        ),
                        onPressed: () async {
                          final dietPlanBase64 =
                              await _pickAndConvertPdfToBase64();
                          if (dietPlanBase64 != null) {
                            widget.workoutPlanModel.value = widget
                                .workoutPlanModel.value!
                                .copyWith(dietPlanBase64: dietPlanBase64);
                            _workout.value = _workout.value!
                                .copyWith(dietPlanBase64: dietPlanBase64);
                            widget.onEdit();
                          } else {
                            Fluttertoast.showToast(
                              msg: "File type is not supported",
                              backgroundColor: globalColorScheme.secondary,
                              textColor: globalColorScheme.onPrimaryContainer,
                              fontSize: 18,
                              gravity: ToastGravity.TOP,
                            );
                          }
                        },
                        icon: Icon(
                          Icons.add,
                        ),
                      )
                  ],
                )
              ],
            ),
          );
        } else {
          if (workOutPlan?.dietPlanBase64 != null) {
            return Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: FitFlexWorkoutTokens.card,
                border: Border.all(
                  width: 1,
                  color: FitFlexWorkoutTokens.cardBorder,
                ),
              ),
              margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Checkout Your Diet Plan',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: FitFlexWorkoutTokens.ink,
                      ),
                    ),
                  ),
                  IconButton(
                    style: IconButton.styleFrom(
                      backgroundColor: FitFlexWorkoutTokens.peachTint,
                      foregroundColor: FitFlexWorkoutTokens.ink,
                    ),
                    onPressed: () {
                      final dietPlan = workOutPlan?.dietPlanBase64;
                      if (dietPlan != null) {
                        context.go(
                          '${FitFlexClientProfilePage.route}/${FitFlexClientAssignedWorkoutPlanPage.route}/${FitFlexDietPlanPage.route}',
                          extra: {
                            'dietPlan': dietPlan,
                          },
                        );
                      } else {
                        Fluttertoast.showToast(
                          msg: 'No diet plan available',
                          backgroundColor: globalColorScheme.secondary,
                          textColor: globalColorScheme.onPrimaryContainer,
                          fontSize: 18,
                          gravity: ToastGravity.TOP,
                        );
                      }
                    },
                    icon: Icon(
                      Icons.arrow_forward_ios,
                    ),
                  )
                ],
              ),
            );
          } else {
            return SizedBox.shrink();
          }
        }
      },
    );
  }
}
