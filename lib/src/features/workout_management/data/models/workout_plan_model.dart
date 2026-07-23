import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/day_model.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/exercise_model.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/week_model.dart';
import 'package:fit_flex_club/src/features/workout_management/domain/entities/workout_plan_entity.dart';

class WorkoutPlanModel extends WorkoutPlan {
  final int? createdAt;
  final int? updatedAt;
  final String? clientId;

// Add the weeks to this model

  const WorkoutPlanModel({
    required super.name,
    required super.dietPlanBase64,
    required super.weeks,
    required super.uid,
    this.createdAt,
    this.updatedAt,
    this.clientId,
  });

  factory WorkoutPlanModel.fromMap(
    Map<String, dynamic> data, [
    bool isFromModel = false,
  ]) {
    return WorkoutPlanModel(
      dietPlanBase64: data['dietPlanBase64'],
      name: data['name'],
      weeks: data['weeks'] != null
          ? isFromModel
              ? data['weeks']
              : (data['weeks'])
                  .map(
                    (e) => WeekModel.fromMap(e, isFromModel),
                  )
                  .cast<WeekModel>()
                  .toList()
          : [],
      uid: data['uid'],
      clientId: data['clientId'],
      createdAt: data['createdAt'],
      updatedAt: data['updatedAt'],
    );
  }

