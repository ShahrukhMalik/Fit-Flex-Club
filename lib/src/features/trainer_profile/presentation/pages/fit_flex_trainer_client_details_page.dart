import 'package:fit_flex_club/src/core/common/theme/app_tokens.dart';
import 'package:fit_flex_club/src/core/common/widgets/fit_flex_header.dart';
import 'dart:io';

import 'package:fit_flex_club/src/core/common/services/service_locator.dart';
import 'package:fit_flex_club/src/core/common/theme/basic_theme.dart';
import 'package:fit_flex_club/src/core/common/widgets/fit_flex_skeleton.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_dialog.dart';
import 'package:fit_flex_club/src/features/workout_management/domain/usecases/get_workout_plan_by_id_usecase.dart'
    as plan_by_id;
import 'package:fluttertoast/fluttertoast.dart';
import 'package:fit_flex_club/src/features/client_management/presentation/pages/fit_flex_client_profile_page.dart';
import 'package:fit_flex_club/src/features/client_profile/data/models/client_model.dart';
import 'package:fit_flex_club/src/features/client_profile/domain/entities/client_entity.dart';
import 'package:fit_flex_club/src/features/trainer_profile/presentation/bloc/trainer_profile_bloc.dart';
import 'package:fit_flex_club/src/features/trainer_profile/presentation/pages/fit_flex_trainer_history_page.dart';
import 'package:fit_flex_club/src/features/trainer_profile/presentation/pages/fit_flex_trainer_profile_page.dart';
import 'package:fit_flex_club/src/features/workout_history/presentation/bloc/workout_history_bloc.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/workout_plan_model.dart';
import 'package:fit_flex_club/src/features/workout_management/domain/entities/exercise_bp_entity.dart';
import 'package:fit_flex_club/src/features/workout_management/presentation/bloc/getworkoutplan/getworkoutplan_cubit.dart';
import 'package:fit_flex_club/src/features/workout_management/presentation/bloc/workout_management_bloc.dart';
import 'package:fit_flex_club/src/features/workout_management/presentation/getexercises/getexercises_cubit.dart';
import 'package:fit_flex_club/src/features/workout_management/presentation/pages/fit_flex_club_create_workout_plan_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid_v4/uuid_v4.dart';

class WorkoutPlanPickerWidget extends StatefulWidget {
  final ClientEntity entity;
  final List<ExerciseEntity> exercises;
  const WorkoutPlanPickerWidget(
      {super.key, required this.entity, required this.exercises});

  @override
  State<WorkoutPlanPickerWidget> createState() =>
      _WorkoutPlanPickerWidgetState();
}

class _WorkoutPlanPickerWidgetState extends State<WorkoutPlanPickerWidget> {
  // Plans in the list are shallow (no weeks) for list speed. They MUST be
  // hydrated before being assigned or edited, otherwise the client is given a
  // program with empty weeks/exercises (and every later edit shows no exercises).
  final ValueNotifier<bool> _hydrating = ValueNotifier(false);

  @override
  void dispose() {
    _hydrating.dispose();
    super.dispose();
  }

  Future<WorkoutPlanModel?> _hydratePlan(WorkoutPlanModel plan) async {
    if (plan.weeks.isNotEmpty) return plan;
    _hydrating.value = true;
    try {
      final result = await getIt<plan_by_id.GetWorkoutPlanByIdUsecase>()(
        plan_by_id.Params(planId: plan.uid),
      );
      return result?.fold((_) => null, (hydrated) => hydrated);
    } catch (_) {
      return null;
    } finally {
      if (mounted) _hydrating.value = false;
    }
  }

  Future<void> _onSelectPlan(WorkoutPlanModel program) async {
    final full = await _hydratePlan(program);
    if (!mounted) return;
    if (full == null) {
      Fluttertoast.showToast(
        msg: "Couldn't load this plan, please try again.",
      );
      return;
    }
    Navigator.pop(context, full);
  }

