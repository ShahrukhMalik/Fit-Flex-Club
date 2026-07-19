import 'package:fit_flex_club/src/features/broadcast/data/models/announcement_model.dart';

/// Result model for paginated announcements.
///
/// Uses a primitive `createdAt` (millis-since-epoch) cursor instead of a
/// Firestore `DocumentSnapshot` so pagination state can cross the
/// domain/presentation boundary without leaking `cloud_firestore` types.
class PaginatedAnnouncementsResult {
  final List<AnnouncementModel> announcements;

  /// `createdAt` of the last announcement in this page. Pass back as the
  /// cursor to fetch the next (older) page. Null when the page is empty.
  final int? lastCreatedAt;
  final bool hasMore;

  const PaginatedAnnouncementsResult({
    required this.announcements,
    this.lastCreatedAt,
    required this.hasMore,
  });

  /// Create empty result for initial state or errors
  factory PaginatedAnnouncementsResult.empty() {
    return const PaginatedAnnouncementsResult(
      announcements: [],
      lastCreatedAt: null,
      hasMore: false,
    );
  }
}
