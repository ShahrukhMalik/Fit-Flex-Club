part of 'watchannouncement_cubit.dart';

abstract class WatchAnnouncementState extends Equatable {
  const WatchAnnouncementState();

  @override
  List<Object> get props => [];
}

class WatchAnnouncementInitial extends WatchAnnouncementState {}

class WatchAnnouncementLoading extends WatchAnnouncementState {}

class WatchAnnouncementError extends WatchAnnouncementState {
  final Failures failure;

  const WatchAnnouncementError({required this.failure});
}

class WatchAnnouncementComplete extends WatchAnnouncementState {
  final List<Announcement> announcements;
  final bool firstLoad;
  final bool hasMore;
  final bool isLoadingMore;

  const WatchAnnouncementComplete({
    required this.announcements,
    this.firstLoad = false,
    this.hasMore = true,
    this.isLoadingMore = false,
  });

  WatchAnnouncementComplete copyWith({
    List<Announcement>? announcements,
    bool? firstLoad,
    bool? hasMore,
    bool? isLoadingMore,
  }) {
    return WatchAnnouncementComplete(
      announcements: announcements ?? this.announcements,
      firstLoad: firstLoad ?? this.firstLoad,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }

  @override
  List<Object> get props => [announcements, firstLoad, hasMore, isLoadingMore];
}
