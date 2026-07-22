import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:fit_flex_club/src/core/util/error/failures.dart';
import 'package:fit_flex_club/src/core/util/usecase/usecase.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/workout_plan_model.dart';
import 'package:fit_flex_club/src/features/workout_management/domain/repositories/workout_management_repository.dart';
import 'package:fit_flex_club/src/features/workout_management/domain/usecases/workout_plan_management_usecase.dart';
import 'package:injectable/injectable.dart';

///[Marker Interface] fully hydrates a trainer plan by id (for editing).
abstract class GetWorkoutPlanByIdUsecase extends WorkoutPlanManagementUsecase
    implements UseCase<WorkoutPlanModel?, Params> {}

class Params extends Equatable {
  final String planId;

  const Params({
    required this.planId,
  });

  @override
  List<Object?> get props => [planId];
}

@Singleton(as: GetWorkoutPlanByIdUsecase)
class GetWorkoutPlanByIdUsecaseImpl extends GetWorkoutPlanByIdUsecase {
  final WorkoutManagementRepository workoutManagementRepository;

  GetWorkoutPlanByIdUsecaseImpl({required this.workoutManagementRepository});

  @override
  Future<Either<Failures, WorkoutPlanModel?>?>? call(Params params) {
    return workoutManagementRepository.getWorkoutPlanById(params.planId);
  }
}
