import 'package:fit_flex_club/src/core/common/theme/basic_theme.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_appbar.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_button.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_dialog.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_textfields.dart';
import 'package:fit_flex_club/src/features/workout_history/presentation/bloc/workout_history_bloc.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/day_model.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/exercise_gif_model.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/exercise_model.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/set_model.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/week_model.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/workout_plan_model.dart';
import 'package:fit_flex_club/src/features/workout_management/presentation/bloc/getgifurl/getgifurl_cubit.dart';
import 'package:fit_flex_club/src/features/workout_management/presentation/bloc/workout_management_bloc.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gif/gif.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';

class FitFlexWorkoutTrackerPage extends StatefulWidget {
  static const route = "workout-tracker";
  final ExerciseModel exercise;
  final WeekModel week;
  final DayModel day;
  final WorkoutPlanModel workoutPlan;
  const FitFlexWorkoutTrackerPage({
    super.key,
    required this.exercise,
    required this.workoutPlan,
    required this.week,
    required this.day,
  });

  @override
  State<FitFlexWorkoutTrackerPage> createState() =>
      _FitFlexWorkoutTrackerPageState();
}

class _FitFlexWorkoutTrackerPageState extends State<FitFlexWorkoutTrackerPage>
    with WidgetsBindingObserver {
  bool isKeyboardVisible = false;

  final ValueNotifier<int> currentIndex = ValueNotifier(0);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // fetchExerciseData();
    context.read<GetgifurlCubit>().getExerciseGif(
          widget.exercise.code ?? '',
        );
  }

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();

    // Ensure the widget is still active before updating state
    if (!mounted) return;

    // Use the updated way to access the render view
    final bottomInset = RendererBinding
        .instance.renderViews.first.flutterView.viewInsets.bottom;

    // Update state based on the keyboard visibility
    setState(() {
      isKeyboardVisible = bottomInset > 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    // final bottomInsets = MediaQuery.of(context).viewInsets.bottom;
    // bool isKeyboardOpen = bottomInsets != 0;

    final colorScheme = Theme.of(context).colorScheme;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          PlatformDialog.showAlertDialog(
            context: context,
            title: "Workout Tracker",
            message:
                "Progress is not saved, if you continue your progress will be lost.",
            cancelText: 'Cancel',
            confirmText: 'Continue',
            onConfirm: () => context.pop(),
          );
        }
      },
      child: Scaffold(
        // resizeToAvoidBottomInset: true,
        appBar: PlatformAppbar.basicAppBar(
          title: "Workout Plan",
          context: context,
          backgroundColor: globalColorScheme.onPrimaryContainer,
          onLeadingPressed: () {
            PlatformDialog.showAlertDialog(
              context: context,
              title: "Workout Tracker",
              message:
                  "Progress is not saved, if you continue your progress will be lost.",
              cancelText: 'Cancel',
              confirmText: 'Continue',
              // onCancel: () => context.pop(),
              onConfirm: () => context.pop(),
            );
          },
        ),
        body: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isKeyboardVisible) ...[
              Container(
                color: Colors.white,
                width: double.maxFinite,
                height: 250,
                // width: double.maxFinite,
                child: Align(
                  alignment: Alignment.center,
                  child: BlocBuilder<GetgifurlCubit, GetgifurlState>(
                    builder: (context, state) {
                      if (state is GetgifurlLoading) {
                        return Center(
                          child: CupertinoActivityIndicator(),
                        );
                      }
                      if (state is GetgifurlError) {
                        return Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          spacing: 10,
                          children: [
                            Text(
                              state.failures.message ??
                                  "Something went wrong, please try again",
                            ),
                            TextButton(
                              onPressed: () =>
                                  context.read<GetgifurlCubit>().getExerciseGif(
                                        widget.exercise.code ?? '',
                                      ),
                              child: Text(
                                'Retry',
                              ),
                            )
                          ],
                        );
                      }
                      
                      // Handle instructions loaded (show immediately, image loading/placeholder)
                      if (state is GetgifurlInstructionsLoaded || state is GetgifurlComplete) {
                        final ExerciseGifModel exerciseGifModel = state is GetgifurlInstructionsLoaded
                            ? state.exerciseGifModel
                            : (state as GetgifurlComplete).exerciseGifModel;
                        
                        // Check if we have valid image bytes
                        final hasValidBytes = exerciseGifModel.imageBytes != null && 
                                              exerciseGifModel.imageBytes!.isNotEmpty;
                        
                        // Check if we have valid URL
                        final hasValidUrl = exerciseGifModel.gifUrl != null && 
                                           exerciseGifModel.gifUrl!.isNotEmpty &&
                                           Uri.tryParse(exerciseGifModel.gifUrl!)?.hasAbsolutePath == true;
                        
                        // Show loading indicator if image is still loading
                        if (state is GetgifurlInstructionsLoaded && state.imageLoading) {
                          return Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                CupertinoActivityIndicator(),
                                SizedBox(height: 16),
                                Text('Loading exercise image...', style: TextStyle(color: Colors.grey)),
                              ],
                            ),
                          );
                        }
                        
                        // Show placeholder if neither bytes nor URL are available
                        if (!hasValidBytes && !hasValidUrl) {
                          return Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.image_not_supported, size: 64, color: Colors.grey),
                                SizedBox(height: 8),
                                Text('Exercise image not available', style: TextStyle(color: Colors.grey)),
                              ],
                            ),
                          );
                        }
                        
                        final imageProvider = hasValidBytes
                            ? MemoryImage(exerciseGifModel.imageBytes!)
                            : NetworkImage(exerciseGifModel.gifUrl!) as ImageProvider;
                        
                        return Gif(
                          useCache: true,
                          placeholder: (context) =>
                              CupertinoActivityIndicator(),
                          alignment: Alignment.center,
                          autostart: Autostart.loop,
                          image: imageProvider,
                        );
                      }
                      return Center(
                        child: CupertinoActivityIndicator(),
                      );
                      // return Loading();
                    },
                  ),
                ),
              ),
              Align(
                alignment: Alignment.center,
                child: SizedBox(
                  width: 30,
                  child: Divider(
                    // indent: 10,
                    thickness: 3,
                  ),
                ),
              ),
            ],
            Expanded(
              child: ValueListenableBuilder(
                  valueListenable: currentIndex,
                  builder: (context, index, _) {
                    return Column(
                      children: [
                        if (widget.exercise.instructions != null)
                          PlatformButton().buildButton(
                            type: ButtonType.text,
                            // backgroundColor: globalColorScheme.secondary.withOpacity(0.1),
                            foregroundColor:
                                globalColorScheme.onPrimaryContainer,
                            context: context,
                            textStyle: TextStyle(
                                color: globalColorScheme.onPrimaryContainer,
                                fontWeight: FontWeight.bold),
                            onPressed: () {
                              if (index == 0) {
                                currentIndex.value = 1;
                              } else {
                                currentIndex.value = 0;
                              }
                            },
                            text: switch (index) {
                              0 => "View Instructions",
                              1 => "Back to tracker",
                              _ =>
                                "Unknown", // Default case to handle unexpected values
                            },
                          )!,
                        Expanded(
                          child: IndexedStack(
                            index: index,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(20.0),
                                width: double.maxFinite,
                                height: double.maxFinite,
                                color: globalColorScheme.surface,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Day ${widget.day.dayNumber}',
                                      style: TextStyle(
                                        color:
                                            globalColorScheme.primaryContainer,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      widget.workoutPlan.name,
                                      style: TextStyle(
                                          color: globalColorScheme
                                              .onSurfaceVariant,
                                          // fontWeight: FontWeight.bold,
                                          fontSize: 16),
                                    ),
                                    SizedBox(height: 5),
                                    Text(
                                      '${widget.exercise.name}',
                                      style: TextStyle(
                                        color:
                                            globalColorScheme.tertiaryContainer,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 18,
                                      ),
                                    ),
                                    BlocListener<WorkoutManagementBloc,
                                        WorkoutManagementState>(
                                      listener: (context, state) {
                                        // if (state is GetWorkoutPlansForClientComplete) {
                                        //   context.pop();
                                        //   context.pop(
                                        //     widget.exercise.copyWith(
                                        //       completed: true,
                                        //     ),
                                        //   );
                                        // }
                                      },
                                      child: SizedBox(height: 10),
                                    ),
                                    BlocListener<WorkoutHistoryBloc,
                                        WorkoutHistoryState>(
                                      listener: (context, state) {
                                        if (state is LogWorkoutHistoryLoading) {
                                          PlatformDialog.showLoadingDialog(
                                            context: context,
                                            message: "Saving your progress..",
                                          );
                                        }
                                        if (state
                                            is LogWorkoutHistoryComplete) {
                                          context.pop();
                                          context.pop(
                                            widget.exercise.copyWith(
                                              completed: true,
                                            ),
                                          );
                                          // context.read<WorkoutManagementBloc>().add(
                                          //       GetWorkoutPlansForClientEvent(
                                          //         clientId:
                                          //             getIt<FirebaseAuth>().currentUser!.uid,
                                          //       ),
                                          //     );
                                        }
                                      },
                                      child: Expanded(
                                        child: SetTrakerWidget(
                                          showSubmit: !isKeyboardVisible,
                                          onConfirmExit: () {
                                            context.pop(widget.exercise
                                                .copyWith(completed: false));
                                          },
                                          onSubmit: (sets) {
                                            context
                                                .read<WorkoutHistoryBloc>()
                                                .add(
                                                  LogWorkoutHistoryEvent(
                                                    widget.exercise
                                                        .copyWith(sets: sets),
                                                  ),
                                                );
                                          },
                                          sets: widget.exercise.sets,
                                          showReps: widget
                                              .exercise.parameters?['reps'],
                                          showTime: widget
                                              .exercise.parameters?['duration'],
                                          showWeight: widget
                                              .exercise.parameters?['weight'],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (widget.exercise.instructions != null)
                                Visibility(
                                  visible: widget.exercise.instructions != null,
                                  child: SingleChildScrollView(
                                    child: Column(
                                      children: widget.exercise.instructions!
                                          .map(
                                            (e) => ListTile(
                                              leading: CircleAvatar(
                                                child: Text(
                                                  '${widget.exercise.instructions?.indexOf(e)}',
                                                  style: TextStyle(
                                                    color: globalColorScheme
                                                        .secondary,
                                                  ),
                                                ),
                                              ),
                                              title: Text(
                                                toBeginningOfSentenceCase(
                                                  e.replaceAll(
                                                    RegExp('["\']'),
                                                    '',
                                                  ),
                                                ),
                                              ),
                                            ),
                                          )
                                          .toList(),
                                    ),
                                  ),
                                )
                            ],
                          ),
                        ),
                      ],
                    );
                  }),
            ),
          ],
        ),
      ),
    );
  }
}

