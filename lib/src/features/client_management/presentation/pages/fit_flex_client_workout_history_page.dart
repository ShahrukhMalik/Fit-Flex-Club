import 'package:fit_flex_club/src/core/common/theme/app_tokens.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fit_flex_club/src/core/common/services/service_locator.dart';
import 'package:fit_flex_club/src/core/common/theme/basic_theme.dart';
import 'package:fit_flex_club/src/core/common/widgets/platfom_loader.dart';
import 'package:fit_flex_club/src/features/workout_history/data/models/workout_history_model.dart';
import 'package:fit_flex_club/src/features/workout_history/presentation/bloc/workout_history_bloc.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/exercise_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:table_calendar/table_calendar.dart';

class FitFlexClientWorkoutHistoryPage extends StatefulWidget {
  static const String route = '/fit-flex-client-history';

  const FitFlexClientWorkoutHistoryPage({super.key});
  @override
  _FitFlexClientWorkoutHistoryPageState createState() =>
      _FitFlexClientWorkoutHistoryPageState();
}

class _FitFlexClientWorkoutHistoryPageState
    extends State<FitFlexClientWorkoutHistoryPage> {
  late PageController _dateController;
  final ValueNotifier<DateTime?> _selectedDate = ValueNotifier(null);

  List<WorkoutHistoryModel?>? originalWorkoutHistoryModels;

  final ValueNotifier<List<ExerciseModel?>?> _workoutHistoryModelsDateWise =
      ValueNotifier(null);

  String formatDuration(Duration duration) {
    return '${duration.inMinutes} min';
  }

  String getDurationUnit(Duration duration) {
    return 'min';
  }

  final List<DateTime> _dates = List.generate(
    30,
    (index) => DateTime.now().subtract(Duration(days: index)),
  );

  void _updateWorkoutHistory(DateTime? selectedDay) {
    if (selectedDay == null) {
      // If no date is selected, reset the workout history
      // _workoutHistoryModelsDateWise.value = originalWorkoutHistoryModels;
      return;
    }

    final existingList = originalWorkoutHistoryModels;

    // Filter the list to find exercises for the selected date
    final filteredExercises = existingList?.where((element) {
      final workoutDate = element?.workoutLogDate;
      final selectedDate = _selectedDate.value;

      if (workoutDate == null || selectedDate == null) {
        return false;
      }

      // Compare year, month, and day for equality
      return workoutDate.year == selectedDate.year &&
          workoutDate.month == selectedDate.month &&
          workoutDate.day == selectedDate.day;
    }).toList(); // Convert the iterable to a list

    // Assign the exercises for the selected date, or an empty list if none found
    _workoutHistoryModelsDateWise.value = filteredExercises?.isNotEmpty == true
        ? filteredExercises?.first?.exerciseModels
        : [];
  }

  @override
  void initState() {
    super.initState();
    _selectedDate.value = DateTime.now();
    context.read<WorkoutHistoryBloc>().add(
          GetWorkoutHistoryEvent(
            cliendId: getIt<FirebaseAuth>().currentUser?.uid,
          ),
        );
    _dateController = PageController(
      initialPage: 0,
      viewportFraction: 0.2,
    );
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;
    return Scaffold(
      backgroundColor: FitFlexTokens.surface,
      // appBar: PreferredSize(
      //   preferredSize: Size.fromHeight(
      //     kToolbarHeight, // default fallback
      //   ),
      //   child: LayoutBuilder(
      //     builder: (context, constraints) {
      //       // Build your widget
      //       final child = _buildDateSelector();

      //       // Use IntrinsicHeight to let it size itself
      //       return IntrinsicHeight(child: child);
      //     },
      //   ),
      // ),
      body: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          _buildDateSelector(),
          // ,
          Expanded(
            child: BlocListener<WorkoutHistoryBloc, WorkoutHistoryState>(
              listener: (context, state) {
                if (state is GetWorkoutHistoryLoading) {}
                if (state is GetWorkoutHistoryComplete) {
                  originalWorkoutHistoryModels = state.workoutHistory;
                  _updateWorkoutHistory(_selectedDate.value);
                }
              },
              child: ValueListenableBuilder(
                valueListenable: _workoutHistoryModelsDateWise,
                builder: (context, histories, child) {
                  if (histories == null) {
                    return SingleChildScrollView(
                      child: Column(
                        children: List.generate(
                          6,
                          (index) => Padding(
                            padding: const EdgeInsets.all(10),
                            child: PlatformLoader().buildLoader(
                              type: LoaderType.shimmer,
                              height: 100,
                            ),
                          ),
                        ),
                      ),
                    );
                  } else if (histories.isEmpty) {
                    return Center(
                      child: Text(
                        'No workouts found for this date.',
                        style: TextStyle(color: Colors.black87),
                      ),
                    );
                  } else {
                    return Padding(
                      padding: const EdgeInsets.all(10),
                      child: ListView.builder(
                        itemCount: histories.length,
                        padding: EdgeInsets.zero,
                        shrinkWrap: true,
                        itemBuilder: (context, index) {
                          final exercise = histories[index];
                          if (exercise == null) return const SizedBox.shrink();
                          return _buildHistoryCard(exercise, index);
                        },
                      ),
                    );
                  }
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _numStr(num? v) {
    if (v == null) return '0';
    return v == v.roundToDouble() ? v.toInt().toString() : v.toString();
  }

  bool _tracks(ExerciseModel ex, String key) => ex.parameters?[key] == true;

  double _setCompletion(ExerciseModel ex, dynamic set) {
    final ratios = <double>[];
    if (_tracks(ex, 'reps') && (set.targetReps ?? 0) > 0) {
      ratios.add((set.actualReps ?? 0) / set.targetReps);
    }
    if (_tracks(ex, 'weight') && (set.targetWeight ?? 0) > 0) {
      ratios.add((set.actualWeight ?? 0) / set.targetWeight);
    }
    if (_tracks(ex, 'duration') && (set.targetTime?.inSeconds ?? 0) > 0) {
      ratios.add((set.actualTime?.inSeconds ?? 0) / set.targetTime.inSeconds);
    }
    if (ratios.isEmpty) return 0;
    final avg = ratios.reduce((a, b) => a + b) / ratios.length * 100;
    return avg.clamp(0, 100).toDouble();
  }

  String _setActual(ExerciseModel ex, dynamic set) {
    if (_tracks(ex, 'weight') && _tracks(ex, 'reps')) {
      return '${_numStr(set.actualWeight)}kg × ${set.actualReps ?? 0}';
    }
    if (_tracks(ex, 'reps')) return '${set.actualReps ?? 0} reps';
    if (_tracks(ex, 'duration')) {
      return '${(set.actualTime ?? Duration.zero).inMinutes} min';
    }
    if (_tracks(ex, 'weight')) return '${_numStr(set.actualWeight)}kg';
    return '';
  }

  Widget _buildHistoryCard(ExerciseModel exercise, int index) {
    final sets = exercise.sets;
    final overall = sets.isEmpty
        ? 0.0
        : sets.map((s) => _setCompletion(exercise, s)).reduce((a, b) => a + b) /
            sets.length;
    final isDurationOnly = _tracks(exercise, 'duration') &&
        !_tracks(exercise, 'weight') &&
        !_tracks(exercise, 'reps');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: FitFlexTokens.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: FitFlexTokens.cardBorder, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: FitFlexTokens.peachTint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  isDurationOnly
                      ? Icons.timer_outlined
                      : Icons.fitness_center_rounded,
                  color: FitFlexTokens.peachDeep,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      exercise.name ?? '',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: FitFlexTokens.ink,
                      ),
                    ),
                    if ((exercise.muscleGroup ?? '').isNotEmpty)
                      Text(
                        exercise.muscleGroup!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: FitFlexTokens.peachTextSoft,
                        ),
                      ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: FitFlexTokens.peachTint,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.verified_rounded,
                        size: 14, color: FitFlexTokens.peachTextDeep),
                    const SizedBox(width: 3),
                    Text(
                      '${overall.round()}%',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: FitFlexTokens.peachTextDeep,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Container(height: 1, color: FitFlexTokens.cardBorder),
          ),
          ...sets.asMap().entries.map((entry) {
            final i = entry.key;
            final set = entry.value;
            final pct = _setCompletion(exercise, set).round();
            final done = pct > 0;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: done
                          ? FitFlexTokens.peach
                          : FitFlexTokens.neutralSurface,
                    ),
                    child: Icon(
                      done ? Icons.check_rounded : Icons.remove_rounded,
                      size: 14,
                      color: done
                          ? FitFlexTokens.ink
                          : FitFlexTokens.neutralText,
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 46,
                    child: Text(
                      'Set ${i + 1}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: FitFlexTokens.ink,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      _setActual(exercise, set),
                      style: const TextStyle(
                        fontSize: 13,
                        color: FitFlexTokens.inkSoft,
                      ),
                    ),
                  ),
                  Text(
                    '$pct%',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: pct >= 100
                          ? FitFlexTokens.peachTextDeep
                          : FitFlexTokens.coralTextDeep,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildDateSelector() {
    return Container(
      color: FitFlexTokens.ink,
      child: SafeArea(
        child: Container(
          // padding: EdgeInsets.only(top: 60, bottom: 10, left: 20, right: 20),
          // margin: EdgeInsets.only(top: 0, bottom: 10, left: 0, right: 0),
          decoration: BoxDecoration(
            color: FitFlexTokens.ink,
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(50),
              bottomRight: Radius.circular(50),
            ),
          ),
          child: ValueListenableBuilder(
              valueListenable: _selectedDate,
              builder: (context, selectedDate, _) {
                return TableCalendar(
                  calendarBuilders: CalendarBuilders(),
                  onDaySelected: (selectedDay, focusedDay) {
                    // print(selectedDay);
                    _selectedDate.value = selectedDay;
                    _updateWorkoutHistory(selectedDay);
                  },
                  headerVisible: true,
                  weekNumbersVisible: true,
                  selectedDayPredicate: (day) => isSameDay(day, selectedDate),
                  startingDayOfWeek: StartingDayOfWeek.monday,
                  calendarStyle: CalendarStyle(
                    tablePadding: EdgeInsets.all(10),
                    todayDecoration: BoxDecoration(
                      color: FitFlexTokens.peachDeep,
                      shape: BoxShape.circle,
                    ),
                    todayTextStyle: TextStyle(
                      color: FitFlexTokens.ink,
                    ),
                    selectedDecoration: BoxDecoration(
                      color: FitFlexTokens.coral,
                      shape: BoxShape.circle,
                    ),
                    selectedTextStyle: TextStyle(
                      color: FitFlexTokens.onStrong,
                    ),
                    weekendTextStyle: TextStyle(
                      color: FitFlexTokens.red,
                    ),
                    defaultTextStyle: TextStyle(
                      color: FitFlexTokens.surface,
                    ),
                    defaultDecoration: BoxDecoration(
                        // color: FitFlexTokens.surface,
                        ),
                    outsideDaysVisible: false,
                  ),
                  headerStyle: HeaderStyle(
                    formatButtonVisible: false,
                    leftChevronIcon: Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: FitFlexTokens.ink,
                    ),
                    rightChevronIcon: Icon(
                      Icons.arrow_forward_ios_rounded,
                      color: FitFlexTokens.ink,
                    ),
                    titleCentered: true,
                    titleTextStyle: TextStyle(
                      color: FitFlexTokens.ink,
                      fontSize: 20,
                    ),
                    decoration: BoxDecoration(
                      color: FitFlexTokens.peachSoft,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(50),
                        topRight: Radius.circular(50),
                      ),
                    ),
                  ),
                  calendarFormat: CalendarFormat.week,
                  firstDay: DateTime.utc(2010, 10, 16),
                  lastDay: DateTime.utc(2030, 3, 14),
                  focusedDay: selectedDate ?? DateTime.now(),
                );
              }),
        ),
      ),
    );
  }

  Widget _buildProgressRow(
      String label, num? target, num? actual, double? progress) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '$label: ${actual ?? '-'} / ${target ?? '-'}',
            style: TextStyle(fontSize: 16),
          ),
          Text(
            progress != null ? '${progress.toStringAsFixed(1)}%' : 'N/A',
            style: TextStyle(fontSize: 16, color: Colors.blueGrey),
          ),
        ],
      ),
    );
  }
}

