// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:typed_data';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:image_picker/image_picker.dart';
import 'package:injectable/injectable.dart';

import 'package:fit_flex_club/src/core/util/error/failures.dart';
import 'package:fit_flex_club/src/features/broadcast/domain/entities/announcement_entity.dart';
import 'package:fit_flex_club/src/features/broadcast/domain/usecases/post_announcement_usecase.dart';

part 'postannouncement_state.dart';

@injectable
class PostAnnouncementCubit extends Cubit<PostAnnouncementState> {
  final PostAnnouncementUsecase postAnnouncementUsecase;
  final ImagePicker _picker = ImagePicker();
  PostAnnouncementCubit(
    this.postAnnouncementUsecase,
  ) : super(PostAnnouncementInitial());

  XFile? file;

  void removeMedia() => emit(PostAnnouncementInitial());

  Future<void> postAnnouncement(Announcement announcement) async {
    emit(PostAnnouncementLoading());
    final result = await postAnnouncementUsecase(
      Params(
        announcement: announcement,
      ),
    );
    result?.fold(
      (l) {
        emit(PostAnnouncementError(l));
      },
      (r) {
        emit(PostAnnouncementComplete());
      },
    );
  }

  Future<void> pickImage() async {
    try {
      // Request a JPEG-quality rendition on iOS. The original asset can be HEIC
      // or HDR/wide-gamut, which `Image.memory` may render with inverted-looking
      // colours in the composer preview on some iOS versions.
      file = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 95,
      );
      if (file != null) {
        emit(
          MediaPicked(
            await file!.readAsBytes(),
            MediaType.image,
            path: file!.path,
          ),
        );
      } else {
        // User cancelled the picker: no change.
        emit(MediaPickerInitial());
      }
    } catch (e) {
      // e.g. photo-library permission denied/restricted. Give a recoverable
      // message instead of an unhandled exception.
      emit(const MediaPickerError(
        "Couldn't open your photos. Check photo permission in Settings and try again.",
      ));
    }
  }

  Future<void> pickVideo() async {
    try {
      file = await _picker.pickVideo(source: ImageSource.gallery);
      if (file != null) {
        // Carry the file path instead of the bytes: video is streamed to
        // storage via putFile, so we never hold the whole file in memory.
        emit(MediaPicked(null, MediaType.video, path: file!.path));
      } else {
        // User cancelled the picker: no change.
        emit(MediaPickerInitial());
      }
    } catch (e) {
      emit(const MediaPickerError(
        "Couldn't open your videos. Check permission in Settings and try again.",
      ));
    }
  }
}
