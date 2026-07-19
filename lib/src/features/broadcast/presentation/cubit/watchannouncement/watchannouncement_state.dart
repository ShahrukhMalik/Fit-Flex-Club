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

  /// True when the most recent remote load failed (offline / transient error).
  /// Lets the UI show a "couldn't load, retry" state instead of misreporting an
  /// empty feed as "No announcements".
  final bool loadFailed;

  const WatchAnnouncementComplete({
    required this.announcements,
    this.firstLoad = false,
    this.hasMore = true,
    this.isLoadingMore = false,
    this.loadFailed = false,
  });

  WatchAnnouncementComplete copyWith({
    List<Announcement>? announcements,
    bool? firstLoad,
    bool? hasMore,
    bool? isLoadingMore,
    bool? loadFailed,
  }) {
    return WatchAnnouncementComplete(
      announcements: announcements ?? this.announcements,
      firstLoad: firstLoad ?? this.firstLoad,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadFailed: loadFailed ?? this.loadFailed,
    );
  }

  @override
  List<Object> get props =>
      [announcements, firstLoad, hasMore, isLoadingMore, loadFailed];
}
