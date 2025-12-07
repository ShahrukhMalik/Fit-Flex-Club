import 'dart:async';
import 'package:bloc_test/bloc_test.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:fit_flex_club/src/features/client_management/presentation/pages/fit_flex_client_workout_history_page.dart';
import 'package:fit_flex_club/src/features/trainer_profile/presentation/pages/fit_flex_trainer_history_page.dart';
import 'package:fit_flex_club/src/features/workout_history/data/models/workout_history_model.dart';
import 'package:fit_flex_club/src/features/workout_history/presentation/bloc/workout_history_bloc.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/exercise_model.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/set_model.dart';
import 'package:fit_flex_club/src/features/client_profile/domain/entities/client_entity.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';

// Mocks
class MockWorkoutHistoryBloc
    extends MockBloc<WorkoutHistoryEvent, WorkoutHistoryState>
    implements WorkoutHistoryBloc {}

class FakeWorkoutHistoryState extends Fake implements WorkoutHistoryState {}

class FakeWorkoutHistoryEvent extends Fake implements WorkoutHistoryEvent {}

class MockFirebaseAuth extends Mock implements FirebaseAuth {}

class MockUser extends Mock implements User {}

void main() {
  setUpAll(() {
    registerFallbackValue(FakeWorkoutHistoryState());
    registerFallbackValue(FakeWorkoutHistoryEvent());
  });

  group('History Integration Tests', () {
    late MockWorkoutHistoryBloc mockWorkoutHistoryBloc;
    late MockFirebaseAuth mockFirebaseAuth;
    late MockUser mockUser;

    setUp(() async {
      mockWorkoutHistoryBloc = MockWorkoutHistoryBloc();
      mockFirebaseAuth = MockFirebaseAuth();
      mockUser = MockUser();

      // Setup GetIt
      await GetIt.I.reset();
      GetIt.I.registerSingleton<FirebaseAuth>(mockFirebaseAuth);

      when(() => mockFirebaseAuth.currentUser).thenReturn(mockUser);
      when(() => mockUser.uid).thenReturn('test_user_id');

      when(() => mockWorkoutHistoryBloc.state)
          .thenReturn(WorkoutHistoryInitial());
    });

    tearDown(() {
      GetIt.I.reset();
    });

    final exercise = ExerciseModel(
      [
        SetModel(
          id: 'set_1',
          targetTime: Duration(minutes: 30),
          actualTime: Duration(minutes: 30),
          exerciseId: 'ex_1',
          targetReps: 0,
        ),
      ],
      id: 'ex_1',
      name: 'Cardio',
      code: 'cardio',
      dayId: 'day_1',
      parameters: {'duration': true},
      instructions: ['Step 1'],
    );

    final historyModel = WorkoutHistoryModel(
      workoutLogDate: DateTime.now(),
      exerciseModels: [exercise],
    );

    testWidgets('Client History Page: Displays duration in minutes',
        (WidgetTester tester) async {
      // Arrange
      final streamController = StreamController<WorkoutHistoryState>();
      whenListen(
        mockWorkoutHistoryBloc,
        streamController.stream,
        initialState: WorkoutHistoryInitial(),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<WorkoutHistoryBloc>(
            create: (context) => mockWorkoutHistoryBloc,
            child: FitFlexClientWorkoutHistoryPage(),
          ),
        ),
      );

      // Pump to trigger initState
      await tester.pump();

      // Emit state
      streamController.add(GetWorkoutHistoryLoading());
      await tester.pump();
      streamController
          .add(GetWorkoutHistoryComplete(workoutHistory: [historyModel]));
      await tester.pump();

      // Pump again for UI updates
      await tester.pumpAndSettle();

      // Act & Assert
      // Verify "Duration(in min)" label exists
      expect(find.text('Duration(in min)'), findsOneWidget);

      // Verify "30 min" is displayed
      expect(find.text('30 min'),
          findsWidgets); // Might appear multiple times (Target/Actual)

      await streamController.close();
    });

    testWidgets('Trainer History Page: Displays duration in minutes',
        (WidgetTester tester) async {
      // Arrange
      final client = ClientEntity(
        id: 'client_1',
        email: 'test@test.com',
        username: 'Test Client',
      );

      // Trainer page also listens to bloc for updates, but it takes histories as input.
      // However, it updates `originalWorkoutHistoryModels` in initState from widget.histories.
      // So it should display data immediately without bloc emission if passed in constructor.
      // Let's check the code:
      // originalWorkoutHistoryModels = widget.histories;
      // _updateWorkoutHistory(_selectedDate.value);
      // So it should work without whenListen if passed in constructor.

      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<WorkoutHistoryBloc>(
            create: (context) => mockWorkoutHistoryBloc,
            child: FitFlexTrainerHistoryPage(
              histories: [historyModel],
              client: client,
            ),
          ),
        ),
      );

      // Pump to trigger initState
      await tester.pump();

      // Act & Assert
      // Verify "Duration(in mins)" label exists
      expect(find.text('Duration(in mins)'), findsOneWidget);

      // Verify "30" is displayed (Trainer page displays just the number)
      expect(find.text('30'), findsWidgets);
    });
  });
}
