// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:fit_flex_club/src/core/util/usecase/usecase.dart';
import 'package:fit_flex_club/src/features/broadcast/domain/entities/announcement_entity.dart';
import 'package:fit_flex_club/src/features/broadcast/domain/usecases/fetch_announcements_paginated_usecase.dart';
import 'package:fit_flex_club/src/features/broadcast/domain/usecases/watch_new_announcements_usecase.dart';
import 'package:injectable/injectable.dart';

import 'package:fit_flex_club/src/core/util/error/failures.dart' show Failures;
import 'package:fit_flex_club/src/features/broadcast/domain/usecases/watch_announcement_usecase.dart';

part 'watchannouncement_state.dart';

/// Drives the announcements feed the way modern social feeds work.
///
/// The feed is a **stable, in-memory, paginated list owned by this cubit** — it
/// is never re-materialised from a live query of the whole table. Changes are
/// applied granularly:
///   * cold start  -> seed instantly from the local cache (one-shot), then
///                    reconcile with the first remote page;
///   * scroll down -> append the next (older) page;
///   * new post    -> a BOUNDED listener (createdAt > newest loaded) prepends
///                    only the new items;
///   * pull-refresh-> re-fetch the head page and merge in place.
///
/// Because a like/comment no longer flows through a whole-feed stream, tapping a
/// reaction does not reload the list; only the affected card updates (via the
/// page's per-item reaction notifier).
@injectable
class WatchAnnouncementCubit extends Cubit<WatchAnnouncementState> {
  final WatchAnnouncementUsecase watchAnnouncementUsecase;
  final FetchAnnouncementsPaginatedUsecase fetchAnnouncementsPaginatedUsecase;
  final WatchNewAnnouncementsUsecase watchNewAnnouncementsUsecase;

  // Subscription for the bounded "new posts" listener only.
  StreamSubscription<List<Announcement>>? _newPostsSubscription;

  // In-memory feed, always kept sorted by createdAt descending.
  final List<Announcement> _items = [];

  // Pagination + real-time cursors (createdAt millis).
  int? _oldestCreatedAt; // cursor for the next (older) page
  String? _oldestAnnouncementId;
  int? _newestCreatedAt; // cursor for the head listener
  bool _hasMore = true;
  bool _isLoadingMore = false;
  static const int _pageSize = 10;

  WatchAnnouncementCubit(
    this.watchAnnouncementUsecase,
    this.fetchAnnouncementsPaginatedUsecase,
    this.watchNewAnnouncementsUsecase,
  ) : super(WatchAnnouncementInitial());

  /// Cold start.
  Future<void> getAnnouncements() async {
    await _newPostsSubscription?.cancel();
    _newPostsSubscription = null;
    _items.clear();
    _oldestCreatedAt = null;
    _oldestAnnouncementId = null;
    _newestCreatedAt = null;
    _hasMore = true;
    _isLoadingMore = false;

    // The initial spinner is driven by this Loading state (and the page's
    // fallback), so an empty Complete later always means "resolved, no posts".
    emit(WatchAnnouncementLoading());

    // 1) Seed instantly from the local cache (offline-capable).
    await _seedFromCache();

    // 2) Reconcile with the freshest page from the server.
    await _fetchPage(reset: true);

    // 3) Start listening for brand-new posts to prepend incrementally.
    await _armNewPostsListener();
  }

  /// Infinite scroll: append the next older page.
  Future<void> loadMoreAnnouncements() => _fetchPage(reset: false);

  /// Pull-to-refresh: re-fetch the head page, merge in place, re-arm listener.
  Future<void> refreshAnnouncements() async {
    _oldestCreatedAt = null;
    _oldestAnnouncementId = null;
    _hasMore = true;
    await _fetchPage(reset: true);
    await _armNewPostsListener();
  }

  Future<void> _seedFromCache() async {
    try {
      final result = await watchAnnouncementUsecase(NoParams());
      if (isClosed) return;
      await result?.fold(
        (_) async {}, // cache miss/errors are non-fatal; remote fetch follows
        (cacheStream) async {
          try {
            final cached = await cacheStream.first;
            if (isClosed || cached.isEmpty) return;
            _upsertAll(cached);
            _emitComplete();
          } catch (_) {
            // Ignore cache read errors; the remote fetch will populate the feed.
          }
        },
      );
    } catch (_) {
      // Cache seeding is best-effort and must never stall cold start; the
      // remote fetch that follows populates the feed.
    }
  }

