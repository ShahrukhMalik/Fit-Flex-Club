import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fit_flex_club/src/core/util/error/exceptions.dart';
import 'package:fit_flex_club/src/features/syncmanager/domain/repositories/sync_manager_repository.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/exercise_bp_model.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/workout_plan_model.dart';
import 'package:injectable/injectable.dart';
import 'package:uuid_v4/uuid_v4.dart';

class ChunkedBatch {
  final FirebaseFirestore db;
  WriteBatch _batch;
  int _operationCount = 0;

  ChunkedBatch(this.db) : _batch = db.batch();

  Future<void> set(DocumentReference ref, Map<String, dynamic> data, [SetOptions? options]) async {
    _batch.set(ref, data, options);
    _operationCount++;
    if (_operationCount >= 450) {
      await _batch.commit();
      _batch = db.batch();
      _operationCount = 0;
    }
  }

  Future<void> delete(DocumentReference ref) async {
    _batch.delete(ref);
    _operationCount++;
    if (_operationCount >= 450) {
      await _batch.commit();
      _batch = db.batch();
      _operationCount = 0;
    }
  }

  Future<void> commit() async {
    if (_operationCount > 0) {
      await _batch.commit();
      _batch = db.batch();
      _operationCount = 0;
    }
  }
}

/// One "delete the docs no longer present" read: the [collection] to scan, the
/// set of ids to [keepIds], and the descendant [childCollections] to cascade
/// through when a doc must be removed.
class _PruneTarget {
  final CollectionReference collection;
  final Set<String> keepIds;
  final List<String> childCollections;
  _PruneTarget(this.collection, this.keepIds, this.childCollections);
}

abstract class WorkoutPlanManagementRemotedatasource {
  Future<List<WorkoutPlanModel>?>? getWorkoutPlans();
  Future<WorkoutPlanModel?> getWorkoutPlanById(String planId);
  Future<WorkoutPlanModel?>? getWorkoutPlanforClient(String clientId);
  Future<void> createWorkoutPlan(WorkoutPlanModel workoutPlanModel);
  Future<void> assignWorkoutPlan(WorkoutPlanModel workoutPlanModel);
  Future<void> updateWorkoutPlan(WorkoutPlanModel workoutPlanModel);
  Future<void> updateAssignedWorkoutPlan(WorkoutPlanModel workoutPlanModel);
  Future<List<ExerciseBpModel>?>? getExercises();
  Future<void>? deleteWorkoutPlan(WorkoutPlanModel workoutPlan);
  Future<void>? deleteAssignedWorkoutPlan(WorkoutPlanModel workoutPlan);
}

@Singleton(as: WorkoutPlanManagementRemotedatasource)
class WorkoutPlanManagementRemotedatasourceImpl extends WorkoutPlanManagementRemotedatasource {
  final FirebaseAuth auth;
  final FirebaseFirestore db;

  WorkoutPlanManagementRemotedatasourceImpl({
    required this.auth,
    required this.db,
  });

  /// Recursively deletes [ref] and every document beneath it.
  /// [childCollections] names the ordered descendant subcollections (e.g. a week
  /// has ['days','exercises','sets']). Firestore does NOT cascade-delete
  /// subcollections, so orphaned children must be removed explicitly.
  Future<void> _deleteDocDeep(
    DocumentReference ref,
    List<String> childCollections,
    ChunkedBatch chunkedBatch,
  ) async {
    if (childCollections.isNotEmpty) {
      final children = await ref.collection(childCollections.first).get();
      for (final child in children.docs) {
        await _deleteDocDeep(
          child.reference,
          childCollections.sublist(1),
          chunkedBatch,
        );
      }
    }
    await chunkedBatch.delete(ref);
  }