// import 'package:flutter/material.dart';

class SetTrakerWidget extends StatefulWidget {
  final bool showSubmit;
  final List<SetModel> sets;
  final bool showWeight;
  final bool showReps;
  final bool showTime;
  final Function(List<SetModel> sets) onSubmit;
  final VoidCallback onConfirmExit;
  const SetTrakerWidget({
    super.key,
    required this.sets,
    required this.showWeight,
    required this.showSubmit,
    required this.showReps,
    required this.showTime,
    required this.onSubmit,
    required this.onConfirmExit,
  });

  @override
  // ignore: library_private_types_in_public_api
  _SetTrakerWidgetState createState() => _SetTrakerWidgetState();
}

class _SetTrakerWidgetState extends State<SetTrakerWidget> {
  final ValueNotifier<List<SetModel>?> _sets = ValueNotifier(null);

  _updateSets(SetModel set) {
    final existingSets = _sets.value;
    _sets.value = existingSets?.map(
      (e) {
        if (set.id == e.id) {
          return e.copyWith(
            actualReps: set.actualReps ?? 0,
            actualTime: set.actualTime ?? Duration(minutes: 0),
            actualWeight: set.actualWeight ?? 0,
          );
        } else {
          return e;
        }
      },
    ).toList();
  }

  @override
  void initState() {
    super.initState();
    _sets.value = widget.sets;
  }