  Future<void> _fetchPage({required bool reset}) async {
    if (_isLoadingMore) return;
    if (!reset && !_hasMore) return;

    _isLoadingMore = true;
    if (state is WatchAnnouncementComplete) {
      emit((state as WatchAnnouncementComplete).copyWith(isLoadingMore: true));
    }

    try {
      final result = await fetchAnnouncementsPaginatedUsecase(
        FetchAnnouncementsPaginatedParams(
          lastCreatedAt: reset ? null : _oldestCreatedAt,
          lastAnnouncementId: reset ? null : _oldestAnnouncementId,
          limit: _pageSize,
        ),
      );
      if (isClosed) return;

      if (result == null) {
        _emitComplete(hasMoreOverride: false, loadFailed: true);
        return;
      }

      result.fold(
        (failure) {
          // Non-fatal: the in-memory list stays on screen. Never trip the
          // page's fatal error handler for a failed remote page (e.g. offline).
          // Flag the failure so an empty feed is not misreported as "No
          // announcements".
          _emitComplete(hasMoreOverride: false, loadFailed: true);
        },
        (page) {
          _upsertAll(page.announcements);
          _hasMore = page.hasMore;
          if (reset) {
            // Cache entries are only for immediate display. They must never
            // define a server pagination cursor because they can be stale, from
            // an older app session, or far beyond the first server page.
            _oldestCreatedAt = page.lastCreatedAt;
            _oldestAnnouncementId = page.lastAnnouncementId;
            _newestCreatedAt = page.announcements.isNotEmpty
                ? page.announcements.first.createdAt.millisecondsSinceEpoch
                : null;
          } else {
            _oldestCreatedAt = page.lastCreatedAt ?? _oldestCreatedAt;
            _oldestAnnouncementId =
                page.lastAnnouncementId ?? _oldestAnnouncementId;
          }
          _emitComplete();
        },
      );
    } catch (_) {
      // Any thrown error (not just a Left failure) must resolve to a Complete
      // state; otherwise the cubit is stuck in Loading and the feed stays blank
      // with an endless spinner — the reported iOS symptom.
      if (!isClosed) _emitComplete(hasMoreOverride: false, loadFailed: true);
    } finally {
      _isLoadingMore = false;
    }
  }

  Future<void> _armNewPostsListener() async {
    try {
      await _newPostsSubscription?.cancel();
      _newPostsSubscription = null;

      final result = await watchNewAnnouncementsUsecase(
        WatchNewAnnouncementsParams(afterCreatedAt: _newestCreatedAt ?? 0),
      );
      if (isClosed) return;

      result?.fold(
        (_) {}, // offline / not-available: nothing to stream, cache already shown
        (newPostsStream) {
          _newPostsSubscription = newPostsStream.listen(
            (newItems) {
              if (isClosed || newItems.isEmpty) return;
              _upsertAll(newItems);
              final newestIncoming = newItems
                  .map((item) => item.createdAt.millisecondsSinceEpoch)
                  .reduce((a, b) => a > b ? a : b);
              _newestCreatedAt =
                  _newestCreatedAt == null || newestIncoming > _newestCreatedAt!
                      ? newestIncoming
                      : _newestCreatedAt;
              _emitComplete();
            },
            onError: (_) {},
          );
        },
      );
    } catch (_) {
      // Real-time listener is best-effort; the already-loaded page stays shown.
    }
  }

  /// Merge items into the feed by id (server data replaces cached data for the
  /// same id), then keep it sorted newest-first. Refreshes the cursors.
  void _upsertAll(List<Announcement> incoming) {
    final byId = {for (final a in _items) a.id: a};
    for (final a in incoming) {
      byId[a.id] = a;
    }
    _items
      ..clear()
      ..addAll(byId.values);
    _items.sort((a, b) {
      final createdAtOrder = b.createdAt.compareTo(a.createdAt);
      return createdAtOrder != 0 ? createdAtOrder : b.id.compareTo(a.id);
    });
  }

  void _emitComplete({bool? hasMoreOverride, bool loadFailed = false}) {
    emit(
      WatchAnnouncementComplete(
        announcements: List<Announcement>.unmodifiable(_items),
        firstLoad: false,
        hasMore: hasMoreOverride ?? _hasMore,
        isLoadingMore: false,
        loadFailed: loadFailed,
      ),
    );
  }

  @override
  Future<void> close() {
    _newPostsSubscription?.cancel();
    return super.close();
  }
}
