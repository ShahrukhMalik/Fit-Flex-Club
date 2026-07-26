import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:fit_flex_club/src/features/broadcast/data/datasources/local/daos/broadcast_dao.dart';
import 'package:fit_flex_club/src/features/broadcast/data/datasources/local/tables/announcements_table.dart';
import 'package:fit_flex_club/src/features/broadcast/data/datasources/local/tables/comments_table.dart';
import 'package:fit_flex_club/src/features/broadcast/data/datasources/local/tables/reactions_table.dart';
import 'package:fit_flex_club/src/features/chat/data/datasources/local/converters/converters.dart';
import 'package:fit_flex_club/src/features/chat/data/datasources/local/dao/chat_dao.dart';
import 'package:fit_flex_club/src/features/chat/data/datasources/local/tables/chats_table.dart';
import 'package:fit_flex_club/src/features/chat/data/datasources/local/tables/messages_table.dart';
import 'package:fit_flex_club/src/features/syncmanager/data/datasources/local/daos/sync_queue_dao.dart';
import 'package:fit_flex_club/src/features/syncmanager/data/datasources/local/tables/sync_queue_table.dart';
import 'package:fit_flex_club/src/features/client_profile/data/datasources/local/daos/client_dao.dart';
import 'package:fit_flex_club/src/features/client_profile/data/datasources/local/tables/client_table.dart';
import 'package:fit_flex_club/src/features/client_profile/data/datasources/local/tables/client_weight.dart';
import 'package:fit_flex_club/src/features/workout_history/data/datasources/local/daos/workout_history_dao.dart';
import 'package:fit_flex_club/src/features/workout_history/data/datasources/local/tables/workout_history_exercise_table.dart';
import 'package:fit_flex_club/src/features/workout_history/data/datasources/local/tables/workout_history_set_table.dart';
import 'package:fit_flex_club/src/features/workout_management/data/datasources/local/daos/workout_plan_dao.dart';
import 'package:fit_flex_club/src/features/workout_management/data/datasources/local/tables/day_table.dart';
import 'package:fit_flex_club/src/features/workout_management/data/datasources/local/tables/exercise_bp_table.dart';
import 'package:fit_flex_club/src/features/workout_management/data/datasources/local/tables/exercise_table.dart';
import 'package:fit_flex_club/src/features/workout_management/data/datasources/local/tables/set_table.dart';
import 'package:fit_flex_club/src/features/workout_management/data/datasources/local/tables/week_table.dart';
import 'package:fit_flex_club/src/features/workout_management/data/datasources/local/tables/workout_plan_table.dart';
part 'fit_flex_local_db.g.dart';

