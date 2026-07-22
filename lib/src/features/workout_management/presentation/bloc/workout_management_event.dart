part of 'workout_management_bloc.dart';

abstract class WorkoutManagementEvent extends Equatable {
  const WorkoutManagementEvent();
}

class GetExercisesEvent extends WorkoutManagementEvent {
  @override
  List<Object?> get props => [];
}

class GetWorkoutPlansEvent extends WorkoutManagementEvent {
  @override
  List<Object?> get props => [];
}

class GetWorkoutPlansForClientEvent extends WorkoutManagementEvent {
  final String clientId;

  const GetWorkoutPlansForClientEvent({required this.clientId});
  @override
  List<Object?> get props => [clientId];
}

/// Fully hydrate a trainer plan (with subcollections) by id, before editing it.
class GetWorkoutPlanByIdEvent extends WorkoutManagementEvent {
  final String planId;

  const GetWorkoutPlanByIdEvent({required this.planId});
  @override
  List<Object?> get props => [planId];
}

class UpdateWorkoutPlanEvent extends WorkoutManagementEvent {
  final WorkoutPlanModel workoutPlan;

  const UpdateWorkoutPlanEvent({required this.workoutPlan});

  @override
  List<Object?> get props => [workoutPlan];
}

class DeleteWorkoutPlanEvent extends WorkoutManagementEvent {
  final WorkoutPlanModel workoutPlan;

  const DeleteWorkoutPlanEvent({required this.workoutPlan});

  @override
  List<Object?> get props => [workoutPlan];
}

class DeleteAssignedWorkoutPlanEvent extends WorkoutManagementEvent {
  final WorkoutPlanModel workoutPlan;

  const DeleteAssignedWorkoutPlanEvent({required this.workoutPlan});

  @override
  List<Object?> get props => [workoutPlan];
}

class AssignWorkoutPlanEvent extends WorkoutManagementEvent {
  final WorkoutPlanModel workoutPlan;

  const AssignWorkoutPlanEvent({required this.workoutPlan});

  @override
  List<Object?> get props => [workoutPlan];
}

class UpdateAssignedPlanEvent extends WorkoutManagementEvent {
  final WorkoutPlanModel workoutPlan;

  const UpdateAssignedPlanEvent({required this.workoutPlan});

  @override
  List<Object?> get props => [workoutPlan];
}

class CreateWorkoutPlanEvent extends WorkoutManagementEvent {
  final WorkoutPlanModel workoutPlan;

  const CreateWorkoutPlanEvent({required this.workoutPlan});

  @override
  List<Object?> get props => [workoutPlan];
}
