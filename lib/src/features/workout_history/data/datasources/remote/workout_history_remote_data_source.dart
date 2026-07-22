import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fit_flex_club/src/core/common/services/service_locator.dart';
import 'package:fit_flex_club/src/core/util/error/exceptions.dart';
import 'package:fit_flex_club/src/features/workout_history/data/models/workout_history_model.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/exercise_model.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/set_model.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/workout_plan_model.dart';
import 'package:injectable/injectable.dart';
import 'package:intl/intl.dart';

abstract class WorkoutHistoryRemoteDataSource {
  ///
  Future<void> logWorkoutHistory({
    required List<SetModel> sets,
    String? clientId,
    required String exerciseId,

  });

  ///
  Future<List<WorkoutHistoryModel>?> getWorkoutHistorySets(
    String? clientUid, [
    String? isTrainer,
  ]);
}

@Singleton(as: WorkoutHistoryRemoteDataSource)
class WorkoutHistoryRemoteDataSourceImpl
    implements WorkoutHistoryRemoteDataSource {
  final FirebaseFirestore db;

  WorkoutHistoryRemoteDataSourceImpl({required this.db});
  @override
  Future<List<WorkoutHistoryModel>> getWorkoutHistorySets(
    String? clientUid, [
    String? isTrainer,
  ]) async {
    try {
      final clientId = getIt<FirebaseAuth>().currentUser?.uid;

      // Reference to the 'Users' collection
      final CollectionReference ref = db.collection('Users');

      // Fetch workout plans for the user
      final workoutHistorySnapshot = await ref
          .doc(clientUid ?? clientId)
          .collection('workoutHistory')
          .get();
      final Map<String, List<ExerciseModel>> groupedByDate = {};

      final List<WorkoutHistoryModel> allWorkoutHistories = [];

      final List<ExerciseModel> exercises = await Future.wait(
        workoutHistorySnapshot.docs.map((exerciseDoc) async {
          final exerciseData = exerciseDoc.data();
          final exerciseModel = ExerciseModel.fromMap(exerciseData);
          return exerciseModel;
        }),
      );

      // Group exercises by `updatedAt` date

      for (final exercise in exercises) {
        if (exercise.updatedAt != null) {
          final String formattedDate = DateFormat('yyyy-MM-dd').format(
            DateTime.fromMillisecondsSinceEpoch(exercise.updatedAt!),
          );
          groupedByDate.putIfAbsent(formattedDate, () => []).add(exercise);
        }
      }

      groupedByDate.forEach((date, exercisesForDate) {
        final DateTime workoutLogDate = DateFormat('yyyy-MM-dd').parse(date);

        allWorkoutHistories.add(
          WorkoutHistoryModel(
            workoutLogDate: workoutLogDate,
            exerciseModels: exercisesForDate,
          ),
        );
      });

      return allWorkoutHistories;
    } on FirebaseException catch (err) {
      throw ServerException(
        errorMessage: err.message ?? "Something went wrong!",
        errorCode: err.code,
      );
    }
  }

  @override
  Future<void> logWorkoutHistory({
    required List<SetModel> sets,
    String? clientId,
    required String exerciseId,

  }) async {
    try {
      ///
      final clientUid = getIt<FirebaseAuth>().currentUser?.uid;

      // Resolve the owner of the plan/history. When a trainer logs on behalf
      // of a client [clientId] is set; otherwise it's the signed-in user.
      final ownerId = clientId ?? clientUid;

      final userDoc = db.collection('Users').doc(ownerId);
      final historyCollection = userDoc.collection('workoutHistory');
      final WriteBatch batch = db.batch();

      final plansSnapshot = await userDoc.collection('workoutPlans').get();
      if (plansSnapshot.docs.isEmpty) {
        throw ServerException(
          errorMessage: "No workout plan found to log against.",
          errorCode: "plan-not-found",
        );
      }

      // Plans store weeks/days/exercises/sets as subcollections, so the plan
      // document alone has no `weeks`. Hydrate the full tree from Firestore
      // before searching for the exercise being logged.
      final planDoc = plansSnapshot.docs.first;
      final workoutPlanModel = await WorkoutPlanModel.fromFirestore(planDoc);

      // Locate the exercise and remember the week/day it lives under so we can
      // write the completion back to the right subcollection document.
      String? targetWeekId;
      String? targetDayId;
      ExerciseModel? targetExercise;
      for (final week in workoutPlanModel.weeks) {
        for (final day in week.days) {
          for (final exercise in day.exercises) {
            if (exercise.id == exerciseId) {
              targetWeekId = week.id;
              targetDayId = day.id;
              targetExercise = exercise;
              break;
            }
          }
          if (targetExercise != null) break;
        }
        if (targetExercise != null) break;
      }

      // The exercise being logged may not exist in the fetched plan
      // (e.g. an inactive plan was selected). Fail with a typed error
      // instead of throwing "Bad state: No element".
      if (targetExercise == null ||
          targetWeekId == null ||
          targetDayId == null) {
        throw ServerException(
          errorMessage: "Couldn't find the exercise to log in your plan.",
          errorCode: "exercise-not-found",
        );
      }

      final completedExercise = targetExercise.copyWith(
        completed: true,
        updatedAt: DateTime.now().millisecondsSinceEpoch,
        sets: sets,
      );

      // Mark the exercise completed in the plan subcollection (without
      // re-embedding a stale `weeks` array into the plan document).
      final exerciseRef = planDoc.reference
          .collection('weeks')
          .doc(targetWeekId)
          .collection('days')
          .doc(targetDayId)
          .collection('exercises')
          .doc(targetExercise.id);

      final exerciseMap = completedExercise.toMap()..remove('sets');
      batch.set(exerciseRef, exerciseMap, SetOptions(merge: true));

      for (final set in sets) {
        batch.set(
          exerciseRef.collection('sets').doc(set.id),
          set.toMap(),
          SetOptions(merge: true),
        );
      }

      // Record the completed exercise in the flat workoutHistory collection.
      batch.set(
        historyCollection.doc(completedExercise.id),
        completedExercise.toMap(),
        SetOptions(
          merge: true,
        ),
      );

      ///
      await batch.commit();
    } on FirebaseException catch (err) {
      throw ServerException(
        errorMessage: err.message ?? "Something went wrong!",
        errorCode: err.code,
      );
    }
  }
}
