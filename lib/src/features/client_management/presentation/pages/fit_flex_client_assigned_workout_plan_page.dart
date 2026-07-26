import 'package:firebase_auth/firebase_auth.dart';
import 'package:fit_flex_club/src/core/common/services/service_locator.dart';
import 'package:fit_flex_club/src/core/common/theme/app_tokens.dart';
import 'package:fit_flex_club/src/core/common/widgets/fit_flex_header.dart';
import 'package:fit_flex_club/src/core/common/widgets/fit_flex_skeleton.dart';
import 'package:fit_flex_club/src/features/authentication/presentation/bloc/authentication_bloc.dart';
import 'package:fit_flex_club/src/features/syncmanager/domain/repositories/sync_manager_repository.dart';
import 'package:fit_flex_club/src/features/workout_management/presentation/widgets/workout_progress_header_widget.dart';
import 'package:fit_flex_club/src/features/client_management/presentation/pages/fit_flex_client_profile_page.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/day_model.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/exercise_model.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/week_model.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/workout_plan_model.dart';
import 'package:fit_flex_club/src/features/workout_management/presentation/bloc/workout_management_bloc.dart';
import 'package:fit_flex_club/src/features/workout_management/presentation/getexercises/getexercises_cubit.dart';
import 'package:fit_flex_club/src/features/workout_management/presentation/pages/fit_flex_club_create_workout_plan_page.dart';
import 'package:fit_flex_club/src/features/workout_management/presentation/widgets/workout_auto_scroll_tabs_widget.dart';
import 'package:fit_flex_club/src/features/workout_management/presentation/widgets/workout_auto_scrollweeks_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid_v4/uuid_v4.dart';

class FitFlexClientAssignedWorkoutPlanPage extends StatefulWidget {
  static const String route = "assigned-workout-plan";
  final WorkoutPlanModel? workoutPlanModel;
  const FitFlexClientAssignedWorkoutPlanPage({
    super.key,
    this.workoutPlanModel,
  });

  @override
  // ignore: library_private_types_in_public_api
  _FitFlexClientAssignedWorkoutPlanPageState createState() =>
      _FitFlexClientAssignedWorkoutPlanPageState();
}