  /// Reads every existing subcollection under [planRef] in ONE parallel wave and
  /// deletes the weeks/days/exercises/sets that are no longer present in [plan].
  /// These reads used to be awaited one collection at a time, so a large edit
  /// became dozens of sequential round-trips — the main cause of slow saves.
  /// Firing them together with [Future.wait] collapses that to a single wave.
  Future<void> _prunePlanSubcollections(
    DocumentReference planRef,
    WorkoutPlanModel plan,
    ChunkedBatch chunkedBatch,
  ) async {
    final targets = <_PruneTarget>[
      _PruneTarget(
        planRef.collection('weeks'),
        plan.weeks.map((w) => w.id.toString()).toSet(),
        const ['days', 'exercises', 'sets'],
      ),
    ];
    for (final week in plan.weeks) {
      final weekRef = planRef.collection('weeks').doc(week.id.toString());
      targets.add(_PruneTarget(
        weekRef.collection('days'),
        week.days.map((d) => d.id.toString()).toSet(),
        const ['exercises', 'sets'],
      ));
      for (final day in week.days) {
        final dayRef = weekRef.collection('days').doc(day.id.toString());
        targets.add(_PruneTarget(
          dayRef.collection('exercises'),
          day.exercises.map((e) => e.id.toString()).toSet(),
          const ['sets'],
        ));
        for (final exercise in day.exercises) {
          final exerciseRef =
              dayRef.collection('exercises').doc(exercise.id.toString());
          targets.add(_PruneTarget(
            exerciseRef.collection('sets'),
            exercise.sets.map((s) => s.id.toString()).toSet(),
            const <String>[],
          ));
        }
      }
    }

    // All the "what's currently there?" reads run concurrently.
    final snapshots =
        await Future.wait(targets.map((t) => t.collection.get()));

    // Deletions are applied sequentially — ChunkedBatch is not concurrency-safe.
    for (var i = 0; i < targets.length; i++) {
      final target = targets[i];
      for (final doc in snapshots[i].docs) {
        if (!target.keepIds.contains(doc.id)) {
          await _deleteDocDeep(
              doc.reference, target.childCollections, chunkedBatch);
        }
      }
    }
  }

  /// Deletes all week/day/exercise/set documents beneath a plan document.
  Future<void> _deletePlanSubcollections(
    DocumentReference planRef,
    ChunkedBatch chunkedBatch,
  ) async {
    final weeks = await planRef.collection('weeks').get();
    for (final weekDoc in weeks.docs) {
      await _deleteDocDeep(
        weekDoc.reference,
        const ['days', 'exercises', 'sets'],
        chunkedBatch,
      );
    }
  }

  Future<void> _writePlanSubcollections(
      DocumentReference planRef, WorkoutPlanModel plan, ChunkedBatch chunkedBatch, bool isUpdate) async {
    // Remove weeks/days/exercises/sets the trainer deleted while editing. This
    // reads the whole existing tree in one parallel wave up front, so the write
    // pass below stays a pure in-memory batch with no interleaved round-trips.
    if (isUpdate) {
      await _prunePlanSubcollections(planRef, plan, chunkedBatch);
    }
    for (var week in plan.weeks) {
      DocumentReference weekRef = planRef.collection('weeks').doc(week.id.toString());
      final weekMap = week.toMap();
      weekMap.remove('days');
      await chunkedBatch.set(weekRef, weekMap, SetOptions(merge: true));

      for (var day in week.days) {
        DocumentReference dayRef = weekRef.collection('days').doc(day.id.toString());
        final dayMap = day.toMap();
        dayMap.remove('exercises');
        await chunkedBatch.set(dayRef, dayMap, SetOptions(merge: true));

        for (var i = 0; i < day.exercises.length; i++) {
          final exercise = day.exercises[i];
          DocumentReference exerciseRef = dayRef.collection('exercises').doc(exercise.id.toString());
          final exerciseMap = exercise.toMap();
          exerciseMap.remove('sets');
          exerciseMap['exerciseOrder'] = i + 1;
          await chunkedBatch.set(exerciseRef, exerciseMap, SetOptions(merge: true));

          CollectionReference setsRef = exerciseRef.collection('sets');

          for (var j = 0; j < exercise.sets.length; j++) {
            final set = exercise.sets[j];
            DocumentReference setRef = setsRef.doc(set.id.toString());
            final setMap = set.toMap();
            setMap['setNumber'] = j + 1;
            await chunkedBatch.set(setRef, setMap, SetOptions(merge: true));
          }
        }
      }
    }
  }