  /// Hydrates a full plan (including its weeks/days/exercises/sets
  /// subcollections) from a single plan document. Accepts any
  /// [DocumentSnapshot] so it works both for a client's assigned-plan query doc
  /// and for a trainer plan fetched by id via `.doc(id).get()`. Callers must
  /// ensure the document exists before calling.
  ///
  /// Tries a flattened read first — a handful of `collectionGroup` queries
  /// (weeks, then all days, all exercises, all sets in a few chunked queries)
  /// instead of one query per node. If that path throws — e.g. the required
  /// collection-group indexes are not deployed yet — it falls back to the
  /// original per-node hydration, so the plan always loads.
  static Future<WorkoutPlanModel> fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> snapshot) async {
    try {
      return await _fromFirestoreFlat(snapshot);
    } catch (_) {
      return await _fromFirestoreNested(snapshot);
    }
  }

  /// Fast path: reads the whole subtree with a bounded number of
  /// `collectionGroup` queries and stitches it together in memory.
  ///
  /// Each `whereIn` is chunked to Firestore's 30-value limit, and results are
  /// scoped to this plan's document path so a plan that also exists in another
  /// tree (e.g. a trainer template with identical child ids) can't leak in.
  static Future<WorkoutPlanModel> _fromFirestoreFlat(
      DocumentSnapshot<Map<String, dynamic>> snapshot) async {
    final data = snapshot.data()!;
    final fs = snapshot.reference.firestore;
    final planPrefix = '${snapshot.reference.path}/';

    final weeksSnap = await snapshot.reference
        .collection('weeks')
        .orderBy('weekNumber')
        .get();
    final weekDocs = weeksSnap.docs;

    if (weekDocs.isEmpty) {
      return WorkoutPlanModel.fromMap({
        'name': data['name'],
        'weeks': <WeekModel>[],
        'uid': data['uid'],
        'clientId': data['clientId'],
        'createdAt': data['createdAt'],
        'updatedAt': data['updatedAt'],
      }, true);
    }

    // Fetch each level in one wave of chunked collection-group queries.
    final dayDocs = await _collectionGroupByParent(
        fs, 'days', 'weekId', weekDocs.map((w) => w.id).toList(), planPrefix);
    final exerciseDocs = await _collectionGroupByParent(
        fs, 'exercises', 'dayId', dayDocs.map((d) => d.id).toList(), planPrefix);
    final setDocs = await _collectionGroupByParent(fs, 'sets', 'exerciseId',
        exerciseDocs.map((e) => e.id).toList(), planPrefix);

    // Group children under their parent id, derived from the document path so
    // it never depends on a possibly-missing parent-id field.
    final setsByExercise =
        <String, List<QueryDocumentSnapshot<Map<String, dynamic>>>>{};
    for (final s in setDocs) {
      (setsByExercise[_parentIdFromPath(s.reference.path, 'exercises')] ??= [])
          .add(s);
    }
    final exercisesByDay =
        <String, List<QueryDocumentSnapshot<Map<String, dynamic>>>>{};
    for (final e in exerciseDocs) {
      (exercisesByDay[_parentIdFromPath(e.reference.path, 'days')] ??= []).add(e);
    }
    final daysByWeek =
        <String, List<QueryDocumentSnapshot<Map<String, dynamic>>>>{};
    for (final d in dayDocs) {
      (daysByWeek[_parentIdFromPath(d.reference.path, 'weeks')] ??= []).add(d);
    }

    int byField(String field, Map<String, dynamic> a, Map<String, dynamic> b) =>
        ((a[field] ?? 0) as num).compareTo((b[field] ?? 0) as num);

    final List<WeekModel> weeks = weekDocs.map((weekDoc) {
      final weekData = weekDoc.data();
      weekData['workoutPlanId'] = data['uid'];

      final days = (daysByWeek[weekDoc.id] ?? [])
        ..sort((a, b) => byField('dayNumber', a.data(), b.data()));

      final List<DayModel> dayModels = days.map((dayDoc) {
        final dayData = dayDoc.data();

        final exercises = (exercisesByDay[dayDoc.id] ?? [])
          ..sort((a, b) => byField('exerciseOrder', a.data(), b.data()));

        final List<ExerciseModel> exerciseModels = exercises.map((exerciseDoc) {
          final exerciseData = exerciseDoc.data();
          final sets = (setsByExercise[exerciseDoc.id] ?? [])
            ..sort((a, b) => byField('setNumber', a.data(), b.data()));
          return ExerciseModel.fromMap({
            ...exerciseData,
            'sets': sets.map((s) => s.data()).toList(),
          });
        }).toList();

        return DayModel.forEachElement(
          dayData['dayNumber'],
          dayData['id'],
          dayData['weekId'],
          dayData['clientId'],
          exerciseModels,
        );
      }).toList();

      return WeekModel.forEachElement(
        weekData['weekNumber'],
        weekData['id'],
        weekData['workoutPlanId'],
        weekData['clientId'],
        dayModels,
      );
    }).toList();

    return WorkoutPlanModel.fromMap({
      'name': data['name'],
      'weeks': weeks,
      'uid': data['uid'],
      'clientId': data['clientId'],
      'createdAt': data['createdAt'],
      'updatedAt': data['updatedAt'],
    }, true);
  }

  /// Runs a `collectionGroup(group)` query filtered by [parentField] `whereIn`
  /// [parentIds] (chunked to Firestore's 30-value limit, in parallel), keeping
  /// only documents beneath [planPrefix].
  static Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>>
      _collectionGroupByParent(
    FirebaseFirestore fs,
    String group,
    String parentField,
    List<String> parentIds,
    String planPrefix,
  ) async {
    if (parentIds.isEmpty) return [];
    final chunks = <List<String>>[];
    for (var i = 0; i < parentIds.length; i += 30) {
      chunks.add(parentIds.sublist(i, math.min(i + 30, parentIds.length)));
    }
    final snaps = await Future.wait(
      chunks.map((chunk) =>
          fs.collectionGroup(group).where(parentField, whereIn: chunk).get()),
    );
    return snaps
        .expand((s) => s.docs)
        .where((d) => d.reference.path.startsWith(planPrefix))
        .toList();
  }

  /// Returns the id segment immediately after [collection] in a Firestore
  /// document [path] — e.g. the parent week id of a day document.
  static String _parentIdFromPath(String path, String collection) {
    final segments = path.split('/');
    final index = segments.indexOf(collection);
    return (index >= 0 && index + 1 < segments.length)
        ? segments[index + 1]
        : '';
  }

  /// Slow path (fallback): one Firestore query per node.
  static Future<WorkoutPlanModel> _fromFirestoreNested(
      DocumentSnapshot<Map<String, dynamic>> snapshot) async {
    final data = snapshot.data()!;

    // Get weeks from Firestore subcollection, ordered by weekNumber
    final weeksSnapshot = await snapshot.reference
        .collection('weeks')
        .orderBy('weekNumber')
        .get();

    final List<WeekModel> weeks =
        await Future.wait(weeksSnapshot.docs.map((weekDoc) async {
      final weekData = weekDoc.data();
      weekData['workoutPlanId'] = data['uid'];

      // Get days from Firestore subcollection, ordered by dayNumber
      final daysSnapshot =
          await weekDoc.reference.collection('days').orderBy('dayNumber').get();

      final List<DayModel> days =
          await Future.wait(daysSnapshot.docs.map((dayDoc) async {
        final dayData = dayDoc.data();
        dayData['weekId'] = weekData['id'];

        // Get exercises from Firestore subcollection, ordered by exerciseOrder
        final exercisesSnapshot = await dayDoc.reference
            .collection('exercises')
            .orderBy('exerciseOrder')
            .get();

        final List<ExerciseModel> exercises =
            await Future.wait(exercisesSnapshot.docs.map((exerciseDoc) async {
          final exerciseData = exerciseDoc.data();
          exerciseData['dayId'] = dayData['id'];

          // Get sets from Firestore subcollection, ordered by setNumber
          final setsSnapshot = await exerciseDoc.reference
              .collection('sets')
              .orderBy('setNumber')
              .get();

          final List<Map<String, dynamic>> sets =
              setsSnapshot.docs.map((setDoc) => setDoc.data()).toList();

          return ExerciseModel.fromMap({
            ...exerciseData,
            'sets': sets,
          });
        }));

        return DayModel.forEachElement(
          dayData['dayNumber'],
          dayData['id'],
          dayData['weekId'],
          dayData['clientId'],
          exercises,
        );
      }));

      return WeekModel.forEachElement(
        weekData['weekNumber'],
        weekData['id'],
        weekData['workoutPlanId'],
        weekData['clientId'],
        days,
      );
    }));

    return WorkoutPlanModel.fromMap({
      'name': data['name'],
      'weeks': weeks,
      'uid': data['uid'],
      'clientId': data['clientId'],
      'createdAt': data['createdAt'],
      'updatedAt': data['updatedAt'],
    }, true);
  }

  WorkoutPlanModel copyWith({
    String? name,
    List<WeekModel>? weeks,
    String? uid,
    String? clientId,
    int? createdAt,
    int? updatedAt,
    String? dietPlanBase64,
  }) {
    return WorkoutPlanModel(
      dietPlanBase64: dietPlanBase64 ?? this.dietPlanBase64,
      clientId: clientId ?? this.clientId,
      name: name ?? this.name,
      weeks: weeks ?? this.weeks,
      uid: uid ?? this.uid,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'dietPlanBase64': dietPlanBase64,
      'uid': uid,
      'clientId': clientId,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
      'weeks': weeks
          .map(
            (e) => e.toMap(),
          )
          .toList()
    };
  }
}