  String formatDuration(Duration duration) {
    if (duration.inSeconds < 60) {
      return '${duration.inSeconds} sec';
    } else if (duration.inMinutes < 60) {
      return '${duration.inMinutes} min';
    } else {
      return '${duration.inHours} hr';
    }
  }

  String getDurationUnit(Duration duration) {
    if (duration.inSeconds < 60) {
      return 'sec';
    } else if (duration.inMinutes < 60) {
      return 'min';
    } else {
      return 'hr';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ValueListenableBuilder(
            valueListenable: _sets,
            builder: (context, sets, _) {
              return ListView.builder(
                itemCount: sets?.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Set ${index + 1}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: globalColorScheme.tertiary,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            if (widget.showWeight)
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Weight (in kgs)',
                                      style: TextStyle(
                                        fontSize: 16,
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 10),
                                      child: Center(
                                        child: AppTextFields.basicTextField(
                                          style: TextStyle(
                                              color: globalColorScheme
                                                  .onPrimaryContainer),
                                          keyboardType: TextInputType.number,
                                          onChanged: (p0) => _updateSets(
                                              sets![index].copyWith(
                                                  actualWeight:
                                                      double.tryParse(p0))),
                                          border: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(20),
                                            borderSide: BorderSide(
                                              color: globalColorScheme
                                                  .primaryContainer,
                                              width: 1,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    Text(
                                      'Target: ${widget.sets[index].targetWeight} kgs',
                                      style: TextStyle(
                                        color: globalColorScheme.secondary,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            if (widget.showReps)
                              SizedBox(
                                width: 10,
                              ),
                            if (widget.showReps)
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Reps',
                                        style: TextStyle(fontSize: 16)),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 10),
                                      child: Center(
                                        child: AppTextFields.basicTextField(
                                          style: TextStyle(
                                            color: globalColorScheme
                                                .onPrimaryContainer,
                                          ),
                                          onChanged: (p0) => _updateSets(
                                              sets![index].copyWith(
                                                  actualReps:
                                                      int.tryParse(p0))),
                                          keyboardType: TextInputType.number,
                                          border: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(20),
                                            borderSide: BorderSide(
                                              color: globalColorScheme
                                                  .primaryContainer,
                                              width: 1,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    Text(
                                      'Target: ${widget.sets[index].targetReps} reps',
                                      style: TextStyle(
                                        color: globalColorScheme.secondary,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            if (widget.showTime)
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Duration (in ${getDurationUnit(widget.sets[index].targetTime ?? Duration())})',
                                      style: TextStyle(fontSize: 16),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 10),
                                      child: Center(
                                        child: AppTextFields.basicTextField(
                                          style: TextStyle(
                                            color: globalColorScheme
                                                .onPrimaryContainer,
                                          ),
                                          onChanged: (p0) {
                                            final input = int.tryParse(p0) ?? 0;
                                            final targetDuration =
                                                widget.sets[index].targetTime!;
                                            Duration newDuration;

                                            if (targetDuration.inSeconds < 60) {
                                              newDuration =
                                                  Duration(seconds: input);
                                            } else if (targetDuration
                                                    .inMinutes <
                                                60) {
                                              newDuration =
                                                  Duration(minutes: input);
                                            } else {
                                              newDuration =
                                                  Duration(hours: input);
                                            }

                                            _updateSets(
                                              sets![index].copyWith(
                                                actualTime: newDuration,
                                              ),
                                            );
                                          },
                                          keyboardType: TextInputType.number,
                                          border: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(20),
                                            borderSide: BorderSide(
                                              color: globalColorScheme
                                                  .primaryContainer,
                                              width: 1,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    Text(
                                      'Target: ${formatDuration(widget.sets[index].targetTime!)}',
                                      style: TextStyle(
                                        color: globalColorScheme.secondary,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                          ],
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
        if (widget.showSubmit)
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: PlatformButton().buildButton(
              context: context,
              type: ButtonType.primary,
              backgroundColor: globalColorScheme.primary,
              foregroundColor: globalColorScheme.surface,
              text: 'Submit',
              textStyle: TextStyle(color: globalColorScheme.surface),
              onPressed: () {
                if (widget.showWeight && widget.showReps) {
                  final isNotReady = _sets.value?.any(
                    (element) => ((element.actualReps ?? 0) <= 0),
                  );
                  final isNotComplete = _sets.value?.any(
                    (element) => ((element.actualReps ?? 0) > 0),
                  );
                  final isWeightNotReady = _sets.value?.any(
                    (element) => ((element.actualWeight ?? 0) <= 0),
                  );
                  final isWeightNotComplete = _sets.value?.any(
                    (element) => ((element.actualWeight ?? 0) > 0),
                  );
                  if (((isNotReady ?? true) && (isWeightNotReady ?? true)) &&
                      ((isNotComplete ?? false) &&
                          (isWeightNotComplete ?? true))) {
                    PlatformDialog.showAlertDialog(
                      context: context,
                      title: "Workout Tracker",
                      message:
                          "You haven't updated all your sets, continue to submit ?",
                      onConfirm: () => widget.onSubmit(_sets.value!),
                      cancelText: 'No',
                      confirmText: 'Yes',
                    );
                  } else if (((isNotReady ?? true) &&
                          (isWeightNotReady ?? true)) &&
                      !((isNotComplete ?? false) &&
                          (isWeightNotComplete ?? true))) {
                    PlatformDialog.showAlertDialog(
                      context: context,
                      title: "Workout Tracker",
                      message:
                          "You haven't updated your progress. please update atleast one set. wish to go back ?",
                      onConfirm: () => widget.onConfirmExit(),
                      cancelText: 'No',
                      confirmText: 'Yes',
                    );
                  } else {
                    widget.onSubmit(_sets.value!);
                  }
                } else if (!widget.showWeight && widget.showReps) {
                  final isNotReady = _sets.value?.any(
                    (element) => ((element.actualReps ?? 0) <= 0),
                  );
                  final isNotComplete = _sets.value?.any(
                    (element) => ((element.actualReps ?? 0) > 0),
                  );
                  if ((isNotReady ?? true) && (isNotComplete ?? false)) {
                    PlatformDialog.showAlertDialog(
                      context: context,
                      title: "Workout Tracker",
                      message:
                          "You haven't updated all your sets, continue to submit ?",
                      onConfirm: () => widget.onSubmit(_sets.value!),
                      cancelText: 'No',
                      confirmText: 'Yes',
                    );
                  } else if ((isNotReady ?? true) &&
                      !(isNotComplete ?? false)) {
                    PlatformDialog.showAlertDialog(
                      context: context,
                      title: "Workout Tracker",
                      message:
                          "You haven't updated your progress. please update atleast one set. wish to go back ?",
                      onConfirm: () => widget.onConfirmExit(),
                      cancelText: 'No',
                      confirmText: 'Yes',
                    );
                  } else {
                    widget.onSubmit(_sets.value!);
                  }
                } else if (widget.showTime) {
                  final isNotReady = _sets.value?.any((element) {
                    final actual = element.actualTime ?? Duration.zero;
                    final target = element.targetTime ?? Duration.zero;

                    if (target.inSeconds < 60) {
                      return actual.inSeconds <= 0;
                    } else if (target.inMinutes < 60) {
                      return actual.inMinutes <= 0;
                    } else {
                      return actual.inHours <= 0;
                    }
                  });

                  if (isNotReady ?? true) {
                    PlatformDialog.showAlertDialog(
                      context: context,
                      title: "Workout Tracker",
                      message:
                          "You haven't updated your progress, wish to cancel ?",
                      onConfirm: () => widget.onConfirmExit(),
                      cancelText: 'No',
                      confirmText: 'Yes',
                    );
                  } else {
                    widget.onSubmit(_sets.value!);
                  }
                }
              },
            )!,
          )
        else
          SizedBox(
            height: 50,
            width: 100,
            child: PlatformButton().buildButton(
              context: context,
              type: ButtonType.outlined,
              backgroundColor: globalColorScheme.onPrimaryContainer,
              textStyle: TextStyle(
                  color: globalColorScheme.onPrimaryContainer,
                  fontWeight: FontWeight.bold),
              text: "Done",
              onPressed: () => FocusScope.of(context).unfocus(),
            )!,
          )
      ],
    );
  }
}