class _FitFlexClientAssignedWorkoutPlanPageState
    extends State<FitFlexClientAssignedWorkoutPlanPage>
    with TickerProviderStateMixin {
  bool isProgramEdited = false;
  late ValueNotifier<WorkoutPlanModel?> _workoutPlanBp = ValueNotifier(
    null,
  );
  final ValueNotifier<List<DayModel>> _days = ValueNotifier([]);
  final ValueNotifier<List<WeekModel>> _weeks = ValueNotifier([]);
  final ValueNotifier<List<ExerciseModel>> _exercises = ValueNotifier([]);
  final ValueNotifier<DayModel?> _currentDay = ValueNotifier(null);
  final ValueNotifier<WeekModel?> _currentWeek = ValueNotifier(null);

  final TextEditingController workoutProgramNameController =
      TextEditingController();

  // Future _showExerciseSetSheet(
  //   BuildContext context, [
  //   ExerciseBpModel? exercise,
  //   ExerciseModel? editExercise,
  // ]) {
  //   // if (Platform.isIOS) {
  //   return PlatformDialog.showCustomDialog(
  //     barrierDismissible: false,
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

  void _createWorkOutBpObject() {
    final workoutPlanModel = widget.workoutPlanModel;
    if (workoutPlanModel == null) {
      final workoutPlanId = UUIDv4().toString();
      final weeks = List<WeekModel>.generate(
        5,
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
            name: '', weeks: weeks, uid: workoutPlanId, dietPlanBase64: null),
      );
    } else {
      _workoutPlanBp.value = workoutPlanModel;
      _weeks.value = workoutPlanModel.weeks;
    }
  }

  void _initialzeWorkoutPlan() {
    _weeks.value = _workoutPlanBp.value!.weeks;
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
        _workoutPlanBp.value = _workoutPlanBp.value?.copyWith(
          name: workoutProgramNameController.text,
        );
      },
    );
  }

  @override
  void initState() {
    super.initState();
    // Kick off both loads together. The plan fetch used to wait for the entire
    // exercise catalog to finish downloading first; they are independent, so
    // firing them in parallel removes that serial delay from the cold load.
    context.read<WorkoutManagementBloc>().add(
          GetWorkoutPlansForClientEvent(
            clientId: getIt<FirebaseAuth>().currentUser!.uid,
          ),
        );
    context.read<GetexercisesCubit>().getExercises();

    // context.read()
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (context.canPop()) context.pop();
      },
      child: SafeArea(
        bottom: true,
        top: false,
        child: Scaffold(
          backgroundColor: FitFlexTokens.canvas,
          resizeToAvoidBottomInset: true,
          floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
          body: Column(
            children: [
              FitFlexHeader(
                title: 'Workout plan',
                showBack: true,
                onBack: () => context.go(FitFlexClientProfilePage.route),
              ),
              Expanded(
                child: MultiBlocListener(
                  listeners: [
                    // Live sync: when the trainer edits/assigns/deletes this
                    // client's plan, the auth listener invalidates the cache and
                    // emits ListenEventComplete. Refetch in place so the open
                    // page updates without the user leaving and re-entering it.
                    BlocListener<AuthenticationBloc, AuthenticationState>(
                      listenWhen: (previous, current) =>
                          current is ListenEventComplete,
                      listener: (context, state) {
                        if (state is ListenEventComplete &&
                            _isAssignedPlanEvent(state.events)) {
                          final uid = getIt<FirebaseAuth>().currentUser?.uid;
                          if (uid != null) {
                            context.read<WorkoutManagementBloc>().add(
                                  GetWorkoutPlansForClientEvent(clientId: uid),
                                );
                          }
                        }
                      },
                    ),
                    BlocListener<WorkoutManagementBloc, WorkoutManagementState>(
                      listener: (context, state) {
                        if (state is GetWorkoutPlansForClientComplete) {
                          // The plan can legitimately be null (e.g. the trainer
                          // deleted it) — guard the unwrap so a delete-sync does
                          // not crash the page.
                          final plan = state.workoutPlan;
                          if (plan != null) {
                            _workoutPlanBp.value = plan;
                            _initialzeWorkoutPlan();
                          }
                        }
                    // if (state is UpdateWorkoutLoading) {
                    //   PlatformDialog.showLoadingDialog(
                    //     context: context,
                    //     message: "Processing your request...",
                    //   );
                    // }
                    // if (state is WorkoutManagementLoading) {
                    //   PlatformDialog.showLoadingDialog(
                    //     context: context,
                    //     message: "Processing your request...",
                    //   );
                    // }

                    // if (state is WorkoutManagementError) {
                    //   PlatformDialog.showAlertDialog(
                    //     context: context,
                    //     title: "Add Workout Plan",
                    //     message: state.failures.message ?? "Something Went Wrong!",
                    //     onConfirm: () => Navigator.pop(context),
                    //   );
                    // }

                    // if (state is CreateWorkoutComplete) {
                    //   PlatformDialog.showAlertDialog(
                    //     context: context,
                    //     title: "Add Workout Plan",
                    //     message: "Workout Plan Created Successfully!",
                    //     onConfirm: () {
                    //       context.go(FitFlexTrainerWorkoutPage.route);
                    //       context
                    //           .read<WorkoutManagementBloc>()
                    //           .add(GetWorkoutPlansEvent());
                    //     },
                    //   );
                    // }
                    // if (state is UpdateWorkoutComplete) {
                    //   PlatformDialog.showAlertDialog(
                    //     context: context,
                    //     title: "Add Workout Plan",
                    //     message: "Workout Plan updated Successfully!",
                    //     onConfirm: () {
                    //       context.go(FitFlexTrainerWorkoutPage.route);
                    //       context
                    //           .read<WorkoutManagementBloc>()
                    //           .add(GetWorkoutPlansEvent());
                    //     },
                    //   );
                    // }

                    // if (state is UpdateAssignedWorkoutComplete) {
                    //   PlatformDialog.showAlertDialog(
                    //     context: context,
                    //     title: "Add Workout Plan",
                    //     message: "Workout Plan updated Successfully!",
                    //     onConfirm: () {
                    //       context.go(
                    //         FitFlexTrainerClientDetailsPage.route,
                    //         extra: {
                    //           'client': widget.clientEntity,
                    //         },
                    //       );
                    //     },
                    //   );
                    // }
                      },
                    ),
                  ],
                  child: _buildContent(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  bool _isAssignedPlanEvent(ListenerEvents? event) {
    return event == ListenerEvents.assignWorkoutPlan ||
        event == ListenerEvents.updateAssignedWorkoutPlan ||
        event == ListenerEvents.deleteAssignedWorkoutPlan;
  }

  Widget _buildContent(BuildContext context) {
    return ValueListenableBuilder(
        valueListenable: _workoutPlanBp,
        builder: (context, workoutPlan, _) {
          if (workoutPlan != null) {
            return Column(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      // Momentum header — progress ring + week/day context
                      ListenableBuilder(
                        listenable: Listenable.merge([
                          _workoutPlanBp,
                          _weeks,
                          _currentWeek,
                          _currentDay,
                          _exercises,
                        ]),
                        builder: (context, _) {
                          final plan = _workoutPlanBp.value;
                          if (plan == null) return const SizedBox.shrink();
                          final allExercises = _weeks.value
                              .expand((w) => w.days.expand((d) => d.exercises))
                              .toList();
                          final today = _exercises.value;
                          return WorkoutProgressHeader(
                            planName: plan.name,
                            currentWeekNumber:
                                _currentWeek.value?.weekNumber ?? 1,
                            totalWeeks: _weeks.value.length,
                            currentDayNumber: _currentDay.value?.dayNumber ?? 1,
                            exercisesDoneToday:
                                today.where((e) => e.completed ?? false).length,
                            exercisesTotalToday: today.length,
                            overallCompleted: allExercises
                                .where((e) => e.completed ?? false)
                                .length,
                            overallTotal: allExercises.length,
                          );
                        },
                      ),

                      //
                      DietPlanWidget(
                        workoutPlanModel: _workoutPlanBp,
                        isAssignedWorkoutPage: true,
                        onPop: () => _initialzeWorkoutPlan(),
                        onEdit: () {},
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
                            onEditSets: (exercise) {
                              final existingWeeks = _weeks.value;
                              // _weeks.value = existingWeeks.map((w) {
                              //   return w.days.map((d) {
                              //     return d.exercises.map((e) {
                              //       if (e.id == exercise.id) {
                              //         return e.copyWith(
                              //           completed: exercise.completed,
                              //         );
                              //       }
                              //       return e;
                              //     }).toList();
                              //   }).toList();
                              // }).toList();

                              _weeks.value = existingWeeks.map(
                                (w) {
                                  return w.copyWith(
                                    days: w.days
                                        .map(
                                          (d) => d.copyWith(
                                            exercises: d.exercises.map((e) {
                                              if (e.id == exercise.id) {
                                                return e.copyWith(
                                                  completed: exercise.completed,
                                                );
                                              }
                                              return e;
                                            }).toList(),
                                          ),
                                        )
                                        .toList(),
                                  );
                                },
                              ).toList();
                              final existingExercises = _exercises.value;
                              _exercises.value = existingExercises.map(
                                (e) {
                                  if (e.id == exercise.id) {
                                    return e.copyWith(
                                      completed: exercise.completed,
                                    );
                                  }
                                  return e;
                                },
                              ).toList();
                            },
                            workoutPlan: _workoutPlanBp.value,
                            isClientSideView: true,
                            onDrag: (editExercise, edit, delete) => {},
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
                // Padding(
                //   padding: const EdgeInsets.all(10),
                //   child: PlatformButton().buildButton(
                //     context: context,
                //     type: ButtonType.primary,
                //     backgroundColor: FitFlexTokens.peachDeep,
                //     foregroundColor: FitFlexTokens.surface,
                //     textStyle: TextStyle(
                //       color: FitFlexTokens.surface,
                //       fontWeight: FontWeight.bold,
                //     ),
                //     text: "Submit",
                //     onPressed: () => _onSubmit(ConcludeEvent.submit),
                //   )!,
                // ),
              ],
            );
          } else {
            return const _AssignedPlanSkeleton();
          }
        });
  }
}

/// Content-shaped loading state for the assigned plan: a dark momentum-header
/// placeholder, week/day selectors, and a few exercise-card placeholders — so
/// the skeleton mirrors what actually renders.
class _AssignedPlanSkeleton extends StatelessWidget {
  const _AssignedPlanSkeleton();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Momentum header — dark ink card, plan-name line, ring + text lines.
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: FitFlexSkeleton(
            dark: true,
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: FitFlexTokens.ink,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SkeletonLine(width: 150, height: 16),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const SkeletonCircle(size: 60),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            SkeletonLine(width: 190, height: 13),
                            SizedBox(height: 10),
                            SkeletonLine(width: 140, height: 11),
                            SizedBox(height: 10),
                            SkeletonLine(width: 120, height: 11),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        FitFlexSkeleton(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Diet-plan card (title + trailing action).
              Container(
                margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: FitFlexTokens.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: FitFlexTokens.cardBorder),
                ),
                child: Row(
                  children: const [
                    Expanded(child: SkeletonLine(width: 160, height: 14)),
                    SizedBox(width: 12),
                    SkeletonBox(width: 40, height: 40, radius: 12),
                  ],
                ),
              ),
              // Week selector chips.
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
                child: Row(
                  children: List.generate(
                    5,
                    (i) => const Padding(
                      padding: EdgeInsets.only(right: 8),
                      child: SkeletonBox(width: 60, height: 36, radius: 12),
                    ),
                  ),
                ),
              ),
              // Day tabs (pill-shaped).
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
                child: Row(
                  children: List.generate(
                    4,
                    (i) => const Padding(
                      padding: EdgeInsets.only(right: 10),
                      child: SkeletonBox(width: 74, height: 40, radius: 20),
                    ),
                  ),
                ),
              ),
              // Exercise cards.
              ...List.generate(
                4,
                (i) => Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: FitFlexTokens.card,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: FitFlexTokens.cardBorder),
                    ),
                    child: Row(
                      children: [
                        const SkeletonBox(width: 48, height: 48, radius: 12),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              SkeletonLine(width: 150, height: 13),
                              SizedBox(height: 8),
                              SkeletonLine(width: 90, height: 11),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        const SkeletonBox(width: 40, height: 24, radius: 8),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
      ),
    );
  }
}
