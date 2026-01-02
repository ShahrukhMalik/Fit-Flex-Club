import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:fit_flex_club/src/core/util/error/exceptions.dart';
import 'package:fit_flex_club/src/core/db/fit_flex_local_db.dart';
import 'package:fit_flex_club/src/features/client_profile/data/datasources/local/tables/client_table.dart';
import 'package:fit_flex_club/src/features/workout_history/data/datasources/local/tables/workout_history_set_table.dart';
import 'package:fit_flex_club/src/features/workout_management/data/datasources/local/tables/exercise_bp_table.dart';
import 'package:fit_flex_club/src/features/workout_management/data/datasources/local/workout_plan_management_localdatabase.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/exercise_bp_model.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/set_model.dart';
import 'package:fit_flex_club/src/features/workout_management/data/datasources/local/tables/day_table.dart';
import 'package:fit_flex_club/src/features/workout_management/data/datasources/local/tables/exercise_table.dart';
import 'package:fit_flex_club/src/features/workout_management/data/datasources/local/tables/set_table.dart';
import 'package:fit_flex_club/src/features/workout_management/data/datasources/local/tables/week_table.dart';
import 'package:fit_flex_club/src/features/workout_management/data/datasources/local/tables/workout_plan_table.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/exercise_model.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/workout_plan_model.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:uuid_v4/uuid_v4.dart';
part 'workout_plan_dao.g.dart';

