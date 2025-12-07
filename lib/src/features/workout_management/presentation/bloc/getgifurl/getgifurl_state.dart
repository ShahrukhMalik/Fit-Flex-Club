part of 'getgifurl_cubit.dart';

abstract class GetgifurlState extends Equatable {
  const GetgifurlState();

  @override
  List<Object> get props => [];
}

class GetgifurlInitial extends GetgifurlState {}

class GetgifurlLoading extends GetgifurlState {}

// New state: Instructions loaded, image still loading
class GetgifurlInstructionsLoaded extends GetgifurlState {
  final ExerciseGifModel exerciseGifModel;
  final bool imageLoading;
  
  const GetgifurlInstructionsLoaded({
    required this.exerciseGifModel,
    this.imageLoading = true,
  });
  
  @override
  List<Object> get props => [exerciseGifModel, imageLoading];
}

// Complete state: Both instructions AND image loaded
class GetgifurlComplete extends GetgifurlState {
  final ExerciseGifModel exerciseGifModel;
  const GetgifurlComplete({
    required this.exerciseGifModel,
  });
  
  @override
  List<Object> get props => [exerciseGifModel];
}

class GetgifurlError extends GetgifurlState {
  final Failures failures;
  const GetgifurlError({required this.failures});
  
  @override
  List<Object> get props => [failures];
}
