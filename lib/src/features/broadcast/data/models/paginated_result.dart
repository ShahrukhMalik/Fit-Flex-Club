import 'package:fit_flex_club/src/features/broadcast/data/models/announcement_model.dart';

/// Result model for paginated announcements.
///
/// Uses a primitive `createdAt` (millis-since-epoch) cursor instead of a
/// Firestore `DocumentSnapshot` so pagination state can cross the
/// domain/presentation boundary without leaking `cloud_firestore` types.
class PaginatedAnnouncementsResult {
  final List<AnnouncementModel> announcements;

  /// `createdAt` of the last announcement in this page. It must be paired with
  /// [lastAnnouncementId] because several posts can share a millisecond.
  final int? lastCreatedAt;

  /// Firestore document id of the final item in this page.
  final String? lastAnnouncementId;
  final bool hasMore;

  const PaginatedAnnouncementsResult({
    required this.announcements,
    this.lastCreatedAt,
    this.lastAnnouncementId,
    required this.hasMore,
  });

  /// Create empty result for initial state or errors
  factory PaginatedAnnouncementsResult.empty() {
    return const PaginatedAnnouncementsResult(
      announcements: [],
      lastCreatedAt: null,
      lastAnnouncementId: null,
      hasMore: false,
    );
  }
}
