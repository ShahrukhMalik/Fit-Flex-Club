import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:fit_flex_club/src/core/util/api/api_service.dart';
import 'package:fit_flex_club/src/core/util/error/exceptions.dart';
import 'package:fit_flex_club/src/core/util/error/failures.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/exercise_gif_model.dart';
import 'package:injectable/injectable.dart';

part 'getgifurl_state.dart';

@injectable
class GetgifurlCubit extends Cubit<GetgifurlState> {
  final ApiService _apiService;
  
  GetgifurlCubit({required ApiService apiService}) 
      : _apiService = apiService,
        super(GetgifurlInitial());

  Future<void> getExerciseGif(String exerciseCode) async {
    emit(GetgifurlLoading());
    try {
      // Step 1: Fetch JSON (instructions) FIRST - fast response (~120ms)
      final ExerciseGifModel exerciseGifModel =
          await _apiService.fetchGifUrl(exerciseCode);
      
      // Step 2: Emit instructions immediately so UI can show them
      emit(GetgifurlInstructionsLoaded(
        exerciseGifModel: exerciseGifModel,
        imageLoading: true,
      ));
      
      // Step 3: Fetch image in background (slow ~6-7 seconds)
      final imageBytes = await _apiService.fetchExerciseImage(
        exerciseCode,
        resolution: '360',
      );
      
      // Step 4: Update with image when ready
      if (imageBytes != null && imageBytes.isNotEmpty) {
        emit(GetgifurlComplete(
          exerciseGifModel: exerciseGifModel.copyWith(imageBytes: imageBytes),
        ));
      } else {
        // Image API failed, try fallback to gifUrl
        print('⚠️ Image API failed, attempting gifUrl fallback...');
        if (exerciseGifModel.gifUrl != null && exerciseGifModel.gifUrl!.isNotEmpty) {
          try {
            final fallbackBytes = await _apiService.getUint8ListFromNetworkUrl(
              exerciseGifModel.gifUrl,
            );
            if (fallbackBytes != null && fallbackBytes.isNotEmpty) {
              print('✅ Fallback successful, using gifUrl');
              emit(GetgifurlComplete(
                exerciseGifModel: exerciseGifModel.copyWith(imageBytes: fallbackBytes),
              ));
              return;
            }
          } catch (e) {
            print('❌ Fallback also failed: $e');
          }
        }
        
        // Both failed - show instructions without image
        print('⚠️ No image available, showing instructions only');
        emit(GetgifurlInstructionsLoaded(
          exerciseGifModel: exerciseGifModel,
          imageLoading: false,
        ));
      }
    } on ServerException catch (err) {
      emit(
        GetgifurlError(
          failures: ServerFailure(
            message: err.errorMessage,
          ),
        ),
      );
    }
  }
}
