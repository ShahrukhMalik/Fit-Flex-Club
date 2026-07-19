import 'package:dartz/dartz.dart';
import 'package:fit_flex_club/src/core/util/error/failures.dart';
import 'package:fit_flex_club/src/features/broadcast/data/models/paginated_result.dart';
import 'package:fit_flex_club/src/features/broadcast/domain/entities/announcement_entity.dart';
import 'package:fit_flex_club/src/features/broadcast/domain/entities/comment_entity.dart';
import 'package:fit_flex_club/src/features/broadcast/domain/entities/emoji_entity.dart';
import 'package:fit_flex_club/src/features/broadcast/domain/entities/notification_entity.dart';
import 'package:fit_flex_club/src/features/broadcast/domain/entities/reaction_entity.dart';

abstract class BroadcastRepository {
  ///
  Future<Either<Failures, void>> sendNotification(
    NotificationEntity notification,
  );

  ///
  Future<Either<Failures, List<EmojiEntity>>> getEmojis();

  ///
  Future<Either<Failures, void>> createAnnouncement(
    Announcement announcement,
  );

  ///
  Future<Either<Failures, void>> deleteAnnouncement({
    required String announcementId,
  });

  ///
  Future<Either<Failures, void>> editAnnouncement(
    Announcement announcement,
  );

  /// Local cache stream (single source of truth for cold-start seeding).
  Future<Either<Failures, Stream<List<Announcement>>>> watchAnnouncements();

  /// Bounded real-time stream of announcements newer than [afterCreatedAt].
  /// Emits only new posts so the feed can prepend them incrementally.
  Future<Either<Failures, Stream<List<Announcement>>>> watchNewAnnouncements({
    required int afterCreatedAt,
  });

  ///
  Future<Either<Failures, Stream<List<Comment>>>> watchCommentsByAnnouncementId(
      String announcementId);

  ///
  Future<Either<Failures, Stream<List<Reaction>>>>
      watchReactionsByAnnouncementId(String announcementId);

  ///
  Future<Either<Failures, void>> addComment({
    required String announcementId,
    required Comment comment,
  });

  ///
  Future<Either<Failures, void>> updateComment({
    required String announcementId,
    required Comment comment,
  });

  ///
  Future<Either<Failures, void>> addReaction({
    required String announcementId,
    required Reaction reaction,
  });

  ///
  Future<Either<Failures, void>> updateReaction({
    required String announcementId,
    required Reaction reaction,
  });

  /// Fetch announcements using a stable `(createdAt, document id)` cursor.
  /// Both values are required after the first page so same-millisecond posts
  /// cannot be skipped.
  Future<Either<Failures, PaginatedAnnouncementsResult>>
      fetchAnnouncementsPaginated({
    int? lastCreatedAt,
    String? lastAnnouncementId,
    int limit,
  });
}
