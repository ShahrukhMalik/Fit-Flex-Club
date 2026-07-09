// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';
import 'package:fit_flex_club/src/core/util/error/failures.dart'
    show CacheFailure, Failures;
import 'package:fit_flex_club/src/core/util/usecase/usecase.dart';
import 'package:fit_flex_club/src/features/broadcast/domain/entities/announcement_entity.dart';
import 'package:fit_flex_club/src/features/broadcast/domain/usecases/fetch_announcements_paginated_usecase.dart';
import 'package:injectable/injectable.dart';

import 'package:fit_flex_club/src/features/broadcast/domain/usecases/watch_announcement_usecase.dart';

part 'watchannouncement_state.dart';

@injectable
class WatchAnnouncementCubit extends Cubit<WatchAnnouncementState> {
  final WatchAnnouncementUsecase watchAnnouncementUsecase;
  final FetchAnnouncementsPaginatedUsecase fetchAnnouncementsPaginatedUsecase;

  StreamSubscription<List<Announcement>>? _announcementSubscription;

  // Pagination state
  List<Announcement> _announcements = [];
  DocumentSnapshot? _lastDocument;
  bool _hasMore = true;
  bool _isLoadingMore = false;
  static const int _pageSize = 10;

  WatchAnnouncementCubit(
    this.watchAnnouncementUsecase,
    this.fetchAnnouncementsPaginatedUsecase,
  ) : super(WatchAnnouncementInitial());

  bool _isFirstLoad = true;

  /// Initial load - use stream for real-time updates
  Future<void> getAnnouncements() async {
    // Cancel existing subscription if any (handles cubit reuse)
    await _announcementSubscription?.cancel();
    _announcementSubscription = null;

    // Reset first load flag for fresh start
    _isFirstLoad = true;

    // Emit loading state immediately to prevent grey screen on first load
    emit(WatchAnnouncementLoading());

    final result = await watchAnnouncementUsecase(NoParams());

    result?.fold(
      (l) {
        emit(
          WatchAnnouncementError(
            failure: l,
          ),
        );
      },
      (announcementsStream) {
        _announcementSubscription = announcementsStream.listen(
          (announcements) {
            _announcements = announcements;
            // Use _isFirstLoad for the first emission, then set it to false
            final isFirst = _isFirstLoad;
            _isFirstLoad = false;
            emit(
              WatchAnnouncementComplete(
                announcements: announcements,
                firstLoad: isFirst,
                hasMore: _hasMore,
                isLoadingMore: false,
              ),
            );
          },
          onError: (error) {
            emit(
              WatchAnnouncementError(
                failure: CacheFailure(
                  message: error.toString(),
                ),
              ),
            );
          },
        );
      },
    );
  }

  /// Load more announcements for pagination
  Future<void> loadMoreAnnouncements() async {
    if (_isLoadingMore || !_hasMore) return;

    _isLoadingMore = true;

    // Emit loading more state
    if (state is WatchAnnouncementComplete) {
      emit((state as WatchAnnouncementComplete).copyWith(isLoadingMore: true));
    }

    final result = await fetchAnnouncementsPaginatedUsecase(
      FetchAnnouncementsPaginatedParams(
        lastDocument: _lastDocument,
        limit: _pageSize,
      ),
    );

    result?.fold(
      (failure) {
        _isLoadingMore = false;
        emit(
          WatchAnnouncementError(failure: failure),
        );
      },
      (paginatedResult) {
        _lastDocument = paginatedResult.lastDocument;
        _hasMore = paginatedResult.hasMore;
        _isLoadingMore = false;

        // AnnouncementModel extends Announcement, so we can cast directly
        final newAnnouncements =
            paginatedResult.announcements.cast<Announcement>().toList();

        // Deduplicate by ID
        final existingIds = _announcements.map((a) => a.id).toSet();
        final uniqueNew =
            newAnnouncements.where((a) => !existingIds.contains(a.id)).toList();

        _announcements = [..._announcements, ...uniqueNew];

        emit(
          WatchAnnouncementComplete(
            announcements: _announcements,
            firstLoad: false,
            hasMore: _hasMore,
            isLoadingMore: false,
          ),
        );
      },
    );
  }

  /// Refresh announcements from the beginning
  Future<void> refreshAnnouncements() async {
    _lastDocument = null;
    _hasMore = true;
    _announcements = [];
    _isFirstLoad = true;

    await getAnnouncements();
  }

  @override
  Future<void> close() {
    _announcementSubscription?.cancel();
    return super.close();
  }
}
