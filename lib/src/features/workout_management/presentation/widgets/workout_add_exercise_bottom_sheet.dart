import 'package:fit_flex_club/src/core/common/theme/app_tokens.dart';

import 'package:fit_flex_club/src/core/common/widgets/fit_flex_header.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/exercise_bp_model.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/exercise_gif_model.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/exercise_model.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/set_model.dart';
import 'package:fit_flex_club/src/features/workout_management/presentation/bloc/getgifurl/getgifurl_cubit.dart';
import 'package:fit_flex_club/src/features/workout_management/presentation/widgets/workout_debounce_textfield_widget.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:gif/gif.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid_v4/uuid_v4.dart';

class FitFlexAddExercisePage extends StatefulWidget {
  static const route = 'add_exercise';
  final ExerciseBpModel? exercise;
  final ExerciseModel? editExercise;
  final bool sets;
  final bool duration;
  final bool weight;
  final bool reps;
  final String dayId;

  const FitFlexAddExercisePage({
    super.key,
    required this.exercise,
    this.editExercise,
    required this.sets,
    required this.duration,
    required this.weight,
    required this.reps,
    required this.dayId,
  });

  @override
  State<FitFlexAddExercisePage> createState() => _FitFlexAddExercisePageState();
}

class _FitFlexAddExercisePageState extends State<FitFlexAddExercisePage>
    with WidgetsBindingObserver {
  bool isKeyboardVisible = false;
  late final ValueNotifier<ExerciseModel?> exerciseModel;
  late final ValueNotifier<List<SetModel>> sets;
  // late final TextEditingController durationController;

  final ValueNotifier<bool> isKeyboardOpen = ValueNotifier<bool>(false);
  final Map<String, TextEditingController> _controllers = {};

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();

    // Ensure the widget is still active before updating state
    if (!mounted) return;

    // Use the updated way to access the render view
    final bottomInset = RendererBinding
        .instance.renderViews.first.flutterView.viewInsets.bottom;

    // Update state based on the keyboard visibility
    isKeyboardOpen.value = bottomInset > 0;
  }

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    // Initialize exercise model
    exerciseModel = ValueNotifier(widget.editExercise ??
        ExerciseModel(
          dayId: widget.dayId,
          [],
          code: widget.exercise!.code,
          id: UUIDv4().toString(),
          name: widget.exercise!.name,
          category: widget.exercise!.category,
          muscleGroup: widget.exercise!.muscleGroup,
          parameters: widget.exercise!.parameters,
        ));

    // Initialize sets
    sets = ValueNotifier(widget.editExercise?.sets ??
        [
          SetModel(
            exerciseId: exerciseModel.value!.id!,
            id: UUIDv4().toString(),
          ),
        ]);

    // // Initialize controllers
    // durationController = TextEditingController(
    //     text: widget.editExercise?.sets.firstOrNull?.targetTime?.inMinutes
    //         .toString());

    context.read<GetgifurlCubit>().getExerciseGif(
          widget.exercise?.code ?? widget.editExercise?.code ?? '',
        );
    // // Initialize GIF URL
    // gifUrl =
    //     ValueNotifier(widget.exercise?.gifUrl ?? widget.editExercise?.gifUrl);

    // Initialize controllers for existing sets
    _initializeSetControllers();
  }

  void _initializeSetControllers() {
    for (final set in sets.value) {
      _controllers['${set.id}_reps'] =
          TextEditingController(text: set.targetReps?.toString() ?? '');
      _controllers['${set.id}_weight'] =
          TextEditingController(text: set.targetWeight?.toString() ?? '');
      _controllers['${set.id}_duration'] = TextEditingController(
          text: set.targetTime?.inMinutes.toString() ?? '');
    }
  }

  void _deleteSet(String setId) {
    // Remove controllers for the deleted set
    _controllers.remove('${setId}_reps');
    _controllers.remove('${setId}_weight');
    _controllers.remove('${setId}_duration');

    final updatedSets = sets.value.where((set) => set.id != setId).toList();
    sets.value = updatedSets;
  }

  void _editSet(SetModel editedSet) {
    final updatedSets = sets.value.map((set) {
      if (set.id == editedSet.id) {
        return editedSet;
      }
      return set;
    }).toList();
    sets.value = updatedSets;
  }

  void _addSet(SetModel newSet, [bool addNew = true, bool repeat = false]) {
    if (repeat) {
      SetModel lastSet = sets.value.last;
      final newId = UUIDv4().toString();
      List<SetModel> updatedSets = sets.value;
      if (lastSet.targetDistance == null &&
          lastSet.targetReps == null &&
          lastSet.targetTime == null &&
          lastSet.targetWeight == null) {
        updatedSets.removeLast();
        lastSet = updatedSets.last.copyWith(id: newId);
        updatedSets.add(lastSet);
        sets.value = updatedSets
            .map(
              (e) => e,
            )
            .toList();
        // Create controllers for the new set
        _controllers['${newId}_reps'] = TextEditingController(
          text: lastSet.targetReps?.toString() ?? '',
        );
        _controllers['${newId}_weight'] = TextEditingController(
          text: lastSet.targetWeight?.toString() ?? '',
        );
        _controllers['${newId}_duration'] = TextEditingController(
          text: lastSet.targetTime?.inMinutes.toString() ?? '',
        );
        return;
      }

      // Create controllers for the new set
      _controllers['${newId}_reps'] =
          TextEditingController(text: lastSet.targetReps?.toString() ?? '');
      _controllers['${newId}_weight'] =
          TextEditingController(text: lastSet.targetWeight?.toString() ?? '');
      _controllers['${newId}_duration'] = TextEditingController(
        text: lastSet.targetTime?.inMinutes.toString() ?? '',
      );

      sets.value = [...sets.value, lastSet.copyWith(id: newId)];
      return;
    }

    final updatedSets = [...sets.value];
    if (!updatedSets.any((set) => set.id == newSet.id)) {
      if (addNew) {
        updatedSets.add(newSet);
      } else {
        final lastIndex = updatedSets.length - 1;
        updatedSets[lastIndex] = updatedSets[lastIndex].copyWith(
          targetReps: newSet.targetReps,
          targetWeight: newSet.targetWeight,
        );
      }
    }

    // Add empty set at the end
    final newId = UUIDv4().toString();
    _controllers['${newId}_reps'] = TextEditingController();
    _controllers['${newId}_weight'] = TextEditingController();
    _controllers['${newId}_duration'] = TextEditingController();

    updatedSets.add(SetModel(
      clientId: newSet.clientId,
      exerciseId: newSet.exerciseId,
      id: newId,
    ));

    sets.value = updatedSets;
  }

  @override
  void dispose() {
    exerciseModel.dispose();
    sets.dispose();
    // durationController.dispose();

    // Dispose all set controllers
    for (final controller in _controllers.values) {
      controller.dispose();
    }

    super.dispose();
  }

  Widget _buildSetTable() {
    return ValueListenableBuilder(
        valueListenable: sets,
        builder: (context, updatedSets, _) {
          return SingleChildScrollView(
            child: Table(
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              children: [
                TableRow(
                  decoration: const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: FitFlexTokens.cardBorder),
                    ),
                  ),
                  children: [
                    _thLabel('Set'),
                    if (widget.reps) _thLabel('Reps'),
                    if (widget.weight) _thLabel('Weight'),
                    if (widget.duration) _thLabel('Duration (min)'),
                    _thLabel(''),
                  ],
                ),
                ...updatedSets.asMap().entries.map((entry) {
                  final index = entry.key;
                  final set = entry.value;

                  return TableRow(
                    children: [
                      _buildSetNumber(index),
                      if (widget.reps) _buildRepsField(set),
                      if (widget.weight) _buildWeightField(set),
                      if (widget.duration) _buildDurationField(set),
                      _buildSetActions(set),
                    ],
                  );
                }),
              ],
            ),
          );
        });
  }

  Widget _thLabel(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Center(
        child: Text(text.toUpperCase(), style: FitFlexTokens.overline),
      ),
    );
  }

  Widget _buildSetNumber(int index) {
    return Center(
      child: Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: FitFlexTokens.peachTint,
          shape: BoxShape.circle,
        ),
        child: Text(
          '${index + 1}',
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: FitFlexTokens.peachTextDeep,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _buildRepsField(SetModel set) {
    return DebouncedTextField(
      controller: _controllers['${set.id}_reps']!,
      // Reps are positive whole numbers only: block minus signs, decimals and
      // any non-digit so a negative or zero-only value can never be entered.
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      onChanged: (value) {
        _editSet(SetModel(
          exerciseId: set.exerciseId,
          id: set.id,
          targetReps: int.tryParse(value),
          targetWeight: set.targetWeight,
        ));
      },
    );
  }

  Widget _buildWeightField(SetModel set) {
    return DebouncedTextField(
      controller: _controllers['${set.id}_weight']!,
      // Weight is a positive decimal: allow only digits and a dot, so a minus
      // sign (negative weight) can never be typed. A stray second dot makes
      // the value unparseable and is rejected by the > 0 check on submit.
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
      ],
      onChanged: (value) {
        _editSet(SetModel(
          exerciseId: set.exerciseId,
          id: set.id,
          targetReps: set.targetReps,
          targetWeight: double.tryParse(value),
        ));
      },
    );
  }

  Widget _buildDurationField(SetModel set) {
    return DebouncedTextField(
      controller: _controllers['${set.id}_duration']!,
      // Duration (minutes) is a positive whole number only.
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      onChanged: (value) {
        _editSet(
          SetModel(
            exerciseId: set.exerciseId,
            id: set.id,
            targetReps: set.targetReps,
            targetWeight: double.tryParse(value),
            targetTime: Duration(minutes: int.tryParse(value) ?? 0),
          ),
        );
      },
    );
  }

  Widget _buildSetActions(SetModel set) {
    return Center(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Expanded(
            child: IconButton(
              icon: const Icon(
                Icons.add_circle_outline_rounded,
                color: FitFlexTokens.peachDeep,
              ),
              onPressed: () => _handleAddSet(set),
            ),
          ),
          if (sets.value.length > 1)
            Expanded(
              child: IconButton(
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: FitFlexTokens.red,
                ),
                onPressed: () => _deleteSet(set.id),
              ),
            ),
        ],
      ),
    );
  }

  void _handleAddSet(SetModel set) {
    final repsController = _controllers['${set.id}_reps'];
    final weightController = _controllers['${set.id}_weight'];
    final durationController = _controllers['${set.id}_duration'];

    if (widget.duration) {
      if ((durationController ?? TextEditingController()).text.isEmpty) {
        Fluttertoast.showToast(
          msg: "Please input all the fields before adding new set",
          backgroundColor: FitFlexTokens.errorTextDeep,
          textColor: FitFlexTokens.peach,
        );
      } else {
        _addSet(
          SetModel(
            clientId: set.clientId,
            exerciseId: set.exerciseId,
            id: set.id,
            targetWeight: set.targetWeight,
            targetTime: Duration(
              minutes: int.tryParse(
                    (durationController ?? TextEditingController()).text,
                  ) ??
                  0,
            ),
          ),
        );
      }
    }

    if (widget.weight) {
      if (repsController!.text.isEmpty || weightController!.text.isEmpty) {
        Fluttertoast.showToast(
          msg: "Please input all the fields before adding new set",
          backgroundColor: FitFlexTokens.errorTextDeep,
          textColor: FitFlexTokens.peach,
        );
      } else {
        _addSet(
          SetModel(
            clientId: set.clientId,
            exerciseId: set.exerciseId,
            id: set.id,
            targetReps: int.tryParse(
              repsController.text,
            ),
            targetWeight: double.tryParse(
              weightController.text,
            ),
          ),
        );
      }
    } else if (widget.reps && !widget.weight) {
      if (repsController!.text.isEmpty) {
        Fluttertoast.showToast(
          msg: "Please input all the fields before adding new set",
          backgroundColor: FitFlexTokens.errorTextDeep,
          textColor: FitFlexTokens.peach,
        );
      } else {
        _addSet(
          SetModel(
            clientId: set.clientId,
            exerciseId: set.exerciseId,
            id: set.id,
            targetReps: int.tryParse(
              repsController.text,
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FitFlexTokens.surface,
      resizeToAvoidBottomInset: true,
      body: Column(
        children: [
          FitFlexHeader(
            title: 'Configure exercise',
            showBack: true,
            onBack: () => context.pop(),
          ),
          Expanded(
            child: Column(
              children: [
                _buildGifPreview(),
                Expanded(
                  child: _buildExerciseDetails(),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(FitFlexTokens.space16),
              child: Row(
                spacing: FitFlexTokens.space12,
                children: [
                  ValueListenableBuilder(
                    valueListenable: sets,
                    builder: (context, setsVal, value) {
                      if (setsVal.length > 1) {
                        return Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              _addSet(
                                setsVal[setsVal.length - 2]
                                    .copyWith(id: UUIDv4().toString()),
                                false,
                                true,
                              );
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: FitFlexTokens.peachTextDeep,
                              backgroundColor: FitFlexTokens.peachTint,
                              side: const BorderSide(
                                  color: FitFlexTokens.peachTintBorder),
                              padding: const EdgeInsets.symmetric(
                                  vertical: FitFlexTokens.space16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                    FitFlexTokens.radiusMd),
                              ),
                              textStyle: FitFlexTokens.bodyStrong,
                            ),
                            child: const Text('Repeat set'),
                          ),
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _onSubmit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: FitFlexTokens.peach,
                        foregroundColor: FitFlexTokens.ink,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                            vertical: FitFlexTokens.space16),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(FitFlexTokens.radiusMd),
                        ),
                        textStyle: FitFlexTokens.bodyStrong,
                      ),
                      child: const Text('Save exercise'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _onSubmit() {
    if (widget.duration) {
      if ((sets.value.first.targetTime ?? const Duration(minutes: 0))
              .inMinutes <=
          0) {
        Fluttertoast.showToast(
          msg: "Duration is not entered",
          backgroundColor: FitFlexTokens.errorTextDeep,
          textColor: FitFlexTokens.peach,
        );
      } else {
        context.pop(exerciseModel.value?.copyWith(sets: sets.value));
      }
    } else {
      if (widget.reps && !widget.weight) {
        final reps = sets.value.first.targetReps;
        if (reps == null || reps <= 0) {
          Fluttertoast.showToast(
            msg: "Please enter reps greater than 0 for the first set",
            backgroundColor: FitFlexTokens.errorTextDeep,
            textColor: FitFlexTokens.peach,
          );
        } else {
          context.pop(exerciseModel.value?.copyWith(sets: sets.value));
        }
      }

      if (widget.reps && widget.weight) {
        final reps = sets.value.first.targetReps;
        final weight = sets.value.first.targetWeight;
        if (reps == null || reps <= 0 || weight == null || weight <= 0) {
          Fluttertoast.showToast(
            msg: "Please enter reps and weight greater than 0 for the first set",
            backgroundColor: FitFlexTokens.errorTextDeep,
            textColor: FitFlexTokens.peach,
          );
        } else {
          context.pop(exerciseModel.value?.copyWith(sets: sets.value));
        }
      }
    }
  }

  Widget _buildGifPreview() {
    return ValueListenableBuilder(
      valueListenable: isKeyboardOpen,
      builder: (context, isKeyboardVisible, child) {
        if (!isKeyboardVisible) {
          return Column(
            children: [
              Container(
                margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                width: double.maxFinite,
                height: 230,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: FitFlexTokens.card,
                  borderRadius: BorderRadius.circular(FitFlexTokens.radiusLg),
                  border: Border.all(color: FitFlexTokens.cardBorder),
                ),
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
                              onPressed: () {},
                              child: Text(
                                'Retry',
                              ),
                            )
                          ],
                        );
                      }

                      // Handle instructions loaded (show immediately, image loading/placeholder)
                      if (state is GetgifurlInstructionsLoaded ||
                          state is GetgifurlComplete) {
                        final ExerciseGifModel exerciseGifModel =
                            state is GetgifurlInstructionsLoaded
                                ? state.exerciseGifModel
                                : (state as GetgifurlComplete).exerciseGifModel;

                        // Check if we have valid image bytes
                        final hasValidBytes =
                            exerciseGifModel.imageBytes != null &&
                                exerciseGifModel.imageBytes!.isNotEmpty;

                        // Check if we have valid URL
                        final hasValidUrl = exerciseGifModel.gifUrl != null &&
                            exerciseGifModel.gifUrl!.isNotEmpty &&
                            Uri.tryParse(exerciseGifModel.gifUrl!)
                                    ?.hasAbsolutePath ==
                                true;

                        // Show loading indicator if image is still loading
                        if (state is GetgifurlInstructionsLoaded &&
                            state.imageLoading) {
                          return Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                CupertinoActivityIndicator(),
                                SizedBox(height: 16),
                                Text('Loading exercise image...',
                                    style: TextStyle(color: FitFlexTokens.inkSoft)),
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
                                Icon(Icons.image_not_supported,
                                    size: 64, color: FitFlexTokens.inkSoft),
                                SizedBox(height: 8),
                                Text('Exercise image not available',
                                    style: TextStyle(color: FitFlexTokens.inkSoft)),
                              ],
                            ),
                          );
                        }

                        final imageProvider = hasValidBytes
                            ? MemoryImage(exerciseGifModel.imageBytes!)
                            : NetworkImage(exerciseGifModel.gifUrl!)
                                as ImageProvider;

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
                  width: 40,
                  child: Divider(
                    // indent: 10,
                    thickness: 3,
                  ),
                ),
              ),
            ],
          );
        } else {
          return SizedBox();
        }
      },
    );
  }

  Widget _buildExerciseHeader() {
    final name = widget.exercise?.name ?? widget.editExercise?.name ?? "";
    final muscleGroup = widget.exercise?.muscleGroup ??
        widget.editExercise?.muscleGroup ??
        "";
    final category =
        widget.exercise?.category ?? widget.editExercise?.category;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(FitFlexTokens.space12),
      decoration: BoxDecoration(
        color: FitFlexTokens.card,
        borderRadius: BorderRadius.circular(FitFlexTokens.radiusLg),
        border: Border.all(color: FitFlexTokens.cardBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: FitFlexTokens.iconTile,
            height: FitFlexTokens.iconTile,
            decoration: BoxDecoration(
              color: FitFlexTokens.peachTint,
              borderRadius: BorderRadius.circular(FitFlexTokens.radiusMd),
            ),
            alignment: Alignment.center,
            child: const Icon(Icons.fitness_center_rounded,
                color: FitFlexTokens.peachDeep, size: 22),
          ),
          const SizedBox(width: FitFlexTokens.space12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: FitFlexTokens.titleSm,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (muscleGroup.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(muscleGroup, style: FitFlexTokens.caption),
                ],
              ],
            ),
          ),
          if (category != null) ...[
            const SizedBox(width: FitFlexTokens.space8),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: FitFlexTokens.coralTint,
                borderRadius: BorderRadius.circular(FitFlexTokens.radiusPill),
              ),
              child: Text(
                category,
                style: const TextStyle(
                  color: FitFlexTokens.coralTextDeep,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildExerciseDetails() {
    return Column(
      mainAxisSize: MainAxisSize.max,
      children: [
        _buildExerciseHeader(),
        // if (widget.duration)
        //   _buildDurationField()
        // else
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: _buildSetTable(),
          ),
        ),
      ],
    );
  }
}
