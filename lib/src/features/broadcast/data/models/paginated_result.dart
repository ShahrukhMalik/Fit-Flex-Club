import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fit_flex_club/src/features/broadcast/data/models/announcement_model.dart';

/// Result model for paginated announcements
class PaginatedAnnouncementsResult {
  final List<AnnouncementModel> announcements;
  final DocumentSnapshot? lastDocument;
  final bool hasMore;

  const PaginatedAnnouncementsResult({
    required this.announcements,
    this.lastDocument,
    required this.hasMore,
  });

  /// Create empty result for initial state or errors
  factory PaginatedAnnouncementsResult.empty() {
    return const PaginatedAnnouncementsResult(
      announcements: [],
      lastDocument: null,
      hasMore: false,
    );
  }
}
