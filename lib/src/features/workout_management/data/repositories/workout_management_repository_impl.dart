import 'package:dartz/dartz.dart';
import 'package:fit_flex_club/src/core/util/error/exceptions.dart';
import 'package:fit_flex_club/src/core/util/error/failures.dart';
import 'package:fit_flex_club/src/core/util/network/network_info.dart';
import 'package:fit_flex_club/src/features/syncmanager/data/datasources/local/daos/sync_queue_dao.dart';
import 'package:fit_flex_club/src/features/syncmanager/domain/repositories/sync_manager_repository.dart';
import 'package:fit_flex_club/src/features/workout_management/data/datasources/local/workout_plan_management_localdatabase.dart';
import 'package:fit_flex_club/src/features/workout_management/data/datasources/remote/workout_plan_management_remotedatasource.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/exercise_bp_model.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/workout_plan_model.dart';
import 'package:fit_flex_club/src/features/workout_management/domain/repositories/workout_management_repository.dart';
import 'package:injectable/injectable.dart';

@Singleton(as: WorkoutManagementRepository)
class WorkoutManagementRepositoryImpl extends WorkoutManagementRepository {
  final NetworkInfo networkInfo;
  final WorkoutPlanManagementLocaldatasource local;
  final WorkoutPlanManagementRemotedatasource remote;
  final SyncQueueDao syncQueueDao;

  WorkoutManagementRepositoryImpl(
    this.syncQueueDao, {
    required this.networkInfo,
    required this.local,
    required this.remote,
  });
  @override
  Future<Either<Failures, List<WorkoutPlanModel>?>?>? getWorkoutPlans() async {
    final isNetworkConnected = await networkInfo.isConnected;

    try {
      final cache = await local.getWorkoutPlans();

      return cache?.fold(
        (l) async {
          if (isNetworkConnected == null || !isNetworkConnected) {
            return const Left(
              NetworkFailure(message: 'No internet Connection'),
            );
          } else {
            final remoteWorkoutPlans = await remote.getWorkoutPlans();
            if (remoteWorkoutPlans != null && remoteWorkoutPlans.isNotEmpty) {
              await local.insertWorkoutPlans(remoteWorkoutPlans);
            }
            return Right(
              remoteWorkoutPlans,
            );
          }
        },
        (r) {
          return Right(r);
        },
      );
    } on ServerException catch (error) {
      return Left(
        ServerFailure(
          message: error.errorMessage,
          code: error.errorCode,
        ),
      );
    } on CacheException catch (error) {
      return Left(
        CacheFailure(message: error.errorMessage, code: error.errorCode),
      );
    }
  }

  @override
  Future<Either<Failures, void>>? createWorkoutPlan(
    WorkoutPlanModel workoutPlan,
  ) async {
    try {
      final isNetworkConnected = await networkInfo.isConnected;
      final cache = await local.insertWorkoutPlan(workoutPlan);
      if (isNetworkConnected == null || !isNetworkConnected) {
        return Right(
          await syncQueueDao.logSyncAction(
            ListenerEvents.createWorkoutPlan.name,
            'WorkoutPlans',
            workoutPlan.toMap(),
          ),
        );
      } else {
        return Right(
          await remote.createWorkoutPlan(
            workoutPlan,
          ),
        );
      }
    } on ServerException catch (error) {
      return Left(
        ServerFailure(
          message: error.errorMessage,
          code: error.errorCode,
        ),
      );
    } on CacheException catch (error) {
      return Left(
        CacheFailure(
          message: error.errorMessage,
          code: error.errorCode,
        ),
      );
    }
  }