@DriftAccessor(tables: [
  WorkoutPlans,
  Weeks,
  Days,
  WorkoutPlanExercise,
  ExerciseSets,
  BaseExercise,
  Clients,
  WorkoutHistorySet
])
@singleton
class WorkoutPlanDao extends DatabaseAccessor<AppDatabase>
    with _$WorkoutPlanDaoMixin {
  WorkoutPlanDao(super.attachedDatabase);

  Future<void> updateWorkoutPlan(WorkoutPlanModel workoutPlan) async {
    try {
      await transaction(() async {
        // 1. Update the WorkoutPlan details
        await (update(workoutPlans)
              ..where((tbl) => tbl.uid.equals(workoutPlan.uid)))
            .write(
          WorkoutPlansCompanion(
            name: Value(workoutPlan.name),
            updatedAt: Value(
              workoutPlan.updatedAt ?? DateTime.now().millisecondsSinceEpoch,
            ),
            dietPlanBase64: Value(workoutPlan.dietPlanBase64),
          ),
        );

        // 2. Get all day IDs for this workout plan
        final allDayIds = workoutPlan.weeks
            .expand((week) => week.days)
            .map((day) => day.id)
            .toList();

        // 3. Fetch existing exercises and sets for comparison
        final existingExercises = allDayIds.isEmpty
            ? <WorkoutPlanExerciseData>[]
            : await (select(workoutPlanExercise)
                  ..where((tbl) => tbl.dayId.isIn(allDayIds)))
                .get();

        final existingExerciseIds = existingExercises.map((e) => e.id).toList();

        final existingSets = existingExerciseIds.isEmpty
            ? <ExerciseSet>[]
            : await (select(exerciseSets)
                  ..where((tbl) => tbl.exerciseId.isIn(existingExerciseIds)))
                .get();

        // 4. Collect updated IDs
        final updatedExerciseIds = workoutPlan.weeks
            .expand((week) => week.days)
            .expand((day) => day.exercises)
            .where((e) => e.id != null)
            .map((e) => e.id!)
            .toSet();

        final updatedSetIds = workoutPlan.weeks
            .expand((week) => week.days)
            .expand((day) => day.exercises)
            .expand((exercise) => exercise.sets)
            .map((set) => set.id)
            .toSet();

        // 5. Collect items to delete
        final exerciseIdsToDelete = existingExercises
            .where((e) => !updatedExerciseIds.contains(e.id))
            .map((e) => e.id)
            .toList();

        final setIdsToDelete = existingSets
            .where((s) => !updatedSetIds.contains(s.id))
            .map((s) => s.id)
            .toList();

        // 6. Batch delete removed sets and exercises
        if (setIdsToDelete.isNotEmpty) {
          await (delete(exerciseSets)
                ..where((tbl) => tbl.id.isIn(setIdsToDelete)))
              .go();
        }
        if (exerciseIdsToDelete.isNotEmpty) {
          await (delete(workoutPlanExercise)
                ..where((tbl) => tbl.id.isIn(exerciseIdsToDelete)))
              .go();
        }

        // 7. Collect new/updated exercises and sets for batch upsert
        final exercisesToUpsert = <WorkoutPlanExerciseCompanion>[];
        final setsToUpsert = <ExerciseSetsCompanion>[];
        final now = DateTime.now().millisecondsSinceEpoch;

        for (final week in workoutPlan.weeks) {
          for (final day in week.days) {
            for (int i = 0; i < day.exercises.length; i++) {
              final exercise = day.exercises[i];
              exercisesToUpsert.add(
                WorkoutPlanExerciseCompanion(
                  dayId: Value(day.id),
                  code: Value(exercise.code!),
                  id: Value(exercise.id!),
                  exerciseOrder: Value(i + 1),
                  clientId: exercise.clientId != null
                      ? Value(exercise.clientId)
                      : Value.absent(),
                  completed: Value(exercise.completed ?? false),
                  updatedAt: Value(now),
                ),
              );

              for (int j = 0; j < exercise.sets.length; j++) {
                final set = exercise.sets[j];
                setsToUpsert.add(
                  ExerciseSetsCompanion(
                    exerciseId: Value(exercise.id!),
                    targetReps: Value(set.targetReps),
                    targetWeight: Value(set.targetWeight),
                    targetDistance: Value(set.targetDistance),
                    targetTime: Value(set.targetTime?.inSeconds),
                    id: Value(set.id),
                    updatedAt: Value(now),
                    setNumber: Value(j + 1),
                    clientId: set.clientId != null
                        ? Value(set.clientId)
                        : Value.absent(),
                  ),
                );
              }
            }
          }
        }

        // 8. Batch upsert exercises and sets
        await batch((batch) {
          if (exercisesToUpsert.isNotEmpty) {
            batch.insertAllOnConflictUpdate(
                workoutPlanExercise, exercisesToUpsert);
          }
          if (setsToUpsert.isNotEmpty) {
            batch.insertAllOnConflictUpdate(exerciseSets, setsToUpsert);
          }
        });
      });
    } catch (e) {
      print('Error updating workout plan: $e');
      rethrow;
    }
  }

  Future<List<int>> insertExerciseBps(List<ExerciseBpModel> exercisesBp) async {
    final insertedIds = <int>[];

    try {
      await batch((batch) {
        batch.insertAll(
          baseExercise,
          exercisesBp.map((exercise) {
            final parameters = exercise.parameters ?? {};
            return BaseExerciseCompanion(
              id: Value(exercise.id ?? UUIDv4().toString()),
              code: exercise.code == null
                  ? Value.absent()
                  : Value(exercise.code!),
              category: exercise.category == null
                  ? Value.absent()
                  : Value(exercise.category!),
              muscleGroup: exercise.muscleGroup == null
                  ? Value.absent()
                  : Value(exercise.muscleGroup!),
              name: exercise.name == null
                  ? Value.absent()
                  : Value(exercise.name!),
              reps: parameters['reps'] == null
                  ? Value.absent()
                  : Value(parameters['reps']),
              duration: parameters['duration'] == null
                  ? Value.absent()
                  : Value(parameters['duration']),
              weight: parameters['weight'] == null
                  ? Value.absent()
                  : Value(parameters['weight']),
              createdAt: Value(DateTime.now().millisecondsSinceEpoch),
              instructions: exercise.instructions != null
                  ? Value(
                      exercise.instructions!.join(
                        '-/-',
                      ),
                    )
                  : Value.absent(),
            );
          }).toList(),
        );
      });
    } catch (e) {
      print('Error inserting ExerciseBp: $e');
      rethrow;
    }

    return insertedIds;
  }

  // Future<List<int>> insertExerciseBps(List<ExerciseBpModel> exercisesBp) async {
  //   final insertedIds = <int>[];

  //   try {
  //     for (final exercise in exercisesBp) {
  //       // Ensure exerciseBp.parameters is not null, and provide a default empty map if it is.
  //       final parameters = exercise.parameters ?? {};

  //       // Extract values safely from the parameters map
  //       final reps = parameters['reps'];
  //       final duration = parameters['duration'];
  //       final weight = parameters['weight'];

  //       // Insert the exercise
  //       final id = await into(baseExercise).insert(
  //         BaseExerciseCompanion(
  //                       gifUrl: exercise.gifUrl != null
  //                 ? Value(exercise.gifUrl!)
  //                 : Value.absent(),
  //           id: Value(exercise.id ?? UUIDv4().toString()),
  //           code:
  //               exercise.code == null ? Value.absent() : Value(exercise.code!),
  //           category: exercise.category == null
  //               ? Value.absent()
  //               : Value(exercise.category!),
  //           muscleGroup: exercise.muscleGroup == null
  //               ? Value.absent()
  //               : Value(exercise.muscleGroup!),
  //           name:
  //               exercise.name == null ? Value.absent() : Value(exercise.name!),
  //           reps: reps == null ? Value.absent() : Value(reps),
  //           duration: duration == null ? Value.absent() : Value(duration),
  //           weight: weight == null ? Value.absent() : Value(weight),
  //           createdAt: Value(DateTime.now().millisecondsSinceEpoch),
  //         ),
  //       );

  //       insertedIds.add(id);
  //     }
  //     return insertedIds;
  //   } catch (e) {
  //     print('Error inserting ExerciseBp: $e');
  //     rethrow;
  //   }
  // }

  Future<List<BaseExerciseData>> getAllExercises() async {
    try {
      // Fetch all exercises from the database
      final exercisesList = await select(baseExercise).get();

      return exercisesList;
    } catch (e) {
      print('Error fetching exercises: $e');
      rethrow;
    }
  }

  //
  Future<List<int>> insertWorkoutPlans(
    List<WorkoutPlanModel> workoutPlans,
  ) async {
    final insertedIds = <int>[];

    for (final workoutPlan in workoutPlans) {
      final workoutPlanId = await insertWorkoutPlan(workoutPlan);
      // insertedIds.add(workoutPlanId);
    }

    return insertedIds;
  }

  //
  Future<int?> insertWorkoutPlan(WorkoutPlanModel workoutPlan) async {
    try {
      // Insert the WorkoutPlan first (single operation)
      final workoutPlanId = await into(workoutPlans).insert(
        WorkoutPlansCompanion(
          uid: Value(workoutPlan.uid),
          name: Value(workoutPlan.name),
          createdAt: Value(DateTime.now().millisecondsSinceEpoch),
          dietPlanBase64: Value(workoutPlan.dietPlanBase64),
        ),
      );

      // If this is a client-assigned plan, skip nested inserts
      if (workoutPlan.clientId != null) return Future.value(0);

      // Collect all data upfront for batch insert
      final weeksCompanions = <WeeksCompanion>[];
      final daysCompanions = <DaysCompanion>[];
      final exercisesCompanions = <WorkoutPlanExerciseCompanion>[];
      final setsCompanions = <ExerciseSetsCompanion>[];

      for (final week in workoutPlan.weeks) {
        weeksCompanions.add(
          WeeksCompanion(
            clientId:
                week.clientId != null ? Value(week.clientId) : Value.absent(),
            workoutPlanId: Value(workoutPlan.uid),
            weekNumber: Value(week.weekNumber),
            id: Value(week.id),
          ),
        );

        for (final day in week.days) {
          daysCompanions.add(
            DaysCompanion(
              clientId:
                  day.clientId != null ? Value(day.clientId) : Value.absent(),
              weekId: Value(week.id),
              dayNumber: Value(day.dayNumber),
              id: Value(day.id),
            ),
          );

          for (int exerciseIndex = 0;
              exerciseIndex < day.exercises.length;
              exerciseIndex++) {
            final exercise = day.exercises[exerciseIndex];
            exercisesCompanions.add(
              WorkoutPlanExerciseCompanion(
                clientId: exercise.clientId != null
                    ? Value(exercise.clientId)
                    : Value.absent(),
                completed: Value(exercise.completed ?? false),
                updatedAt: Value(exercise.updatedAt),
                exerciseOrder: Value(exerciseIndex + 1),
                dayId: Value(day.id),
                code: Value(exercise.code!),
                id: Value(exercise.id!),
              ),
            );

            for (int setIndex = 0;
                setIndex < exercise.sets.length;
                setIndex++) {
              final set = exercise.sets[setIndex];
              setsCompanions.add(
                ExerciseSetsCompanion(
                  clientId: set.clientId != null
                      ? Value(set.clientId)
                      : Value.absent(),
                  exerciseId: Value(exercise.id!),
                  targetReps: Value(set.targetReps),
                  targetWeight: Value(set.targetWeight),
                  targetDistance: Value(set.targetDistance),
                  targetTime: Value(set.targetTime?.inSeconds),
                  id: Value(set.id),
                  setNumber: Value(setIndex + 1),
                ),
              );
            }
          }
        }
      }

      // Batch insert all data (4 operations instead of N×M×O×P)
      await batch((batch) {
        if (weeksCompanions.isNotEmpty) {
          batch.insertAll(weeks, weeksCompanions);
        }
        if (daysCompanions.isNotEmpty) {
          batch.insertAll(days, daysCompanions);
        }
        if (exercisesCompanions.isNotEmpty) {
          batch.insertAll(workoutPlanExercise, exercisesCompanions);
        }
        if (setsCompanions.isNotEmpty) {
          batch.insertAll(exerciseSets, setsCompanions);
        }
      });

      return workoutPlanId;
    } catch (err) {
      print(err);
    }
    return null;
  }

  Future<void> deleteWorkoutPlan(WorkoutPlanModel workoutPlan) async {
    try {
      final workoutPlanId = workoutPlan.uid;

      await transaction(() async {
        // Update client's workout plan name if this is an assigned plan
        if (workoutPlan.clientId != null) {
          await (update(clients)
                ..where((tbl) => tbl.id.equals(workoutPlan.clientId!)))
              .write(
            ClientsCompanion(
              currentWorkoutPlanName: Value(null),
            ),
          );
        }

        // Delete all related entities in correct order (children first, then parents)
        // This ensures referential integrity and prevents orphaned records

        // 1. First, collect all IDs we need to delete
        final allDayIds = workoutPlan.weeks
            .expand((week) => week.days)
            .map((day) => day.id)
            .toList();

        final allExerciseIds = workoutPlan.weeks
            .expand((week) => week.days)
            .expand((day) => day.exercises)
            .where((exercise) => exercise.id != null)
            .map((exercise) => exercise.id!)
            .toList();

        // 2. Delete sets (deepest children first)
        if (allExerciseIds.isNotEmpty) {
          await (delete(exerciseSets)
                ..where((tbl) => tbl.exerciseId.isIn(allExerciseIds)))
              .go();
        }

        // 3. Delete exercises
        if (allDayIds.isNotEmpty) {
          await (delete(workoutPlanExercise)
                ..where((tbl) => tbl.dayId.isIn(allDayIds)))
              .go();
        }

        // 4. Delete days
        final allWeekIds = workoutPlan.weeks.map((week) => week.id).toList();
        if (allWeekIds.isNotEmpty) {
          await (delete(days)..where((tbl) => tbl.weekId.isIn(allWeekIds)))
              .go();
        }

        // 5. Delete weeks
        await (delete(weeks)
              ..where((tbl) => tbl.workoutPlanId.equals(workoutPlanId)))
            .go();

        // 6. Delete the workout plan itself (parent last)
        await (delete(workoutPlans)
              ..where((tbl) => tbl.uid.equals(workoutPlanId)))
            .go();
      });
    } catch (err) {
      rethrow;
    }
  }

  //
  Future<int> assignWorkoutPlan(WorkoutPlanModel workoutPlan) async {
    try {
      // Update client assigned workout plan name
      await (update(clients)
            ..where((tbl) => tbl.id.equals(workoutPlan.clientId!)))
          .write(
        ClientsCompanion(
          currentWorkoutPlanName: Value(workoutPlan.name),
        ),
      );

      // Insert the WorkoutPlan into the workoutPlans table
      final workoutPlanId = await into(workoutPlans).insert(
        WorkoutPlansCompanion(
          clientId: Value(workoutPlan.clientId),
          uid: Value(workoutPlan.uid),
          name: Value(workoutPlan.name),
          createdAt: Value(DateTime.now().millisecondsSinceEpoch),
          dietPlanBase64: Value(workoutPlan.dietPlanBase64),
        ),
      );

      // Collect all data upfront for batch insert
      final weeksCompanions = <WeeksCompanion>[];
      final daysCompanions = <DaysCompanion>[];
      final exercisesCompanions = <WorkoutPlanExerciseCompanion>[];
      final setsCompanions = <ExerciseSetsCompanion>[];

      for (final week in workoutPlan.weeks) {
        weeksCompanions.add(
          WeeksCompanion(
            clientId: Value(week.clientId),
            workoutPlanId: Value(workoutPlan.uid),
            weekNumber: Value(week.weekNumber),
            id: Value(week.id),
          ),
        );

        for (final day in week.days) {
          daysCompanions.add(
            DaysCompanion(
              weekId: Value(week.id),
              dayNumber: Value(day.dayNumber),
              id: Value(day.id),
              clientId: Value(day.clientId),
            ),
          );

          for (int exerciseIndex = 0;
              exerciseIndex < day.exercises.length;
              exerciseIndex++) {
            final exercise = day.exercises[exerciseIndex];
            exercisesCompanions.add(
              WorkoutPlanExerciseCompanion(
                clientId: exercise.clientId != null
                    ? Value(exercise.clientId)
                    : Value.absent(),
                completed: Value(exercise.completed ?? false),
                updatedAt: Value(exercise.updatedAt),
                exerciseOrder: Value(exerciseIndex + 1),
                dayId: Value(day.id),
                code: Value(exercise.code!),
                id: Value(exercise.id!),
              ),
            );

            for (int setIndex = 0;
                setIndex < exercise.sets.length;
                setIndex++) {
              final set = exercise.sets[setIndex];
              setsCompanions.add(
                ExerciseSetsCompanion(
                  clientId: Value(set.clientId),
                  exerciseId: Value(exercise.id!),
                  targetReps: Value(set.targetReps),
                  targetWeight: Value(set.targetWeight),
                  targetDistance: Value(set.targetDistance),
                  targetTime: Value(set.targetTime?.inSeconds),
                  id: Value(set.id),
                  setNumber: Value(setIndex + 1),
                ),
              );
            }
          }
        }
      }

      // Batch insert all data (4 operations instead of N×M×O×P)
      await batch((batch) {
        if (weeksCompanions.isNotEmpty) {
          batch.insertAll(weeks, weeksCompanions);
        }
        if (daysCompanions.isNotEmpty) {
          batch.insertAll(days, daysCompanions);
        }
        if (exercisesCompanions.isNotEmpty) {
          batch.insertAll(workoutPlanExercise, exercisesCompanions);
        }
        if (setsCompanions.isNotEmpty) {
          batch.insertAll(exerciseSets, setsCompanions);
        }
      });

      return workoutPlanId;
    } catch (e) {
      throw CacheException(
        errorMessage: e.toString(),
        errorCode: 'ASSIGN_WORKOUT_PLAN_ERROR',
      );
    }
  }

  //
  Future<int> updateExercise(ExerciseModel exerciseModel) async {
    final updatedExercise = WorkoutPlanExerciseCompanion(
      code: exerciseModel.code == null
          ? const Value.absent()
          : Value(exerciseModel.code!),
    );

    return (update(workoutPlanExercise)
          ..where(
            (exercise) => exercise.id.equals(
              exerciseModel.id ?? "",
            ),
          ))
        .write(updatedExercise);
  }

  //
  Future<int> updateSetUsingModel(SetModel setModel) async {
    // Build the companion only with non-null fields
    final updatedSet = ExerciseSetsCompanion(
      targetReps: setModel.targetReps == null
          ? const Value.absent()
          : Value(setModel.targetReps),
      targetWeight: setModel.targetWeight == null
          ? const Value.absent()
          : Value(setModel.targetWeight),
      targetDistance: setModel.targetDistance == null
          ? const Value.absent()
          : Value(setModel.targetDistance),
      targetTime: setModel.targetTime == null
          ? const Value.absent()
          : Value(setModel.targetTime?.inSeconds),
    );

    // Perform the update query, filtering by the set ID
    return (update(exerciseSets)
          ..where((set) => set.id.equals(setModel.id))) // Filter by ID
        .write(updatedSet);
  }

  Future<String?> getWorkoutPlanForClient(String clientId) async {
    try {
      // Fetch all workout plans
      final workoutPlansList = await (select(workoutPlans)
            ..where((tbl) => tbl.clientId.equals(clientId)))
          .get();

      if (workoutPlansList.isNotEmpty) {
        final weeksObj = await (select(weeks)
              ..where(
                  (week) => week.workoutPlanId.equals(workoutPlansList[0].uid))
              ..orderBy([(week) => OrderingTerm(expression: week.weekNumber)]))
            .get();

        final daysObj = await (select(days)
              ..where((day) => day.weekId.isIn(weeksObj.map((week) => week.id)))
              ..orderBy([(day) => OrderingTerm(expression: day.dayNumber)]))
            .get();

        final exercisesWithBaseAndSets = await (select(workoutPlanExercise)
                .join([
          innerJoin(baseExercise,
              baseExercise.code.equalsExp(workoutPlanExercise.code)),
          leftOuterJoin(exerciseSets,
              exerciseSets.exerciseId.equalsExp(workoutPlanExercise.id)),
        ])
              ..where(
                  workoutPlanExercise.dayId.isIn(daysObj.map((day) => day.id)))
              ..orderBy([
                OrderingTerm(
                  expression: workoutPlanExercise.exerciseOrder,
                  mode: OrderingMode.asc,
                ),
                OrderingTerm(
                  expression: exerciseSets.setNumber,
                  mode: OrderingMode.asc,
                ),
              ]))
            .get();

        // Prepare input for compute
        final computeInput = json.encode({
          'exercisesWithBaseAndSets': exercisesWithBaseAndSets.map((row) {
            return {
              'workoutExercise': row.readTable(workoutPlanExercise).toJson(),
              'base': row.readTable(baseExercise).toJson(),
              'exerciseSet': row.readTableOrNull(exerciseSets)?.toJson(),
            };
          }).toList(),
          'daysObj': daysObj.map((day) => day.toJson()).toList(),
          'weeksObj': weeksObj.map((week) => week.toJson()).toList(),
          'workoutPlan': workoutPlansList[0].toJson(),
        });

        return computeInput;
      } else {
        return null;
      }
    } catch (e) {
      print('Error fetching workout plans: $e');
      rethrow;
    }
  }

  Future<String?> getWorkoutPlanDetails(String workoutPlanId) async {
    try {
      // Fetch all workout plans
      final workoutPlansList = await (select(workoutPlans)
            ..where((tbl) => tbl.uid.equals(workoutPlanId)))
          .get();

      if (workoutPlansList.isNotEmpty) {
        final weeksObj = await (select(weeks)
              ..where(
                  (week) => week.workoutPlanId.equals(workoutPlansList[0].uid))
              ..orderBy([(week) => OrderingTerm(expression: week.weekNumber)]))
            .get();

        final daysObj = await (select(days)
              ..where((day) => day.weekId.isIn(weeksObj.map((week) => week.id)))
              ..orderBy([(day) => OrderingTerm(expression: day.dayNumber)]))
            .get();

        final exercisesWithBaseAndSets = await (select(workoutPlanExercise)
                .join([
          innerJoin(baseExercise,
              baseExercise.code.equalsExp(workoutPlanExercise.code)),
          leftOuterJoin(exerciseSets,
              exerciseSets.exerciseId.equalsExp(workoutPlanExercise.id)),
        ])
              ..where(
                  workoutPlanExercise.dayId.isIn(daysObj.map((day) => day.id)))
              ..orderBy([
                OrderingTerm(
                  expression: workoutPlanExercise.exerciseOrder,
                  mode: OrderingMode.asc,
                ),
                OrderingTerm(
                  expression: exerciseSets.setNumber,
                  mode: OrderingMode.asc,
                ),
              ]))
            .get();

        // Prepare input for compute
        final computeInput = json.encode({
          'exercisesWithBaseAndSets': exercisesWithBaseAndSets.map((row) {
            return {
              'workoutExercise': row.readTable(workoutPlanExercise).toJson(),
              'base': row.readTable(baseExercise).toJson(),
              'exerciseSet': row.readTableOrNull(exerciseSets)?.toJson(),
            };
          }).toList(),
          'daysObj': daysObj.map((day) => day.toJson()).toList(),
          'weeksObj': weeksObj.map((week) => week.toJson()).toList(),
          'workoutPlan': workoutPlansList[0].toJson(),
        });

        return computeInput;
      } else {
        return null;
      }
    } catch (e) {
      print('Error fetching workout plans: $e');
      rethrow;
    }
  }

  Future<List<WorkoutPlanModel>> getWorkoutPlans() async {
    try {
      // 1. Fetch all workout plans (non-client plans only)
      final workoutPlansObj = await (select(workoutPlans)
            ..where((tbl) => tbl.clientId.isNull()))
          .get();

      if (workoutPlansObj.isEmpty) return [];

      // 2. Get all plan IDs
      final planIds = workoutPlansObj.map((p) => p.uid).toList();

      // 3. Fetch ALL weeks for all plans in a single query
      final allWeeksObj = await (select(weeks)
            ..where((week) => week.workoutPlanId.isIn(planIds))
            ..orderBy([(week) => OrderingTerm(expression: week.weekNumber)]))
          .get();

      if (allWeeksObj.isEmpty) {
        // Return plans with empty weeks
        return workoutPlansObj
            .map((plan) => WorkoutPlanModel(
                  uid: plan.uid,
                  name: plan.name,
                  createdAt: plan.createdAt,
                  updatedAt: plan.updatedAt,
                  dietPlanBase64: plan.dietPlanBase64,
                  weeks: [],
                ))
            .toList();
      }

      // 4. Fetch ALL days for all weeks in a single query
      final weekIds = allWeeksObj.map((w) => w.id).toList();
      final allDaysObj = await (select(days)
            ..where((day) => day.weekId.isIn(weekIds))
            ..orderBy([(day) => OrderingTerm(expression: day.dayNumber)]))
          .get();

      // 5. Fetch ALL exercises with base info and sets in a single query
      final dayIds = allDaysObj.map((d) => d.id).toList();
      final allExercisesWithSets = dayIds.isEmpty
          ? <TypedResult>[]
          : await (select(workoutPlanExercise).join([
              innerJoin(
                baseExercise,
                baseExercise.code.equalsExp(workoutPlanExercise.code),
              ),
              leftOuterJoin(
                exerciseSets,
                exerciseSets.exerciseId.equalsExp(workoutPlanExercise.id),
              ),
            ])
                ..where(workoutPlanExercise.dayId.isIn(dayIds))
                ..orderBy([
                  OrderingTerm(
                    expression: workoutPlanExercise.exerciseOrder,
                    mode: OrderingMode.asc,
                  ),
                  OrderingTerm(
                    expression: exerciseSets.setNumber,
                    mode: OrderingMode.asc,
                  ),
                ]))
              .get();

      // 6. Prepare input for single compute call
      final computeInput = json.encode({
        'workoutPlans': workoutPlansObj.map((p) => p.toJson()).toList(),
        'allWeeks': allWeeksObj.map((w) => w.toJson()).toList(),
        'allDays': allDaysObj.map((d) => d.toJson()).toList(),
        'allExercisesWithSets': allExercisesWithSets.map((row) {
          return {
            'workoutExercise': row.readTable(workoutPlanExercise).toJson(),
            'base': row.readTable(baseExercise).toJson(),
            'exerciseSet': row.readTableOrNull(exerciseSets)?.toJson(),
          };
        }).toList(),
      });

      // 7. Process all plans in a SINGLE compute call
      return compute(processAllWorkoutPlans, computeInput);
    } catch (e) {
      print('Error fetching workout plans: $e');
      rethrow;
    }
  }
}