  @override
  Future<void> updateWorkoutPlan(WorkoutPlanModel workoutPlanModel) async {
    try {
      final DocumentReference workoutPlanRef = db.collection('WorkoutPlans').doc(workoutPlanModel.uid);
      final chunkedBatch = ChunkedBatch(db);

      final planMap = workoutPlanModel.toMap();
      planMap.remove('weeks'); // Strip massive sub-arrays
      await chunkedBatch.set(workoutPlanRef, planMap, SetOptions(merge: true));

      await _writePlanSubcollections(workoutPlanRef, workoutPlanModel, chunkedBatch, true);

      await chunkedBatch.commit();
    } on FirebaseException catch (err) {
      throw ServerException(
        errorMessage: err.message ?? "Failed to update workout plan",
        errorCode: err.code,
      );
    }
  }

  @override
  Future<List<WorkoutPlanModel>>? getWorkoutPlans() async {
    try {
      final CollectionReference ref = db.collection('WorkoutPlans');
      final documents = await ref.get();
      // Only returns shallow models without weeks. Subcollections are loaded when viewed.
      final List<WorkoutPlanModel> workouts = documents.docs
          .map(
            (doc) => WorkoutPlanModel.fromMap(
              doc.data() as Map<String, dynamic>,
            ),
          )
          .toList();

      return workouts;
    } on FirebaseException catch (err) {
      throw ServerException(
        errorMessage: err.message ?? "Something went wrong!",
        errorCode: err.code,
      );
    }
  }

  @override
  Future<WorkoutPlanModel?> getWorkoutPlanById(String planId) async {
    try {
      // getWorkoutPlans() returns shallow models (no weeks) for list speed;
      // this hydrates the full plan on demand — e.g. before editing it.
      final doc = await db.collection('WorkoutPlans').doc(planId).get();
      if (!doc.exists) return null;
      return await WorkoutPlanModel.fromFirestore(doc);
    } on FirebaseException catch (err) {
      throw ServerException(
        errorMessage: err.message ?? "Something went wrong!",
        errorCode: err.code,
      );
    }
  }

  @override
  Future<void> createWorkoutPlan(WorkoutPlanModel workoutPlanModel) async {
    try {
      final CollectionReference ref = db.collection('WorkoutPlans');
      final chunkedBatch = ChunkedBatch(db);

      DocumentReference workoutPlanRef = ref.doc(workoutPlanModel.uid);
      
      final planMap = workoutPlanModel.toMap();
      planMap.remove('weeks');
      await chunkedBatch.set(workoutPlanRef, planMap, SetOptions(merge: true));

      await _writePlanSubcollections(workoutPlanRef, workoutPlanModel, chunkedBatch, false);

      await chunkedBatch.commit();
    } on FirebaseException catch (err) {
      throw ServerException(
        errorMessage: err.message ?? "Something went wrong!",
        errorCode: err.code,
      );
    }
  }

  @override
  Future<List<ExerciseBpModel>?>? getExercises() async {
    try {
      final CollectionReference ref = db.collection('Exercises');
      final documents = await ref.get();

      final List<ExerciseBpModel> exercises = documents.docs
          .map(
            (doc) => ExerciseBpModel.fromFirestore(
              doc.data() as Map<String, dynamic>,
              doc.id,
            ),
          )
          .toList();
      return exercises;
    } on FirebaseException catch (err) {
      throw ServerException(
        errorMessage: err.message ?? "Something went wrong!",
        errorCode: err.code,
      );
    }
  }

  @override
  Future<void> assignWorkoutPlan(WorkoutPlanModel workoutPlanModel) async {
    try {
      final CollectionReference ref = db.collection('Users');
      final listenerRef = db.collection('ListenerEvents');
      final chunkedBatch = ChunkedBatch(db);

      DocumentReference clientRef = ref
          .doc(workoutPlanModel.clientId)
          .collection('workoutPlans')
          .doc(workoutPlanModel.uid);

      final planMap = workoutPlanModel.toMap();
      planMap.remove('weeks');
      await chunkedBatch.set(clientRef, planMap, SetOptions(merge: true));

      await _writePlanSubcollections(clientRef, workoutPlanModel, chunkedBatch, false);

      await chunkedBatch.set(
        listenerRef.doc(UUIDv4().toString()),
        {
          'clientId': workoutPlanModel.clientId,
          'eventType': ListenerEvents.assignWorkoutPlan.name,
          'timestamp': DateTime.now().millisecondsSinceEpoch,
          'isListendAlready': false,
        },
      );
      
      await chunkedBatch.commit();
    } on FirebaseException catch (err) {
      throw ServerException(
        errorMessage: err.message ?? "Something went wrong!",
        errorCode: err.code,
      );
    }
  }