  @override
  Future<Either<Failures, List<ExerciseBpModel>?>?>? getExercises() async {
    print("Request reached repo : ${DateTime.now().millisecondsSinceEpoch}");
    final isNetworkConnected = await networkInfo.isConnected;

    try {
      final cache = await local.getExercises();
      print(
          "Request from local db concluded: ${DateTime.now().millisecondsSinceEpoch}");

      return cache?.fold(
        (l) async {
          if (isNetworkConnected == null || !isNetworkConnected) {
            return const Left(
              NetworkFailure(message: 'No internet Connection'),
            );
          } else {
            print(
                "Request to remote db: ${DateTime.now().millisecondsSinceEpoch}");
            final remoteExercises = await remote.getExercises();
            print(
                "Response from remote db: ${DateTime.now().millisecondsSinceEpoch}");
            if (remoteExercises != null && remoteExercises.isNotEmpty) {
              await local.insertExercises(remoteExercises);
              print(
                  "Insert in db concluded: ${DateTime.now().millisecondsSinceEpoch}");
            }
            return Right(
              remoteExercises,
            );
          }
        },
        (r) {
          return Right(r);
        },
      );
    } on ServerException catch (error) {
      return Left(
        ServerFailure(
          message: error.errorMessage,
          code: error.errorCode,
        ),
      );
    } on CacheException catch (error) {
      return Left(
        CacheFailure(message: error.errorMessage, code: error.errorCode),
      );
    }
  }

  @override
  Future<Either<Failures, void>>? updateWorkoutPlan(
      WorkoutPlanModel workoutPlan) async {
    try {
      final isNetworkConnected = await networkInfo.isConnected;
      final cache = await local.updateWorkoutPlan(workoutPlan);
      if (isNetworkConnected == null || !isNetworkConnected) {
        return Right(
          await syncQueueDao.logSyncAction(
            ListenerEvents.updateWorkoutPlan.name,
            'WorkoutPlans',
            workoutPlan.toMap(),
          ),
        );
      } else {
        return Right(
          await remote.updateWorkoutPlan(
            workoutPlan,
          ),
        );
      }
    } on ServerException catch (error) {
      return Left(
        ServerFailure(
          message: error.errorMessage,
          code: error.errorCode,
        ),
      );
    } on CacheException catch (error) {
      return Left(
        CacheFailure(
          message: error.errorMessage,
          code: error.errorCode,
        ),
      );
    }
  }

  @override
  Future<Either<Failures, void>>? assignWorkoutPlan(
    WorkoutPlanModel workoutPlan,
  ) async {
    try {
      final isNetworkConnected = await networkInfo.isConnected;
      final cache = await local.assignWorkoutPlan(workoutPlan);
      if (isNetworkConnected == null || !isNetworkConnected) {
        return Right(
          await syncQueueDao.logSyncAction(
            ListenerEvents.assignWorkoutPlan.name,
            'WorkoutPlans',
            workoutPlan.toMap(),
          ),
        );
      } else {
        return Right(
          await remote.assignWorkoutPlan(
            workoutPlan,
          ),
        );
      }
    } on ServerException catch (error) {
      return Left(
        ServerFailure(
          message: error.errorMessage,
          code: error.errorCode,
        ),
      );
    } on CacheException catch (error) {
      return Left(
        CacheFailure(
          message: error.errorMessage,
          code: error.errorCode,
        ),
      );
    }
  }

  @override
  Future<Either<Failures, WorkoutPlanModel?>?>? getWorkoutPlanForClient(
    String clientId,
  ) async {
    try {
      final isNetworkConnected = await networkInfo.isConnected;
      final cache = await local.getWorkoutPlanForClient(clientId);
      return cache?.fold(
        (l) async {
          if (isNetworkConnected == null || !isNetworkConnected) {
            return const Left(
              NetworkFailure(message: 'No internet Connection'),
            );
          } else {
            final remoteWorkoutPlan =
                await remote.getWorkoutPlanforClient(clientId);
            if (remoteWorkoutPlan != null) {
              // Best-effort cache write: re-inserting a plan whose row already
              // exists locally throws a unique-constraint CacheException. A
              // caching failure must never stop us from returning the freshly
              // fetched remote plan (otherwise the assigned plan opens blank).
              try {
                await local.assignWorkoutPlan(remoteWorkoutPlan);
              } catch (_) {}
            }
            // Reuse the already-hydrated plan instead of fetching the entire
            // weeks/days/exercises/sets tree a second time.
            return Right(remoteWorkoutPlan);
          }
        },
        (r) {
          return Right(r);
        },
      );
    } on ServerException catch (error) {
      return Left(
        ServerFailure(
          message: error.errorMessage,
          code: error.errorCode,
        ),
      );
    } on CacheException catch (error) {
      return Left(
        CacheFailure(
          message: error.errorMessage,
          code: error.errorCode,
        ),
      );
    }
  }