Widget _buildExerciseCard(
  String name,
  List<WorkoutSet> sets,
  IconData icon,
) {
  return Card(
    color: FitFlexTokens.peach,
    elevation: 4,
    margin: EdgeInsets.only(bottom: 16),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(30),
    ),
    child: Padding(
      padding: EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: FitFlexTokens.surface,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon,
                    color: FitFlexTokens.redDeep, size: 24),
              ),
              SizedBox(width: 12),
              Text(
                name,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[800],
                ),
              ),
            ],
          ),
          SizedBox(height: 16),
          ...sets.map((set) => _buildSetRow(set)),
        ],
      ),
    ),
  );
}

Widget _buildCardioCard(
  String name, {
  required String duration,
  required String distance,
  required IconData icon,
}) {
  return Card(
    color: FitFlexTokens.peach,
    elevation: 4,
    shadowColor: FitFlexTokens.red,
    margin: EdgeInsets.only(bottom: 16),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(30),
    ),
    child: Padding(
      padding: EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.red[50],
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: Colors.red[700], size: 24),
              ),
              SizedBox(width: 12),
              Text(
                name,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[800],
                ),
              ),
            ],
          ),
          SizedBox(height: 16),
          Divider(color: FitFlexTokens.surface, thickness: 1),
          SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _buildCardioMetric('Duration', duration),
              ),
              Expanded(
                child: _buildCardioMetric('Distance', distance),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

Widget _buildSetRow(WorkoutSet set) {
  final completionPercentage =
      set.completionPercentage.clamp(0, 100).toStringAsFixed(1);

  return Padding(
    padding: EdgeInsets.symmetric(vertical: 8),
    child: Row(
      children: [
        // Icon for completion
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: completionPercentage == '100.0'
                ? Colors.green[100]
                : FitFlexTokens.coral.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Center(
            child: Icon(
              completionPercentage == '100.0' ? Icons.check : Icons.timelapse,
              size: 18,
              color: completionPercentage == '100.0'
                  ? Colors.green[700]
                  : FitFlexTokens.ink,
            ),
          ),
        ),
        SizedBox(width: 12),

        // Reps completed
        Text(
          '${set.reps}/${set.targetReps} Reps',
          style: TextStyle(
            color: Colors.grey[800],
            fontWeight: FontWeight.w500,
          ),
        ),

        Spacer(),

        // Percentage of completion
        Text(
          '$completionPercentage%',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: completionPercentage == '100.0'
                ? Colors.green[700]
                : FitFlexTokens.redDeep,
          ),
        ),
      ],
    ),
  );
}

Widget _buildCardioMetric(String label, String value) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: TextStyle(
          color: Colors.grey[600],
          fontSize: 14,
        ),
      ),
      SizedBox(height: 4),
      Text(
        value,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: Colors.grey[800],
        ),
      ),
    ],
  );
}

class WorkoutSet {
  final int reps; // Actual reps done
  final int targetReps; // Target reps to be performed
  final double? weight;
  WorkoutSet({
    required this.reps,
    required this.targetReps,
    this.weight,
  });
  double get completionPercentage => (reps / targetReps) * 100;
}
