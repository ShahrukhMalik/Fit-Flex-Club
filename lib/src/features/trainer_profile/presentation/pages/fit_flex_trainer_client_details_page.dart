import 'package:fit_flex_club/src/core/common/theme/app_tokens.dart';
import 'package:fit_flex_club/src/core/common/widgets/fit_flex_header.dart';
import 'dart:io';

import 'package:fit_flex_club/src/core/common/theme/basic_theme.dart';
import 'package:fit_flex_club/src/core/common/widgets/fit_flex_skeleton.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_button.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_dialog.dart';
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
  Widget _buildProgramItem(WorkoutPlanModel program) {
    return GestureDetector(
      onTap: () {
        Navigator.pop(context, program);
      },
      child: Card(
        elevation: 1, // Subtle shadow for a cleaner look
        margin: const EdgeInsets.only(bottom: 12),
        color: FitFlexTokens.peachSoft, // Surface color for a professional look
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16), // Slightly rounded corners
          side: BorderSide(
            color: FitFlexTokens.outline,
          ), // Soft border
        ),
        child: Padding(
          padding: const EdgeInsets.all(10.0),
          child: Row(
            crossAxisAlignment:
                CrossAxisAlignment.center, // Center align elements
            children: [
              // Leading Icon
              CircleAvatar(
                radius: 20,
                backgroundColor:
                    FitFlexTokens.peachDeep, // Subtle background
                child: Icon(
                  Icons.fitness_center,
                  color: FitFlexTokens.ink, // Contrasting icon color
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),

              // Program name and actions
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Program Name

                    // Program Status
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: FitFlexTokens.peach,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              program.name,
                              style: TextStyle(
                                color: FitFlexTokens.ink,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                        // Edit Button
                        Row(
                          children: [
                            IconButton(
                              onPressed: () {
                                // Handle edit action
                                context.pop();
                                context.push(
                                  '${FitFlexTrainerProfilePage.route}/${FitFlexTrainerClientDetailsPage.route}/${FitFlexClubCreateWorkoutPlanPage.route}',
                                  extra: {
                                    'updateData': true,
                                    "workoutPlan": program,
                                    "clientEntity": widget.entity,
                                    "exercises": widget.exercises
                                  },
                                );
                              },
                              icon: Icon(
                                Icons.edit,
                                color: FitFlexTokens.coralDeep, // Primary color for edit
                                size: 20,
                              ),
                            ),
                          ],
                        ),
                        // const Spacer(), // Push the delete button to the right
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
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
            child: Container(
              color: FitFlexTokens.surface,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    margin: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: FitFlexTokens.surface,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'Select Workout Plan',
                      style: TextStyle(
                        color: FitFlexTokens.ink,
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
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
              SizedBox(
                height: MediaQuery.of(context).size.height * 0.35,
                child: Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: const BorderSide(
                      color: FitFlexTokens.cardBorder,
                    ),
                  ),
                  color: FitFlexTokens.card,
                  margin: EdgeInsets.all(10),
                  elevation: 0,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16.0, vertical: 12.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header Section with Name and Active Status
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 24,
                                  backgroundColor: FitFlexTokens.peachTint,
                                  child: const Icon(
                                    Icons.person_rounded,
                                    color: FitFlexTokens.peachDeep,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      widget.client.username ?? 'Unknown User',
                                      style: FitFlexTokens.title,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: FitFlexTokens.space4),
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
                                                isUserActive
                                                    ? 'Active'
                                                    : 'Inactive',
                                                style:
                                                    FitFlexTokens.overline.copyWith(
                                                  color: isUserActive
                                                      ? FitFlexTokens
                                                          .peachTextDeep
                                                      : FitFlexTokens
                                                          .errorTextDeep,
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                        const Divider(height: 20, color: Colors.grey),
                        // Details Grid Section

                        Expanded(
                          child: Column(
                            children: [
                              Expanded(
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: _buildDetailItem(
                                        'Email',
                                        widget.client.email,
                                      ),
                                    ),
                                    SizedBox(
                                      width: 10,
                                    ),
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
                              ),
                              Expanded(
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: _buildDetailItem(
                                          'Age', widget.client.age?.toString()),
                                    ),
                                    SizedBox(
                                      width: 10,
                                    ),
                                    Expanded(
                                      child: _buildDetailItem(
                                          'Gender', widget.client.gender),
                                    ),
                                  ],
                                ),
                              ),
                              Expanded(
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: _buildDetailItem('Height',
                                          '${widget.client.heightInFt ?? 'N/A'} ${'ft' ?? ''}'),
                                    ),
                                    SizedBox(
                                      width: 10,
                                    ),
                                    Expanded(
                                      child: _buildDetailItem('Weight',
                                          '${widget.client.weightInKg ?? 'N/A'} ${'kg' ?? ''}'),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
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
                    return Card(
                      elevation: 0,
                      margin: const EdgeInsets.all(10),
                      color: FitFlexTokens.card,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: const BorderSide(
                          color: FitFlexTokens.cardBorder,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(10.0),
                        child: Column(
                          children: [
                            const Padding(
                              padding: EdgeInsets.all(FitFlexTokens.space8),
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  'Current assigned program',
                                  style: FitFlexTokens.titleSm,
                                ),
                              ),
                            ),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment
                                  .center, // Center align elements
                              children: [
                                // Leading Icon
                                CircleAvatar(
                                  radius: 20,
                                  backgroundColor: FitFlexTokens.peachDeep, // Subtle background
                                  child: Icon(
                                    Icons.fitness_center,
                                    color: FitFlexTokens.ink, // Contrasting icon color
                                    size: 24,
                                  ),
                                ),
                                const SizedBox(width: 16),

                                // Program name and actions
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 12,
                                                vertical: 6,
                                              ),
                                              decoration: BoxDecoration(
                                                color:
                                                    FitFlexTokens.peach,
                                                borderRadius:
                                                    BorderRadius.circular(20),
                                              ),
                                              child: Text(
                                                workoutPlan?.name ??
                                                    "Not Assigned",
                                                style: TextStyle(
                                                  color: workoutPlan == null
                                                      ? FitFlexTokens.coral
                                                      : FitFlexTokens.ink,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                            ),
                                          ),
                                          // Edit Button
                                          if (workoutPlan == null)
                                            IconButton(
                                              onPressed: () {
                                                widget.fetchClients.value =
                                                    true;
                                                widget.onAddWorkoutPlan(
                                                    widget.client.id!);
                                              },
                                              icon: Icon(
                                                Icons.add,
                                              ),
                                            )
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            if (workoutPlan != null)
                              Row(
                                children: [
                                  Expanded(
                                    child: BlocListener<GetexercisesCubit,
                                        GetexercisesState>(
                                      listener: (context, state) {
                                        if (state is GetexercisesLoading) {
                                          // showLoadingDialog(context);
                                          // PlatformDialog.showLoadingDialog(
                                          //   context: context,
                                          //   message: "Fetching exercises...",
                                          // );
                                        }

                                        if (state is GetexercisesError) {
                                          // showErrorDialog(context);
                                        }
                                        if (state is GetExercisesComplete) {
                                          if (context.canPop()) context.pop();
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
                                              context
                                                  .read<GetworkoutplanCubit>()
                                                  .getWorkoutPlanForClient(
                                                    widget.client.id!,
                                                  );
                                            },
                                          );
                                          // if (result == true) {
                                          //   //TODO
                                          //   context
                                          //       .read<GetworkoutplanCubit>()
                                          //       .getWorkoutPlanForClient(
                                          //         widget.client.id!,
                                          //       );
                                          // }
                                        }
                                      },
                                      child: Column(
                                        children: [
                                          PlatformButton().buildButton(
                                            context: context,
                                            type: ButtonType.icon,
                                            icon: Icons.edit_document,
                                            foregroundColor: FitFlexTokens.ink,
                                            text: '',
                                            onPressed: () async {
                                              widget.fetchClients.value = true;
                                              context
                                                  .read<GetexercisesCubit>()
                                                  .getExercises();
                                            },
                                          )!,
                                          Text('Edit'),
                                        ],
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Column(
                                      children: [
                                        PlatformButton().buildButton(
                                          context: context,
                                          type: ButtonType.icon,
                                          icon: Icons.delete,
                                          foregroundColor: FitFlexTokens.redDeep,
                                          text: '',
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
                                        )!,
                                        Text('Delete'),
                                      ],
                                    ),
                                  ),
                                  // BlocListener<WorkoutHistoryBloc,
                                  //     WorkoutHistoryState>(
                                  //   listener: (context, state) {
                                  //     if (state is GetWorkoutHistoryLoading) {
                                  //       PlatformDialog.showLoadingDialog(
                                  //         context: context,
                                  //         message:
                                  //             "Fetching Workout History!....",
                                  //       );
                                  //     }

                                  //     if (state is GetWorkoutHistoryComplete) {
                                  //       context.pop();
                                  //       context.push(
                                  //         '${FitFlexTrainerProfilePage.route}/${FitFlexTrainerClientDetailsPage.route}/${FitFlexTrainerHistoryPage.route}',
                                  //         extra: {
                                  //           'histories': state.workoutHistory,
                                  //           'client': widget.client,
                                  //         },
                                  //       );
                                  //     }
                                  //   },
                                  //   child: Expanded(
                                  //     child: Column(
                                  //       children: [
                                  //         PlatformButton().buildButton(
                                  //           context: context,
                                  //           type: ButtonType.icon,
                                  //           icon: Icons.history_toggle_off,
                                  //           foregroundColor:
                                  //               FitFlexTokens.coral,
                                  //           text: '',
                                  //           onPressed: () {
                                  //             context
                                  //                 .read<WorkoutHistoryBloc>()
                                  //                 .add(
                                  //                   GetWorkoutHistoryEvent(
                                  //                     cliendId: widget.client.id,
                                  //                   ),
                                  //                 );
                                  //           },
                                  //         )!,
                                  //         Text('View History'),
                                  //       ],
                                  //     ),
                                  //   ),
                                  // ),
                                ],
                              )
                          ],
                        ),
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
                  padding: const EdgeInsets.all(10),
                  child: Card(
                    elevation: 0,
                    child: ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: const BorderSide(color: FitFlexTokens.cardBorder),
                      ),
                      tileColor: FitFlexTokens.card,
                      leading: const Icon(Icons.history_rounded,
                          color: FitFlexTokens.peachDeep),
                      title: const Text('View workout history'),
                      trailing: PlatformButton().buildButton(
                        context: context,
                        type: ButtonType.icon,
                        icon: Icons.arrow_forward_ios,
                        foregroundColor: FitFlexTokens.coral,
                        text: '',
                        onPressed: () {
                          context.read<WorkoutHistoryBloc>().add(
                                GetWorkoutHistoryEvent(
                                  cliendId: widget.client.id,
                                ),
                              );
                        },
                      )!,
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
