part of 'postannouncement_cubit.dart';

enum MediaType { image, video }

abstract class PostAnnouncementState extends Equatable {
  const PostAnnouncementState();

  @override
  List<Object> get props => [];
}

class PostAnnouncementInitial extends PostAnnouncementState {}

class PostAnnouncementLoading extends PostAnnouncementState {}

class PostAnnouncementComplete extends PostAnnouncementState {}

class PostAnnouncementError extends PostAnnouncementState {
  final Failures failure;
  const PostAnnouncementError(this.failure);
}

class MediaPickerInitial extends PostAnnouncementState {}

/// Media selection failed (e.g. permission denied or the file could not be
/// read). Carries a user-facing, recoverable message.
class MediaPickerError extends PostAnnouncementState {
  final String message;
  const MediaPickerError(this.message);

  @override
  List<Object> get props => [message];
}

class MediaPicked extends PostAnnouncementState {
  /// In-memory bytes (used for images). Null for video, which is streamed by
  /// [path] to avoid loading the whole file into memory.
  final Uint8List? bytes;
  final String? path;
  final MediaType type;

  const MediaPicked(this.bytes, this.type, {this.path});

  @override
  List<Object> get props => [if (bytes != null) bytes!, if (path != null) path!, type];
}