  @override
  Future<Either<Failures, WorkoutPlanModel?>?>? getWorkoutPlanById(
    String planId,
  ) async {
    try {
      // Offline-first: the full plan (weeks/days/exercises/sets) already lives in
      // the local DB — the same source the plan list is served from — so read it
      // there first. The remote hydration is only a fallback for plans not cached
      // locally (e.g. a fresh install whose list came straight from remote as
      // shallow, week-less records).
      WorkoutPlanModel? localPlan;
      try {
        localPlan = await local.getWorkoutPlanById(planId);
      } catch (_) {
        localPlan = null;
      }
      if (localPlan != null && localPlan.weeks.isNotEmpty) {
        return Right(localPlan);
      }

      final isNetworkConnected = await networkInfo.isConnected;
      if (isNetworkConnected == null || !isNetworkConnected) {
        // Offline with no usable cache: hand back whatever we have locally
        // rather than failing outright.
        if (localPlan != null) return Right(localPlan);
        return const Left(NetworkFailure(message: 'No internet Connection'));
      }
      final plan = await remote.getWorkoutPlanById(planId);
      return Right(plan);
    } on ServerException catch (error) {
      return Left(
        ServerFailure(message: error.errorMessage, code: error.errorCode),
      );
    } on CacheException catch (error) {
      return Left(
        CacheFailure(message: error.errorMessage, code: error.errorCode),
      );
    }
  }

  @override
  Future<Either<Failures, void>>? updateAssignedWorkoutPlan(
      WorkoutPlanModel workoutPlan) async {
    try {
      final isNetworkConnected = await networkInfo.isConnected;
      final cache = await local.updateWorkoutPlan(workoutPlan);
      if (isNetworkConnected == null || !isNetworkConnected) {
        return Right(
          await syncQueueDao.logSyncAction(
            ListenerEvents.updateAssignedWorkoutPlan.name,
            'WorkoutPlans',
            workoutPlan.toMap(),
          ),
        );
      } else {
        return Right(
          await remote.updateAssignedWorkoutPlan(
            workoutPlan,
          ),
        );
      }
    } on ServerException catch (error) {
      return Left(
        ServerFailure(
          message: error.errorMessage,
          code: error.errorCode,
        ),
      );
    } on CacheException catch (error) {
      return Left(
        CacheFailure(
          message: error.errorMessage,
          code: error.errorCode,
        ),
      );
    }
  }

  @override
  Future<Either<Failures, void>>? deleteAssignedWorkoutPlan(
    WorkoutPlanModel workoutPlan,
  ) async {
    try {
      final isNetworkConnected = await networkInfo.isConnected;
      final cache = await local.deleteAssignedWorkoutPlan(workoutPlan);
      if (isNetworkConnected == null || !isNetworkConnected) {
        return Right(
          await syncQueueDao.logSyncAction(
            ListenerEvents.deleteAssignedWorkoutPlan.name,
            'WorkoutPlans',
            workoutPlan.toMap(),
          ),
        );
      } else {
        return Right(
          await remote.deleteAssignedWorkoutPlan(
            workoutPlan,
          ),
        );
      }
    } on ServerException catch (error) {
      return Left(
        ServerFailure(
          message: error.errorMessage,
          code: error.errorCode,
        ),
      );
    } on CacheException catch (error) {
      return Left(
        CacheFailure(
          message: error.errorMessage,
          code: error.errorCode,
        ),
      );
    }
  }

  @override
  Future<Either<Failures, void>>? deleteWorkoutPlan(
      WorkoutPlanModel workoutPlan) async {
    try {
      final isNetworkConnected = await networkInfo.isConnected;
      final cache = await local.deleteWorkoutPlan(workoutPlan);
      if (isNetworkConnected == null || !isNetworkConnected) {
        return Right(
          await syncQueueDao.logSyncAction(
            ListenerEvents.deleteWorkoutPlan.name,  
            'WorkoutPlans',
            workoutPlan.toMap(),
          ),
        );
      } else {
        return Right(
          await remote.deleteWorkoutPlan(
            workoutPlan,
          ),
        );
      }
    } on ServerException catch (error) {
      return Left(
        ServerFailure(
          message: error.errorMessage,
          code: error.errorCode,
        ),
      );
    } on CacheException catch (error) {
      return Left(
        CacheFailure(
          message: error.errorMessage,
          code: error.errorCode,
        ),
      );
    }
  }
}
