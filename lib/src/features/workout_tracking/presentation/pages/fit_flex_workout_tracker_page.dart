import 'package:fit_flex_club/src/core/common/theme/app_tokens.dart';
import 'package:fit_flex_club/src/core/common/widgets/fit_flex_header.dart';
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
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gif/gif.dart';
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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    context.read<GetgifurlCubit>().getExerciseGif(
          widget.exercise.code ?? '',
        );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    if (!mounted) return;
    final bottomInset = RendererBinding
        .instance.renderViews.first.flutterView.viewInsets.bottom;
    setState(() {
      isKeyboardVisible = bottomInset > 0;
    });
  }

  void _confirmExit() {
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

  void _showInstructions() {
    final steps = widget.exercise.instructions!
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    final exerciseName = (widget.exercise.name ?? '').trim();

    // A custom left-aligned dialog rather than the platform default: the iOS
    // CupertinoAlertDialog centers its title/content, which reads poorly for a
    // numbered step list.
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: FitFlexTokens.card,
          surfaceTintColor: Colors.transparent,
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 420,
              maxHeight: MediaQuery.of(context).size.height * 0.7,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 8, 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('How to perform', style: FitFlexTokens.title),
                            if (exerciseName.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                exerciseName.toUpperCase(),
                                style: FitFlexTokens.overline.copyWith(
                                  color: FitFlexTokens.peachTextSoft,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        color: FitFlexTokens.inkSoft,
                        splashRadius: 20,
                        onPressed: () => Navigator.of(dialogContext).pop(),
                      ),
                    ],
                  ),
                ),
                // Steps (scrollable)
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (int i = 0; i < steps.length; i++)
                          Padding(
                            padding: EdgeInsets.only(
                              bottom: i == steps.length - 1
                                  ? 0
                                  : FitFlexTokens.space16,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 26,
                                  height: 26,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: FitFlexTokens.peachTint,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: FitFlexTokens.peachTintBorder,
                                    ),
                                  ),
                                  child: Text(
                                    '${i + 1}',
                                    style: FitFlexTokens.caption.copyWith(
                                      color: FitFlexTokens.peachTextDeep,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: FitFlexTokens.space12),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.only(top: 3),
                                    child: Text(
                                      steps[i],
                                      style: FitFlexTokens.body.copyWith(
                                        color: FitFlexTokens.ink,
                                        height: 1.4,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _confirmExit();
      },
      child: Scaffold(
        backgroundColor: FitFlexTokens.canvas,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FitFlexHeader(
              title: widget.exercise.name ?? 'Workout',
              showBack: true,
              onBack: _confirmExit,
            ),
            if (!isKeyboardVisible) _buildHeroHeader(),
            Expanded(
              child: BlocListener<WorkoutHistoryBloc, WorkoutHistoryState>(
                listener: (context, state) {
                  if (state is LogWorkoutHistoryLoading) {
                    PlatformDialog.showLoadingDialog(
                      context: context,
                      message: "Saving your progress..",
                    );
                  }
                  if (state is LogWorkoutHistoryComplete) {
                    context.pop();
                    context.pop(
                      widget.exercise.copyWith(completed: true),
                    );
                  }
                },
                child: SetTrakerWidget(
                  showSubmit: !isKeyboardVisible,
                  onConfirmExit: () {
                    context.pop(widget.exercise.copyWith(completed: false));
                  },
                  onSubmit: (sets) {
                    context.read<WorkoutHistoryBloc>().add(
                          LogWorkoutHistoryEvent(
                            widget.exercise.copyWith(sets: sets),
                          ),
                        );
                  },
                  sets: widget.exercise.sets,
                  showReps: widget.exercise.parameters?['reps'] ?? false,
                  showTime: widget.exercise.parameters?['duration'] ?? false,
                  showWeight: widget.exercise.parameters?['weight'] ?? false,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroHeader() {
    final hasInstructions = widget.exercise.instructions != null &&
        widget.exercise.instructions!.isNotEmpty;
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      decoration: BoxDecoration(
        color: FitFlexTokens.ink,
        borderRadius: BorderRadius.circular(22),
        boxShadow: FitFlexTokens.softShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              Container(
                color: Colors.white,
                height: 190,
                width: double.infinity,
                child: _buildGif(),
              ),
              if (hasInstructions)
                Positioned(
                  top: 12,
                  right: 12,
                  child: GestureDetector(
                    onTap: _showInstructions,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: FitFlexTokens.ink.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.info_outline_rounded,
                              size: 15, color: FitFlexTokens.onInk),
                          SizedBox(width: 5),
                          Text(
                            'Instructions',
                            style: TextStyle(
                              fontSize: 12,
                              color: FitFlexTokens.onInk,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Day ${widget.day.dayNumber}'
                        '${(widget.exercise.muscleGroup ?? '').isNotEmpty ? ' · ${widget.exercise.muscleGroup}' : ''}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: FitFlexTokens.peach,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.exercise.name ?? '',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: FitFlexTokens.onInk,
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.exercise.category != null &&
                    widget.exercise.category!.isNotEmpty)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: FitFlexTokens.peach,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      widget.exercise.category!,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: FitFlexTokens.peachTextDeep,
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

  Widget _buildGif() {
    return BlocBuilder<GetgifurlCubit, GetgifurlState>(
      builder: (context, state) {
        if (state is GetgifurlLoading) {
          return const Center(child: CupertinoActivityIndicator());
        }
        if (state is GetgifurlError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  state.failures.message ??
                      "Something went wrong, please try again",
                  textAlign: TextAlign.center,
                ),
                TextButton(
                  onPressed: () => context
                      .read<GetgifurlCubit>()
                      .getExerciseGif(widget.exercise.code ?? ''),
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }
        if (state is GetgifurlInstructionsLoaded || state is GetgifurlComplete) {
          final ExerciseGifModel exerciseGifModel =
              state is GetgifurlInstructionsLoaded
                  ? state.exerciseGifModel
                  : (state as GetgifurlComplete).exerciseGifModel;

          final hasValidBytes = exerciseGifModel.imageBytes != null &&
              exerciseGifModel.imageBytes!.isNotEmpty;
          final hasValidUrl = exerciseGifModel.gifUrl != null &&
              exerciseGifModel.gifUrl!.isNotEmpty &&
              Uri.tryParse(exerciseGifModel.gifUrl!)?.hasAbsolutePath == true;

          if (state is GetgifurlInstructionsLoaded && state.imageLoading) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CupertinoActivityIndicator(),
                  SizedBox(height: 16),
                  Text('Loading exercise image...',
                      style: TextStyle(color: Colors.grey)),
                ],
              ),
            );
          }

          if (!hasValidBytes && !hasValidUrl) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.image_not_supported, size: 56, color: Colors.grey),
                  SizedBox(height: 8),
                  Text('Exercise image not available',
                      style: TextStyle(color: Colors.grey)),
                ],
              ),
            );
          }

          final imageProvider = hasValidBytes
              ? MemoryImage(exerciseGifModel.imageBytes!)
              : NetworkImage(exerciseGifModel.gifUrl!) as ImageProvider;

          return Gif(
            useCache: true,
            placeholder: (context) => const CupertinoActivityIndicator(),
            alignment: Alignment.center,
            autostart: Autostart.loop,
            image: imageProvider,
          );
        }
        return const Center(child: CupertinoActivityIndicator());
      },
    );
  }
}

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

  void _updateSets(SetModel set) {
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
    return '${duration.inMinutes} min';
  }

  /// Whether the user has entered actual progress for [set] given the
  /// parameters this exercise tracks.
  bool _isSetDone(SetModel set) {
    if (widget.showWeight && widget.showReps) {
      return (set.actualReps ?? 0) > 0 && (set.actualWeight ?? 0) > 0;
    }
    if (widget.showReps) return (set.actualReps ?? 0) > 0;
    if (widget.showTime) return (set.actualTime ?? Duration.zero).inSeconds > 0;
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ValueListenableBuilder(
            valueListenable: _sets,
            builder: (context, sets, _) {
              if (sets == null) return const SizedBox.shrink();
              final doneCount = sets.where(_isSetDone).length;
              final activeIndex = sets.indexWhere((s) => !_isSetDone(s));
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                itemCount: sets.length + 1,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12, left: 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Set progress',
                            style: TextStyle(
                              fontSize: 13,
                              color: FitFlexTokens.inkSoft,
                            ),
                          ),
                          Text(
                            '$doneCount / ${sets.length} sets',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: FitFlexTokens.ink,
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                  final setIndex = index - 1;
                  return _buildSetCard(
                    sets[setIndex],
                    setIndex,
                    isDone: _isSetDone(sets[setIndex]),
                    isActive: setIndex == activeIndex,
                  );
                },
              );
            },
          ),
        ),
        if (widget.showSubmit)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
            child: _buildPrimaryButton(),
          )
        else
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => FocusScope.of(context).unfocus(),
                style: OutlinedButton.styleFrom(
                  foregroundColor: FitFlexTokens.ink,
                  side: const BorderSide(color: FitFlexTokens.cardBorder),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Text(
                  'Done',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildPrimaryButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _onSubmitPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: FitFlexTokens.peach,
          foregroundColor: FitFlexTokens.ink,
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: const Text(
          'Finish exercise',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Widget _buildSetCard(
    SetModel set,
    int index, {
    required bool isDone,
    required bool isActive,
  }) {
    final Color bg = isDone ? FitFlexTokens.peachTint : FitFlexTokens.card;
    final Color borderColor = isDone
        ? FitFlexTokens.peachTintBorder
        : isActive
            ? FitFlexTokens.peach
            : FitFlexTokens.cardBorder;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: isActive ? 1.5 : 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isDone
                      ? FitFlexTokens.peach
                      : isActive
                          ? FitFlexTokens.peach
                          : FitFlexTokens.neutralSurface,
                ),
                child: isDone
                    ? const Icon(Icons.check_rounded,
                        size: 16, color: FitFlexTokens.ink)
                    : Text(
                        '${index + 1}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: isActive
                              ? FitFlexTokens.ink
                              : FitFlexTokens.neutralText,
                        ),
                      ),
              ),
              const SizedBox(width: 10),
              Text(
                'Set ${index + 1}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: FitFlexTokens.ink,
                ),
              ),
              const Spacer(),
              Text(
                _targetLabel(set),
                style: const TextStyle(
                  fontSize: 12,
                  color: FitFlexTokens.peachTextDeep,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (widget.showWeight)
                _buildInput(
                  label: 'Weight (kg)',
                  keyboardType: TextInputType.number,
                  onChanged: (p0) => _updateSets(
                    set.copyWith(actualWeight: double.tryParse(p0)),
                  ),
                ),
              if (widget.showWeight && widget.showReps)
                const SizedBox(width: 10),
              if (widget.showReps)
                _buildInput(
                  label: 'Reps',
                  keyboardType: TextInputType.number,
                  onChanged: (p0) => _updateSets(
                    set.copyWith(actualReps: int.tryParse(p0)),
                  ),
                ),
              if (widget.showTime)
                _buildInput(
                  label: 'Duration (min)',
                  keyboardType: TextInputType.number,
                  onChanged: (p0) {
                    final input = int.tryParse(p0) ?? 0;
                    _updateSets(
                      set.copyWith(actualTime: Duration(minutes: input)),
                    );
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }

  String _targetLabel(SetModel set) {
    if (widget.showWeight && widget.showReps) {
      return 'Target ${set.targetWeight ?? 0}kg × ${set.targetReps ?? 0}';
    }
    if (widget.showReps) return 'Target ${set.targetReps ?? 0} reps';
    if (widget.showTime) {
      return 'Target ${formatDuration(set.targetTime ?? Duration.zero)}';
    }
    return '';
  }

  Widget _buildInput({
    required String label,
    required TextInputType keyboardType,
    required void Function(String) onChanged,
  }) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: FitFlexTokens.inkSoft,
            ),
          ),
          const SizedBox(height: 6),
          AppTextFields.basicTextField(
            style: const TextStyle(
              color: FitFlexTokens.ink,
              fontWeight: FontWeight.w600,
            ),
            keyboardType: keyboardType,
            onChanged: onChanged,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: FitFlexTokens.peachTintBorder,
                width: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _onSubmitPressed() {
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
          ((isNotComplete ?? false) && (isWeightNotComplete ?? true))) {
        PlatformDialog.showAlertDialog(
          context: context,
          title: "Workout Tracker",
          message: "You haven't updated all your sets, continue to submit ?",
          onConfirm: () => widget.onSubmit(_sets.value!),
          cancelText: 'No',
          confirmText: 'Yes',
        );
      } else if (((isNotReady ?? true) && (isWeightNotReady ?? true)) &&
          !((isNotComplete ?? false) && (isWeightNotComplete ?? true))) {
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
          message: "You haven't updated all your sets, continue to submit ?",
          onConfirm: () => widget.onSubmit(_sets.value!),
          cancelText: 'No',
          confirmText: 'Yes',
        );
      } else if ((isNotReady ?? true) && !(isNotComplete ?? false)) {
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
          message: "You haven't updated your progress, wish to cancel ?",
          onConfirm: () => widget.onConfirmExit(),
          cancelText: 'No',
          confirmText: 'Yes',
        );
      } else {
        widget.onSubmit(_sets.value!);
      }
    }
  }
}