  @override
  Future<WorkoutPlanModel?>? getWorkoutPlanforClient(String clientId) async {
    try {
      final CollectionReference ref = db.collection('Users');
      final documents = await ref.doc(clientId).collection('workoutPlans').get();

      if (documents.docs.isNotEmpty) {
        final workoutPlanDoc = documents.docs.first;
        // MUST load fromFirestore to dynamically fetch the subcollections
        final workoutPlanModel = await WorkoutPlanModel.fromFirestore(workoutPlanDoc);
        return workoutPlanModel;
      } else {
        return null;
      }
    } on FirebaseException catch (err) {
      throw ServerException(
        errorMessage: err.message ?? "Something went wrong!",
        errorCode: err.code,
      );
    }
  }

  @override
  Future<void> updateAssignedWorkoutPlan(WorkoutPlanModel workoutPlanModel) async {
    try {
      final DocumentReference userRef = db.collection('Users').doc(workoutPlanModel.clientId);
      final DocumentReference workoutPlanRef = userRef.collection('workoutPlans').doc(workoutPlanModel.uid);
      final listenerRef = db.collection('ListenerEvents');
      
      final chunkedBatch = ChunkedBatch(db);

      final planMap = workoutPlanModel.toMap();
      planMap.remove('weeks');
      await chunkedBatch.set(workoutPlanRef, planMap, SetOptions(merge: true));

      await _writePlanSubcollections(workoutPlanRef, workoutPlanModel, chunkedBatch, true);

      await chunkedBatch.set(
        listenerRef.doc(UUIDv4().toString()),
        {
          'clientId': workoutPlanModel.clientId,
          'eventType': ListenerEvents.updateAssignedWorkoutPlan.name,
          'timestamp': DateTime.now().millisecondsSinceEpoch,
          'isListendAlready': false,
        },
      );

      await chunkedBatch.commit();
    } on FirebaseException catch (err) {
      throw ServerException(
        errorMessage: err.message ?? "Failed to update workout plan",
        errorCode: err.code,
      );
    }
  }

  @override
  Future<void>? deleteAssignedWorkoutPlan(WorkoutPlanModel workoutPlan) async {
    try {
      final DocumentReference planRef = db
          .collection('Users')
          .doc(workoutPlan.clientId)
          .collection('workoutPlans')
          .doc(workoutPlan.uid);
      final listenerRef = db.collection('ListenerEvents');
      final chunkedBatch = ChunkedBatch(db);

      // Cascade-delete the plan's subcollections, then the plan doc itself, and
      // enqueue the client sync event within the same chunked batch.
      await _deletePlanSubcollections(planRef, chunkedBatch);
      await chunkedBatch.delete(planRef);
      await chunkedBatch.set(
        listenerRef.doc(UUIDv4().toString()),
        {
          'clientId': workoutPlan.clientId,
          'eventType': ListenerEvents.deleteAssignedWorkoutPlan.name,
          'timestamp': DateTime.now().millisecondsSinceEpoch,
          'isListendAlready': false,
        },
      );
      await chunkedBatch.commit();
    } on FirebaseException catch (err) {
      throw ServerException(
        errorMessage: err.message ?? "Failed to update workout plan",
        errorCode: err.code,
      );
    }
  }

  @override
  Future<void>? deleteWorkoutPlan(WorkoutPlanModel workoutPlan) async {
    try {
      final DocumentReference planRef =
          db.collection('WorkoutPlans').doc(workoutPlan.uid);
      final chunkedBatch = ChunkedBatch(db);

      // Firestore does not cascade-delete subcollections; remove the plan's
      // weeks/days/exercises/sets first so they are not left orphaned.
      await _deletePlanSubcollections(planRef, chunkedBatch);
      await chunkedBatch.delete(planRef);
      await chunkedBatch.commit();
    } on FirebaseException catch (err) {
      throw ServerException(
        errorMessage: err.message ?? "Failed to update workout plan",
        errorCode: err.code,
      );
    }
  }
}