  Future<void> _onEditPlan(WorkoutPlanModel program) async {
    // Capture the router before popping so navigation is safe once this sheet
    // (and its context) is gone.
    final router = GoRouter.of(context);
    final full = await _hydratePlan(program);
    if (!mounted) return;
    if (full == null) {
      Fluttertoast.showToast(
        msg: "Couldn't load this plan, please try again.",
      );
      return;
    }
    Navigator.pop(context);
    router.push(
      '${FitFlexTrainerProfilePage.route}/${FitFlexTrainerClientDetailsPage.route}/${FitFlexClubCreateWorkoutPlanPage.route}',
      extra: {
        'updateData': true,
        "workoutPlan": full,
        "clientEntity": widget.entity,
        "exercises": widget.exercises
      },
    );
  }

  Widget _buildProgramItem(WorkoutPlanModel program) {
    return GestureDetector(
      onTap: () => _onSelectPlan(program),
      child: Container(
        margin: const EdgeInsets.only(bottom: FitFlexTokens.space12),
        padding: const EdgeInsets.all(FitFlexTokens.space12),
        decoration: BoxDecoration(
          color: FitFlexTokens.card,
          borderRadius: BorderRadius.circular(FitFlexTokens.radiusLg),
          border: Border.all(color: FitFlexTokens.cardBorder, width: 1),
        ),
        child: Row(
          children: [
            Container(
              width: FitFlexTokens.iconTile,
              height: FitFlexTokens.iconTile,
              decoration: BoxDecoration(
                color: FitFlexTokens.peachTint,
                borderRadius: BorderRadius.circular(FitFlexTokens.radiusMd),
              ),
              child: const Icon(
                Icons.fitness_center_rounded,
                color: FitFlexTokens.peachDeep,
                size: 24,
              ),
            ),
            const SizedBox(width: FitFlexTokens.space12),
            Expanded(
              child: Text(program.name, style: FitFlexTokens.bodyStrong),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              style: IconButton.styleFrom(
                backgroundColor: FitFlexTokens.peachTint,
                foregroundColor: FitFlexTokens.ink,
              ),
              onPressed: () => _onEditPlan(program),
              icon: const Icon(Icons.edit_outlined, size: 18),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: MediaQuery.removePadding(
        removeTop: true,
        context: context,
        child: SizedBox(
          height: 450,
          child: Material(
            color: Colors.transparent,
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: const BoxDecoration(
                color: FitFlexTokens.surface,
                borderRadius: BorderRadius.vertical(
                    top: Radius.circular(FitFlexTokens.radiusXl)),
              ),
              child: Stack(
                children: [
                  Column(
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      const SizedBox(height: FitFlexTokens.space12),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: FitFlexTokens.cardBorder,
                      borderRadius:
                          BorderRadius.circular(FitFlexTokens.radiusPill),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.all(FitFlexTokens.space16),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Select a workout plan',
                        style: FitFlexTokens.title,
                      ),
                    ),
                  ),
                  BlocBuilder<WorkoutManagementBloc, WorkoutManagementState>(
                    builder: (context, state) {
                      if (state is WorkoutManagementLoading) {
                        return const Flexible(
                          child: SkeletonList(itemCount: 6, trailing: true),
                        );
                      }
                      if (state is GetWorkoutPlansComplete) {
                        final workoutPlans = state.workoutPlans;
                        if (workoutPlans.isNotEmpty) {
                          return Expanded(
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 10),
                              child: ListView.builder(
                                physics: const BouncingScrollPhysics(),
                                itemCount: workoutPlans.length,
                                itemBuilder: (context, index) {
                                  return _buildProgramItem(
                                    workoutPlans[index],
                                  );
                                },
                              ),
                            ),
                          );
                        } else {
                          return Text('No workout plans found.');
                        }
                      }
                      return const Expanded(
                        child: SkeletonList(itemCount: 6, trailing: true),
                      );
                    },
                  )
                    ],
                  ),
                  ValueListenableBuilder<bool>(
                    valueListenable: _hydrating,
                    builder: (context, hydrating, _) {
                      if (!hydrating) return const SizedBox.shrink();
                      return const Positioned.fill(
                        child: ColoredBox(
                          color: Color(0x66000000),
                          child: Center(
                            child: CircularProgressIndicator(
                              color: FitFlexTokens.peachDeep,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class FitFlexTrainerClientDetailsPage extends StatefulWidget {
  final ClientEntity? client;
  static const route = 'trainer-client-details';
  const FitFlexTrainerClientDetailsPage({
    super.key,
    required this.client,
  });

  @override
  State<FitFlexTrainerClientDetailsPage> createState() =>
      _FitFlexTrainerClientDetailsPageState();
}

class _FitFlexTrainerClientDetailsPageState
    extends State<FitFlexTrainerClientDetailsPage> {
  ClientModel client = ClientModel();
  final ValueNotifier<bool> isUserActive = ValueNotifier<bool>(false);
  final ValueNotifier<bool> fetchClients = ValueNotifier<bool>(false);
  final ValueNotifier<List<ExerciseEntity>> exercises = ValueNotifier([]);
  // List<ExerciseEntity>? exercises;

  @override
  void initState() {
    super.initState();
    isUserActive.value = widget.client?.isUserActive ?? false;
    client = ClientModel.fromClientEntity(widget.client!);
    // context.read<WorkoutManagementBloc>().add(GetExercisesEvent());
    // context.read<WorkoutManagementBloc>().add(
    //       GetWorkoutPlansForClientEvent(
    //         clientId: widget.client.id!,
    //       ),
    //     );

    // context.read<GetexercisesCubit>().getExercises().then(
    //   (value) {
    context.read<GetworkoutplanCubit>().getWorkoutPlanForClient(
          widget.client!.id!,
        );
    //   },
    // );
  }

  void _toggleUserActiveStatus(bool isActive) {
    isUserActive.value = isActive;
  }

  Future<dynamic> _showExistingWorkoutPlans() async {
    if (Platform.isIOS) {
      return showCupertinoModalPopup(
        context: context,
        builder: (context) {
          return WorkoutPlanPickerWidget(
            entity: client,
            exercises: exercises.value,
          );
        },
      );
    } else {
      return showModalBottomSheet(
        context: context,
        builder: (context) {
          return WorkoutPlanPickerWidget(
            entity: client,
            exercises: exercises.value,
          );
        },
      );
    }
  }

  WorkoutPlanModel? _getWorkoutPlanToAssign({
    dynamic workoutPlan,
    String? clientId,
  }) {
    final oldWorkoutPlan = workoutPlan as WorkoutPlanModel?;

    if (oldWorkoutPlan == null) {
      return null; // Handle null case if needed.
    }

    if (clientId != null) {
      // Generate new IDs for the hierarchy
      final newWeeks = oldWorkoutPlan.weeks.map((oldWeek) {
        final newWeekId = UUIDv4().toString();

        final newDays = oldWeek.days.map((oldDay) {
          final newDayId = UUIDv4().toString();

          final newExercises = oldDay.exercises.map((oldExercise) {
            final newExerciseId = UUIDv4().toString();

            final newSets = oldExercise.sets.map((oldSet) {
              return oldSet.copyWith(
                id: UUIDv4().toString(),
                clientId: clientId,
              );
            }).toList();

            return oldExercise.copyWith(
              id: newExerciseId,
              sets: newSets,
              clientId: clientId,
            );
          }).toList();

          return oldDay.copyWith(
            id: newDayId,
            exercises: newExercises,
            clientId: clientId,
            weekId: newWeekId,
          );
        }).toList();

        return oldWeek.copyWith(
          id: newWeekId,
          days: newDays,
          clientId: clientId,
        );
      }).toList();

      final newWorkoutPlan = oldWorkoutPlan.copyWith(
        uid: UUIDv4().toString(),
        weeks: newWeeks,
        clientId: clientId,
      );
      return newWorkoutPlan;
    } else {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop && fetchClients.value) {
          context.read<TrainerProfileBloc>().add(
                TrainerProfileGetClientsEvent(),
              );
          print("Button Pressed: " '${DateTime.now().millisecondsSinceEpoch}');
        }
        if (context.canPop() && !didPop) context.pop();
      },
      child: Scaffold(
        body: Column(
          children: [
            FitFlexHeader(
              title: 'Client details',
              showBack: true,
              onBack: () {
                if (context.canPop()) context.pop();
                if (fetchClients.value) {
                  context.read<TrainerProfileBloc>().add(
                        TrainerProfileGetClientsEvent(),
                      );
                }
              },
            ),
            Expanded(
              child: ClientEntityCompactWidget(
          exercises: exercises,
          fetchClients: fetchClients,
          isUserActive: isUserActive,
          client: widget.client!,
          colorScheme: globalColorScheme,
          onUserActiveToggle: _toggleUserActiveStatus,
          onAddWorkoutPlan: (clientId) {
            context.read<WorkoutManagementBloc>().add(GetWorkoutPlansEvent());
            _showExistingWorkoutPlans().then(
              (value) {
                if (!context.mounted) return;
                if (value != null) {
                  final workoutToAssign = _getWorkoutPlanToAssign(
                    workoutPlan: value,
                    clientId: clientId,
                  );

                  if (workoutToAssign != null) {
                    context.read<WorkoutManagementBloc>().add(
                          AssignWorkoutPlanEvent(
                            workoutPlan: workoutToAssign,
                          ),
                        );
                  } else {
                    // Handle null case if needed.
                  }
                } else {
                  // Handle null case if needed.
                }
              },
            );
          },
        ),
            ),
          ],
        ),
      ),
    );
  }
}

class ClientEntityCompactWidget extends StatefulWidget {
  final ClientEntity client;
  final ColorScheme colorScheme;
  final ValueNotifier<bool> fetchClients;
  final ValueChanged<bool> onUserActiveToggle;
  final ValueNotifier<bool> isUserActive;
  final ValueNotifier<List<ExerciseEntity>> exercises;
  final Function(String) onAddWorkoutPlan;

  const ClientEntityCompactWidget({
    super.key,
    required this.client,
    required this.colorScheme,
    required this.onUserActiveToggle,
    required this.isUserActive,
    required this.onAddWorkoutPlan,
    required this.fetchClients,
    required this.exercises,
  });

  @override
  State<ClientEntityCompactWidget> createState() =>
      _ClientEntityCompactWidgetState();
}

class _ClientEntityCompactWidgetState extends State<ClientEntityCompactWidget> {
  List<ExerciseEntity>? exercises;
  Widget _buildDetailItem(String title, String? value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title.toUpperCase(), style: FitFlexTokens.overline),
        const SizedBox(height: FitFlexTokens.space4),
        Text(
          value ?? 'N/A',
          style: FitFlexTokens.label.copyWith(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<GetexercisesCubit, GetexercisesState>(
      listener: (context, state) {
        if (state is GetexercisesLoading) {
          PlatformDialog.showLoadingDialog(
            context: context,
            message: "Fetching Exercises...",
          );
        }

        if (state is GetExercisesComplete) {
          Navigator.of(context, rootNavigator: true)
              .pop(); // Dismiss loading dialog
          exercises = state.exercises;
          widget.exercises.value = state.exercises;
        }

        if (state is GetexercisesError) {
          Navigator.of(context, rootNavigator: true)
              .pop(); // Dismiss loading dialog
          PlatformDialog.showAlertDialog(
            context: context,
            title: "Error",
            message: state.failures.message ?? "Failed to fetch exercises",
          );
        }
      },
      child: BlocListener<WorkoutManagementBloc, WorkoutManagementState>(
        listener: (context, state) {
          if (state is AssigneWorkoutPlanLoading) {
            PlatformDialog.showLoadingDialog(
              context: context,
              message: "Processing your request...",
            );
          }

          if (state is WorkoutManagementError) {
            // Dismiss loading dialog - safe because operations are sequential
            // and this page only triggers assign/delete operations
            Navigator.of(context, rootNavigator: true).pop();
            PlatformDialog.showAlertDialog(
              context: context,
              title: "Client Details",
              message: state.failures.message ?? "Something Went Wrong!",
            );
          }

          if (state is DeleteWorkoutLoading) {
            PlatformDialog.showLoadingDialog(
              context: context,
              message: "Deleting the workout plan...",
            );
          }

          if (state is DeleteWorkoutComplete) {
            Navigator.of(context, rootNavigator: true)
                .pop(); // Dismiss loading dialog
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Workout plan deleted successfully!'),
                behavior: SnackBarBehavior.floating,
              ),
            );
            // Refresh data
            context.read<GetworkoutplanCubit>().getWorkoutPlanForClient(
                  widget.client.id!,
                );
            context.read<WorkoutManagementBloc>().add(GetWorkoutPlansEvent());
          }

          if (state is AssignWorkoutComplete) {
            Navigator.of(context, rootNavigator: true)
                .pop(); // Dismiss loading dialog
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Workout plan assigned successfully!'),
                behavior: SnackBarBehavior.floating,
              ),
            );
            // Refresh data
            context.read<GetworkoutplanCubit>().getWorkoutPlanForClient(
                  widget.client.id!,
                );
            context.read<WorkoutManagementBloc>().add(GetWorkoutPlansEvent());
          }
        },
        child: SingleChildScrollView(
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                padding: const EdgeInsets.all(FitFlexTokens.cardPadding),
                decoration: BoxDecoration(
                  color: FitFlexTokens.card,
                  borderRadius: BorderRadius.circular(FitFlexTokens.radiusLg),
                  border: Border.all(color: FitFlexTokens.cardBorder, width: 1),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header Section with Name and Active Status
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 26,
                          backgroundColor: FitFlexTokens.peachTint,
                          child: const Icon(
                            Icons.person_rounded,
                            color: FitFlexTokens.peachDeep,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: FitFlexTokens.space12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.client.username ?? 'Unknown User',
                                style: FitFlexTokens.title,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: FitFlexTokens.space8),
                              ValueListenableBuilder(
                                valueListenable: widget.isUserActive,
                                builder: (context, isUserActive, _) {
                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: FitFlexTokens.space8,
                                      vertical: FitFlexTokens.space4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isUserActive
                                          ? FitFlexTokens.peachTint
                                          : FitFlexTokens.errorTint,
                                      borderRadius: BorderRadius.circular(
                                          FitFlexTokens.radiusSm),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: 6,
                                          height: 6,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: isUserActive
                                                ? FitFlexTokens.peachDeep
                                                : FitFlexTokens.error,
                                          ),
                                        ),
                                        const SizedBox(
                                            width: FitFlexTokens.space4),
                                        Text(
                                          isUserActive ? 'Active' : 'Inactive',
                                          style: FitFlexTokens.overline.copyWith(
                                            color: isUserActive
                                                ? FitFlexTokens.peachTextDeep
                                                : FitFlexTokens.errorTextDeep,
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: FitFlexTokens.space16),
                    Container(height: 1, color: FitFlexTokens.cardBorder),
                    const SizedBox(height: FitFlexTokens.space16),
                    // Details Grid Section
                    Row(
                      children: [
                        Expanded(
                          child: _buildDetailItem('Email', widget.client.email),
                        ),
                        const SizedBox(width: FitFlexTokens.space16),
                        Expanded(
                          child: _buildDetailItem(
                            'Phone',
                            '${widget.client.phone?['countryCode']}'
                                '-'
                                '${widget.client.phone?['phoneNumber']}',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: FitFlexTokens.space16),
                    Row(
                      children: [
                        Expanded(
                          child: _buildDetailItem(
                              'Age', widget.client.age?.toString()),
                        ),
                        const SizedBox(width: FitFlexTokens.space16),
                        Expanded(
                          child:
                              _buildDetailItem('Gender', widget.client.gender),
                        ),
                      ],
                    ),
                    const SizedBox(height: FitFlexTokens.space16),
                    Row(
                      children: [
                        Expanded(
                          child: _buildDetailItem('Height',
                              '${widget.client.heightInFt ?? 'N/A'} ft'),
                        ),
                        const SizedBox(width: FitFlexTokens.space16),
                        Expanded(
                          child: _buildDetailItem('Weight',
                              '${widget.client.weightInKg ?? 'N/A'} kg'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // ValueListenableBuilder(
              //   valueListenable: clientValue,
              //   builder: (context, client, _) {
              //     if (client != null) {
              WeightTrackerScreen(
                initialClientWeight: widget.client.weightInKg.toString(),
                showAddButton: false,
                clientId: widget.client.id!,
                clientName: widget.client.username ?? '',
              ),
              //     } else {
              //       return Padding(
              //         padding: const EdgeInsets.all(20),
              //         child: PlatformLoader().buildLoader(
              //           type: LoaderType.shimmer,
              //           containerRadius: 30,
              //           height: 100,
              //         ),
              //       );
              //     }
              //   },
              // ),
              BlocConsumer<GetworkoutplanCubit, GetworkoutplanState>(
                listener: (context, state) {
                  if (state is GetworkoutplanComplete) {}

                  if (state is GetworkoutplanError) {
                    PlatformDialog.showAlertDialog(
                      context: context,
                      title: "Client Details",
                      message: state.failures.message ?? "Something Went Wrong",
                    );
                  }
                  // if (state is GetworkoutplanLoading) {
                  //   PlatformDialog.showLoadingDialog(
                  //     context: context,
                  //     message: "Fetching workout plan for client...",
                  //   );
                  // }
                },
                builder: (context, state) {
                  if (state is GetworkoutplanError) {
                    return Text(
                      state.failures.message ?? "Something went wrong!",
                    );
                  }
                  if (state is GetworkoutplanComplete) {
                    final workoutPlan = state.workoutPlan;
                    final hasPlan = workoutPlan != null;
                    return Container(
                      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                      padding: const EdgeInsets.all(FitFlexTokens.cardPadding),
                      decoration: BoxDecoration(
                        color: FitFlexTokens.card,
                        borderRadius:
                            BorderRadius.circular(FitFlexTokens.radiusLg),
                        border: Border.all(
                            color: FitFlexTokens.cardBorder, width: 1),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Assigned program',
                            style: FitFlexTokens.titleSm,
                          ),
                          const SizedBox(height: FitFlexTokens.space12),
                          Row(
                            children: [
                              Container(
                                width: FitFlexTokens.iconTile,
                                height: FitFlexTokens.iconTile,
                                decoration: BoxDecoration(
                                  color: hasPlan
                                      ? FitFlexTokens.peachTint
                                      : FitFlexTokens.neutralSurface,
                                  borderRadius: BorderRadius.circular(
                                      FitFlexTokens.radiusMd),
                                ),
                                child: Icon(
                                  Icons.assignment_rounded,
                                  color: hasPlan
                                      ? FitFlexTokens.peachDeep
                                      : FitFlexTokens.inkSoft,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: FitFlexTokens.space12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      workoutPlan?.name ?? 'No plan assigned',
                                      style: hasPlan
                                          ? FitFlexTokens.bodyStrong
                                          : FitFlexTokens.bodyStrong.copyWith(
                                              color: FitFlexTokens.inkSoft),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      hasPlan
                                          ? 'Active program'
                                          : 'Assign a program to get started',
                                      style: FitFlexTokens.caption,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: FitFlexTokens.space16),
                          if (!hasPlan)
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  widget.fetchClients.value = true;
                                  widget.onAddWorkoutPlan(widget.client.id!);
                                },
                                icon: const Icon(Icons.add_rounded, size: 18),
                                label: const Text('Assign program'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: FitFlexTokens.peach,
                                  foregroundColor: FitFlexTokens.ink,
                                  elevation: 0,
                                  padding: const EdgeInsets.symmetric(
                                      vertical: FitFlexTokens.space12),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                        FitFlexTokens.radiusMd),
                                  ),
                                  textStyle: FitFlexTokens.bodyStrong,
                                ),
                              ),
                            )
                          else
                            Row(
                              children: [
                                Expanded(
                                  child: BlocListener<GetexercisesCubit,
                                      GetexercisesState>(
                                    listener: (context, state) {
                                      // The shared loading dialog is dismissed by
                                      // the outer GetexercisesCubit listener — do
                                      // NOT pop here (that would pop this whole
                                      // page and leave the return callback running
                                      // on a deactivated context). Just open the
                                      // editor on top and refresh on return.
                                      if (state is GetExercisesComplete) {
                                        final result = context.push(
                                          '${FitFlexTrainerProfilePage.route}/${FitFlexTrainerClientDetailsPage.route}/${FitFlexClubCreateWorkoutPlanPage.route}',
                                          extra: {
                                            'updateData': true,
                                            "workoutPlan": workoutPlan,
                                            "clientEntity": widget.client,
                                            "exercises": exercises
                                          },
                                        );
                                        result.then(
                                          (value) {
                                            if (!context.mounted) return;
                                            context
                                                .read<GetworkoutplanCubit>()
                                                .getWorkoutPlanForClient(
                                                  widget.client.id!,
                                                );
                                          },
                                        );
                                      }
                                    },
                                    child: OutlinedButton.icon(
                                      onPressed: () {
                                        widget.fetchClients.value = true;
                                        context
                                            .read<GetexercisesCubit>()
                                            .getExercises();
                                      },
                                      icon: const Icon(Icons.edit_outlined,
                                          size: 18),
                                      label: const Text('Edit'),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor:
                                            FitFlexTokens.peachTextDeep,
                                        backgroundColor: FitFlexTokens.peachTint,
                                        side: const BorderSide(
                                            color:
                                                FitFlexTokens.peachTintBorder),
                                        padding: const EdgeInsets.symmetric(
                                            vertical: FitFlexTokens.space12),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                              FitFlexTokens.radiusMd),
                                        ),
                                        textStyle: FitFlexTokens.bodyStrong,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: FitFlexTokens.space12),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () {
                                      widget.fetchClients.value = true;
                                      context
                                          .read<WorkoutManagementBloc>()
                                          .add(
                                            DeleteAssignedWorkoutPlanEvent(
                                              workoutPlan: workoutPlan,
                                            ),
                                          );
                                    },
                                    icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        size: 18),
                                    label: const Text('Delete'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: FitFlexTokens.error,
                                      backgroundColor: FitFlexTokens.errorTint,
                                      side: BorderSide(
                                          color: FitFlexTokens.error
                                              .withValues(alpha: 0.2)),
                                      padding: const EdgeInsets.symmetric(
                                          vertical: FitFlexTokens.space12),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(
                                            FitFlexTokens.radiusMd),
                                      ),
                                      textStyle: FitFlexTokens.bodyStrong,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    );
                  }
                  return Padding(
                    padding: const EdgeInsets.all(10),
                    child: FitFlexSkeleton(
                      child: Container(
                        height: 200,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: FitFlexTokens.card,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: FitFlexTokens.cardBorder),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SkeletonLine(width: 160, height: 15),
                            const SizedBox(height: 14),
                            const SkeletonLine(
                                width: double.infinity, height: 11),
                            const SizedBox(height: 8),
                            const SkeletonLine(width: 220, height: 11),
                            const Spacer(),
                            Row(
                              children: const [
                                SkeletonBox(width: 96, height: 34, radius: 10),
                                SizedBox(width: 10),
                                SkeletonBox(width: 96, height: 34, radius: 10),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
              BlocListener<WorkoutHistoryBloc, WorkoutHistoryState>(
                listener: (context, state) {
                  if (state is GetWorkoutHistoryLoading) {
                    PlatformDialog.showLoadingDialog(
                      context: context,
                      message: "Fetching Workout History!....",
                    );
                  }

                  if (state is GetWorkoutHistoryComplete) {
                    context.pop();
                    context.push(
                      '${FitFlexTrainerProfilePage.route}/${FitFlexTrainerClientDetailsPage.route}/${FitFlexTrainerHistoryPage.route}',
                      extra: {
                        'histories': state.workoutHistory,
                        'client': widget.client,
                      },
                    );
                  }
                },
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  child: GestureDetector(
                    onTap: () {
                      context.read<WorkoutHistoryBloc>().add(
                            GetWorkoutHistoryEvent(cliendId: widget.client.id),
                          );
                    },
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: FitFlexTokens.card,
                        borderRadius:
                            BorderRadius.circular(FitFlexTokens.radiusLg),
                        border: Border.all(
                            color: FitFlexTokens.cardBorder, width: 1),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: FitFlexTokens.iconTile,
                            height: FitFlexTokens.iconTile,
                            decoration: BoxDecoration(
                              color: FitFlexTokens.peachTint,
                              borderRadius: BorderRadius.circular(
                                  FitFlexTokens.radiusMd),
                            ),
                            child: const Icon(Icons.history_rounded,
                                color: FitFlexTokens.peachDeep, size: 24),
                          ),
                          const SizedBox(width: FitFlexTokens.space12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Workout history',
                                    style: FitFlexTokens.bodyStrong),
                                SizedBox(height: 2),
                                Text('Review logged sessions',
                                    style: FitFlexTokens.caption),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right_rounded,
                              color: FitFlexTokens.inkSoft, size: 22),
                        ],
                      ),
                    ),
                  ),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}
