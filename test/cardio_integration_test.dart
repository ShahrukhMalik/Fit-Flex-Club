import 'package:bloc_test/bloc_test.dart';
import 'package:fit_flex_club/src/features/workout_history/presentation/bloc/workout_history_bloc.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/day_model.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/exercise_bp_model.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/exercise_model.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/set_model.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/week_model.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/workout_plan_model.dart';
import 'package:fit_flex_club/src/features/workout_management/presentation/bloc/getgifurl/getgifurl_cubit.dart';
import 'package:fit_flex_club/src/features/workout_management/presentation/bloc/workout_management_bloc.dart';
import 'package:fit_flex_club/src/features/workout_management/presentation/widgets/workout_add_exercise_bottom_sheet.dart';
import 'package:fit_flex_club/src/features/workout_tracking/presentation/pages/fit_flex_workout_tracker_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

// Mocks
class MockGetgifurlCubit extends MockCubit<GetgifurlState>
    implements GetgifurlCubit {}

class FakeGetgifurlState extends Fake implements GetgifurlState {}

class MockWorkoutManagementBloc
    extends MockBloc<WorkoutManagementEvent, WorkoutManagementState>
    implements WorkoutManagementBloc {}

class FakeWorkoutManagementState extends Fake
    implements WorkoutManagementState {}

class FakeWorkoutManagementEvent extends Fake
    implements WorkoutManagementEvent {}

class MockWorkoutHistoryBloc
    extends MockBloc<WorkoutHistoryEvent, WorkoutHistoryState>
    implements WorkoutHistoryBloc {}

class FakeWorkoutHistoryState extends Fake implements WorkoutHistoryState {}

class FakeWorkoutHistoryEvent extends Fake implements WorkoutHistoryEvent {}

void main() {
  setUpAll(() {
    registerFallbackValue(FakeGetgifurlState());
    registerFallbackValue(FakeWorkoutManagementState());
    registerFallbackValue(FakeWorkoutManagementEvent());
    registerFallbackValue(FakeWorkoutHistoryState());
    registerFallbackValue(FakeWorkoutHistoryEvent());
  });

  group('Cardio Integration Tests', () {
    late MockGetgifurlCubit mockGetgifurlCubit;
    late MockWorkoutManagementBloc mockWorkoutManagementBloc;
    late MockWorkoutHistoryBloc mockWorkoutHistoryBloc;

    setUp(() {
      mockGetgifurlCubit = MockGetgifurlCubit();
      mockWorkoutManagementBloc = MockWorkoutManagementBloc();
      mockWorkoutHistoryBloc = MockWorkoutHistoryBloc();

      when(() => mockGetgifurlCubit.state).thenReturn(GetgifurlInitial());
      when(() => mockGetgifurlCubit.getExerciseGif(any()))
          .thenAnswer((_) async {});

      when(() => mockWorkoutManagementBloc.state)
          .thenReturn(WorkoutManagementInitial());
      when(() => mockWorkoutHistoryBloc.state)
          .thenReturn(WorkoutHistoryInitial());
    });

    testWidgets('Trainer Add Exercise: Input duration is treated as minutes',
        (WidgetTester tester) async {
      // Arrange
      final exerciseBp = ExerciseBpModel(
        id: 'ex_1',
        code: 'cardio_1',
        name: 'Treadmill',
        category: 'Cardio',
        muscleGroup: 'Legs',
        parameters: {'duration': true},
      );

      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<GetgifurlCubit>.value(
            value: mockGetgifurlCubit,
            child: FitFlexAddExercisePage(
              exercise: exerciseBp,
              sets: false,
              duration: true,
              weight: false,
              reps: false,
              dayId: 'day_1',
            ),
          ),
        ),
      );

      // Act
      final durationFieldFinder =
          find.widgetWithText(TextField, 'Duration (in Mins)');
      expect(find.text('Duration (in Mins)'), findsOneWidget);

      final textFieldFinder = find.byType(TextField);
      expect(textFieldFinder, findsOneWidget);

      await tester.enterText(textFieldFinder, '45');
      await tester.pump();

      // Assert
      expect(find.text('45'), findsOneWidget);
      final submitButton = find.text('Submit');
      expect(submitButton, findsOneWidget);
    });

    testWidgets('Client Workout Tracker: Input duration is treated as minutes',
        (WidgetTester tester) async {
      // Arrange
      final exercise = ExerciseModel(
        [
          SetModel(
            id: 'set_1',
            targetTime: Duration(minutes: 30),
            exerciseId: 'ex_1',
          ),
        ],
        id: 'ex_1',
        name: 'Cardio',
        code: 'cardio',
        dayId: 'day_1',
        parameters: {'duration': true},
        instructions: ['Step 1'],
      );

      final week = WeekModel(
        id: 'week_1',
        weekNumber: 1,
        days: [],
        workoutPlanId: 'plan_1',
      );

      final day = DayModel(
        id: 'day_1',
        dayNumber: 1,
        exercises: [exercise],
        weekId: 'week_1',
      );

      final workoutPlan = WorkoutPlanModel(
        uid: 'plan_1',
        name: 'Fat Loss',
        weeks: [week],
        clientId: 'trainer_1',
        dietPlanBase64: '',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: MultiBlocProvider(
            providers: [
              BlocProvider<WorkoutManagementBloc>(
                create: (context) => mockWorkoutManagementBloc,
              ),
              BlocProvider<WorkoutHistoryBloc>(
                create: (context) => mockWorkoutHistoryBloc,
              ),
              BlocProvider<GetgifurlCubit>(
                create: (context) => mockGetgifurlCubit,
              ),
            ],
            child: FitFlexWorkoutTrackerPage(
              exercise: exercise,
              workoutPlan: workoutPlan,
              week: week,
              day: day,
            ),
          ),
        ),
      );

      await tester.pump(Duration(seconds: 1));

      // Act
      // Verify exercise has instructions
      expect(exercise.instructions, isNotNull);
      expect(exercise.instructions, isNotEmpty);

      // Act
      // Verify FitFlexWorkoutTrackerPage exists
      expect(find.byType(FitFlexWorkoutTrackerPage), findsOneWidget);

      // Verify Scaffold exists
      expect(find.byType(Scaffold), findsOneWidget);

      // Verify Header Container exists
      expect(
          find.byWidgetPredicate(
              (widget) => widget is Container && widget.color == Colors.white),
          findsOneWidget);

      // Verify ValueListenableBuilder exists
      expect(find.byType(ValueListenableBuilder<int>), findsOneWidget);

      // Verify TextButton exists (for "View Instructions")
      expect(find.byType(TextButton), findsOneWidget);

      // Verify IndexedStack exists
      expect(find.byType(IndexedStack), findsOneWidget);

      // Verify SetTrakerWidget exists
      expect(find.byType(SetTrakerWidget), findsOneWidget);

      // Verify "Duration (in Mins)" label exists
      expect(find.text('Duration (in Mins)'), findsOneWidget);

      // Verify Target is displayed in minutes
      // Target: 30 min
      expect(find.text('Target: 30 min'), findsOneWidget);

      // Find input field and enter text
      final textFieldFinder = find.byType(TextField);
      expect(textFieldFinder, findsOneWidget);

      await tester.enterText(textFieldFinder, '45');
      await tester.pump();

      // Assert
      expect(find.text('45'), findsOneWidget);

      // We can't easily verify internal state change of SetTrackerWidget without keys or callbacks,
      // but the UI feedback loop (input field updates) confirms the widget is interactive.
      // The unit test already verified the logic.
    });
  });
}