@DriftDatabase(
  tables: [
    WorkoutPlans,
    Weeks,
    Days,
    WorkoutPlanExercise,
    ExerciseSets,
    BaseExercise,
    Clients,
    ClientWeight,
    WorkoutHistorySet,
    SyncQueue,
    Chats,
    Messages,
    WorkoutHistoryExercise,
    Announcements,
    Comments,
    Reactions
  ],
  daos: [
    WorkoutPlanDao,
    ClientsDao,
    WorkoutHistoryDao,
    SyncQueueDao,
    ChatDao,
    BroadcastDao
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  /// Full reset. Use ONLY when the user leaves the account entirely (logout /
  /// account deletion). This intentionally wipes [syncQueue], so it must never
  /// be used to refresh cached data — see the scoped clears below, which are what
  /// the sync listener uses so un-uploaded offline writes are never destroyed.
  Future<void> deleteAllTables() async {
    await Future.wait([
      clients.deleteAll(),
      clientWeight.deleteAll(),
      workoutPlans.deleteAll(),
      weeks.deleteAll(),
      days.deleteAll(),
      workoutPlanExercise.deleteAll(),
      exerciseSets.deleteAll(),
      baseExercise.deleteAll(),
      workoutHistorySet.deleteAll(),
      workoutHistoryExercise.deleteAll(),
      chats.deleteAll(),
      messages.deleteAll(),
      syncQueue.deleteAll(),
      announcements.deleteAll(),
      comments.deleteAll(),
      reactions.deleteAll()
    ]);
  }

  /// Invalidates the cached assigned-plan tree so the next read falls through to
  /// remote. Scoped on purpose: it leaves [syncQueue] (un-uploaded offline
  /// writes), workout history, chat and announcements untouched.
  Future<void> clearWorkoutPlanCache() async {
    await Future.wait([
      workoutPlans.deleteAll(),
      weeks.deleteAll(),
      days.deleteAll(),
      workoutPlanExercise.deleteAll(),
      exerciseSets.deleteAll(),
    ]);
  }

  /// Invalidates cached workout history only.
  Future<void> clearWorkoutHistoryCache() async {
    await Future.wait([
      workoutHistorySet.deleteAll(),
      workoutHistoryExercise.deleteAll(),
    ]);
  }

  /// Invalidates cached client weight entries only.
  Future<void> clearClientWeightCache() async {
    await clientWeight.deleteAll();
  }

  // You can handle database migration here
  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          // This will be executed when the database is created for the first time.
          await m.createTable(workoutPlans);
          await m.createTable(weeks);
          await m.createTable(days);
          await m.createTable(workoutPlanExercise);
          await m.createTable(exerciseSets);
          await m.createTable(baseExercise);
          await m.createTable(clients);
          await m.createTable(clientWeight);
          await m.createTable(chats);
          await m.createTable(messages);
          await m.createTable(announcements);
          await m.createTable(comments);
          await m.createTable(reactions);
          await m.createTable(workoutHistorySet);
          await m.createTable(syncQueue);
          await m.createTable(workoutHistoryExercise);
        },
        onUpgrade: (Migrator m, int from, int to) async {
          // Handle schema version upgrades (when schemaVersion changes)

          // Example for migrating from version 1 to version 2:
          // if ((from == 1 ||
          //         from == 2 ||
          //         from == 3 ||
          //         from == 4 ||
          //         from == 5 ||
          //         from == 6 ||
          //         from == 7 ||
          //         from == 8 ||
          //         from == 9 ||
          //         from == 10 ||
          //         from == 11 ||
          //         from == 12 ||
          //         from == 13 ||
          //         from == 14 ||
          //         from == 15 ||
          //         from == 16 ||
          //         from == 17 ||
          //         from == 18 ||
          //         from == 19 ||
          //         from == 20 ||
          //         from == 21 ||
          //         from == 22 ||
          //         from == 23 ||
          //         from == 24 ||
          //         from == 25 ||
          //         from == 26 ||
          //         from == 27 ||
          //         from == 28 ||
          //         from == 29 ||
          //         from == 30 ||
          //         from == 31 ||
          //         from == 32 ||
          //         from == 33 ||
          //         from == 34) &&
          //     to == 35) {
            // await m.drop(workoutPlans);
            // await m.drop(weeks);
            // await m.drop(days);
            // await m.drop(workoutPlanExercise);
            // await m.drop(exerciseSets);
            // await m.drop(baseExercise);
            await m.drop(clients);
            // await m.drop(chats);
            // await m.drop(messages);
            // await m.drop(announcements);
            // await m.drop(comments);
            // await m.drop(reactions);
            // await m.drop(clientWeight);
            // await m.drop(workoutHistorySet);
            // await m.drop(syncQueue);
            // await m.drop(workoutHistoryExercise);
            /////////////////
            // await m.createTable(workoutPlans);
            // await m.createTable(weeks);
            // await m.createTable(days);
            // await m.createTable(workoutPlanExercise);
            // await m.createTable(exerciseSets);
            // await m.createTable(baseExercise);
            await m.createTable(clients);
            // await m.createTable(chats);
            // await m.createTable(messages);
            // await m.createTable(announcements);
            // await m.createTable(comments);
            // await m.createTable(reactions);
            // await m.createTable(clientWeight);
            // await m.createTable(workoutHistorySet);
            // await m.createTable(syncQueue);
            // await m.createTable(workoutHistoryExercise);
            // Handle schema migration from version 1 to version 2
            // e.g., Add a new table, column, or index
            // Example: Adding a new column or table

            // You can add new tables or modify the existing schema like this:
            // await m.addColumn(workoutPlans, workoutPlans.id);
            // await m.createTable(weekTable); // Assuming you added new tables or need to recreate
          // }
        },
      );

  // Other database methods and queries
  Future<void> deleteClients() async {
    await clients.deleteAll();
  }

  Future<void> deleteClientWeights() async {
    await clientWeight.deleteAll();
  }

  Future<void> deleteWorkoutPlans() async {
    final deleteIds = await Future.wait([
      workoutPlans.deleteAll(),
      weeks.deleteAll(),
      days.deleteAll(),
      workoutPlanExercise.deleteAll(),
      exerciseSets.deleteAll(),
    ]);
    print(deleteIds);
  }

  Future<void> deleteExercises() async {
    await baseExercise.deleteAll();
  }

  Future<void> deleteWorkoutHistorySets() async {
    await workoutHistorySet.deleteAll();
    await workoutHistoryExercise.deleteAll();
  }

  @override
  int get schemaVersion => 51;

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'fit_flex_club_db');
  }
}
