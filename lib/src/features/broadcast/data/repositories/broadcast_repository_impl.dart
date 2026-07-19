// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:injectable/injectable.dart';
import 'package:uuid_v4/uuid_v4.dart';

import 'package:fit_flex_club/src/core/common/services/service_locator.dart';
import 'package:fit_flex_club/src/core/util/error/exceptions.dart';
import 'package:fit_flex_club/src/core/util/error/failures.dart';
import 'package:fit_flex_club/src/core/util/network/network_info.dart';
import 'package:fit_flex_club/src/core/util/sharedpref/shared_prefs_util.dart';
import 'package:fit_flex_club/src/features/broadcast/data/datasources/broadcast_remote_datasource.dart';
import 'package:fit_flex_club/src/features/broadcast/data/datasources/local/broadcast_local_datasource.dart';
import 'package:fit_flex_club/src/features/broadcast/data/models/announcement_model.dart';
import 'package:fit_flex_club/src/features/broadcast/data/models/comment_model.dart';
import 'package:fit_flex_club/src/features/broadcast/data/models/paginated_result.dart';
import 'package:fit_flex_club/src/features/broadcast/data/models/reaction_model.dart';
import 'package:fit_flex_club/src/features/broadcast/domain/entities/announcement_entity.dart';
import 'package:fit_flex_club/src/features/broadcast/domain/entities/comment_entity.dart';
import 'package:fit_flex_club/src/features/broadcast/domain/entities/emoji_entity.dart';
import 'package:fit_flex_club/src/features/broadcast/domain/entities/notification_entity.dart';
import 'package:fit_flex_club/src/features/broadcast/domain/entities/reaction_entity.dart';
import 'package:fit_flex_club/src/features/broadcast/domain/repositories/broadcast_repository.dart';
import 'package:fit_flex_club/src/features/broadcast/presentation/pages/fit_flex_post_announcments_page.dart';
import 'package:fit_flex_club/src/features/syncmanager/data/datasources/local/daos/sync_queue_dao.dart';

enum AnnouncementsEvents {
  createEvent,
  editEvent,
  deleteEvent,
  addComment,
  editComment,
  addReaction,
  editReaction
}

@Singleton(as: BroadcastRepository)
class BroadcastRepositoryImpl extends BroadcastRepository {
  final NetworkInfo networkInfo;
  final BroadcastRemoteDatasource broadcastRemoteDatasource;
  final BroadcastLocalDatasource broadcastLocalDatasource;
  final SyncQueueDao syncQueue;
  final SharedPrefsUtil prefs;

  BroadcastRepositoryImpl({
    required this.networkInfo,
    required this.broadcastRemoteDatasource,
    required this.broadcastLocalDatasource,
    required this.syncQueue,
    required this.prefs,
  });
  @override
  Future<Either<Failures, void>> sendNotification(
    NotificationEntity notification,
  ) async {
    final isNetworkConnected = await networkInfo.isConnected;
    if (isNetworkConnected ?? false) {
      try {
        return Right(
          await broadcastRemoteDatasource.sendNotification(notification),
        );
      } on ServerException catch (error) {
        return Left(
          ServerFailure(
            message: error.errorMessage,
            code: error.errorCode,
          ),
        );
      }
    } else {
      return const Left(
        NetworkFailure(
          message: 'No Internet Connection',
        ),
      );
    }
  }

  @override
  Future<Either<Failures, void>> addComment({
    required String announcementId,
    required Comment comment,
  }) async {
    try {
      final isConnected = await networkInfo.isConnected ?? false;
      final authId = getIt<FirebaseAuth>().currentUser?.uid;
      if (authId == null) {
        return Left(
          ServerFailure(
            code: '07',
            message: 'Auth ID not found',
          ),
        );
      }

      final model = CommentModel.fromEntity(
        comment,
      ).copyWith(
        id: UUIDv4().toString(),
        userId: authId,
        userName: prefs.getUserName(),
      );

      await broadcastLocalDatasource.addComment(
        announcementId: announcementId,
        comment: model,
      );

      if (isConnected) {
        await broadcastRemoteDatasource.addComment(
          announcementId: announcementId,
          comment: model,
        );
        return Right(null);
      } else {
        return Right(
          await syncQueue.logSyncAction(
            AnnouncementsEvents.addComment.name,
            "Add Comment",
            model.toJson(),
          ),
        );
      }
    } on ServerException catch (error) {
      return Left(
        ServerFailure(
          message: error.errorMessage,
          code: error.errorCode,
        ),
      );
    } on CacheException catch (error) {
      return Left(
        CacheFailure(
          message: error.errorMessage,
          code: error.errorCode,
        ),
      );
    }
  }

  @override
  Future<Either<Failures, void>> createAnnouncement(
    Announcement announcement,
  ) async {
    try {
      final isConnected = await networkInfo.isConnected ?? false;
      final authId = getIt<FirebaseAuth>().currentUser?.uid;
      if (authId == null) {
        return Left(
          ServerFailure(
            code: '07',
            message: 'Auth ID not found',
          ),
        );
      }

      // Media bytes and the picked file path are intentionally not serialized
      // into the sync queue. Accepting this offline would create a text-only
      // announcement later while telling the trainer their attachment posted.
      if (!isConnected &&
          (announcement.mediaBytes != null || announcement.mediaPath != null)) {
        return const Left(
          NetworkFailure(
            message: 'Media announcements require an internet connection.',
          ),
        );
      }

      final gymId = getIt<SharedPrefsUtil>().getGymId();

      final announcementId =
          'announcement_${gymId ?? authId}_${UUIDv4().toString()}';
      final model = AnnouncementModel.fromEntity(announcement).copyWithModel(
          id: announcementId,
          gymId: announcement.postedFor == PostedFor.Gym ? gymId : null,
          trainerId:
              announcement.postedFor == PostedFor.Trainer ? authId : null,
          trainerName: prefs.getUserName(),
          gymName: prefs.getGymName());

      await broadcastLocalDatasource.createAnnouncement(
        model,
      );

      if (isConnected) {
        final uploadedAnnouncement =
            await broadcastRemoteDatasource.createAnnouncement(
          model,
        );
        await broadcastLocalDatasource.editAnnouncement(uploadedAnnouncement);
        return Right(null);
      } else {
        return Right(
          await syncQueue.logSyncAction(
            AnnouncementsEvents.createEvent.name,
            "Create Announcement",
            model.toJson(),
          ),
        );
      }
    } on ServerException catch (error) {
      return Left(
        ServerFailure(
          message: error.errorMessage,
          code: error.errorCode,
        ),
      );
    } on CacheException catch (error) {
      return Left(
        CacheFailure(
          message: error.errorMessage,
          code: error.errorCode,
        ),
      );
    }
  }

  @override
  Future<Either<Failures, Stream<List<Announcement>>>>
      watchAnnouncements() async {
    // Local cache stream. The feed cubit consumes only its first emission to
    // seed the in-memory list on cold start (instant, offline-capable); it does
    // NOT keep this subscription open, so a like/comment write no longer
    // re-emits and re-materialises the entire feed.
    try {
      final authId = getIt<FirebaseAuth>().currentUser?.uid;
      final gymId = prefs.getGymId();
      final trainerId = prefs.getTrainerId();
      final role = prefs.getAuthRole();
      if (authId == null || role == null) {
        return const Right(Stream<List<Announcement>>.empty());
      }

      // The local database survives sign-out. Filter its cold-start cache by
      // the same audience rules as Firestore so a newly signed-in member never
      // sees another gym's posts, even for a single frame before remote data
      // arrives.
      final cached = broadcastLocalDatasource.watchAnnouncements().map(
            (announcements) => announcements
                .where(
                  (announcement) => _canViewAnnouncement(
                    announcement,
                    authId: authId,
                    role: role,
                    trainerId: trainerId,
                    gymId: gymId,
                  ),
                )
                .cast<Announcement>()
                .toList(),
          );
      return Right(cached);
    } on ServerException catch (error) {
      return Left(
        ServerFailure(
          message: error.errorMessage,
          code: error.errorCode,
        ),
      );
    } on CacheException catch (error) {
      return Left(
        CacheFailure(
          message: error.errorMessage,
          code: error.errorCode,
        ),
      );
    }
  }

  static bool _canViewAnnouncement(
    Announcement announcement, {
    required String authId,
    required String role,
    required String? trainerId,
    required String? gymId,
  }) {
    final trainerScope = role == 'client' ? trainerId : authId;
    // Match the remote query's fail-closed behaviour. Without this guard,
    // `null == null` would expose every cached gym announcement to a client
    // whose trainer id has not been restored yet.
    if (trainerScope == null) return false;
    return announcement.trainerId == trainerScope ||
        (gymId != null && announcement.gymId == gymId);
  }

  @override
  Future<Either<Failures, Stream<List<Announcement>>>> watchNewAnnouncements({
    required int afterCreatedAt,
  }) async {
    try {
      final isConnected = await networkInfo.isConnected ?? false;
      if (!isConnected) {
        // Nothing to stream while offline; the cached feed already shows.
        return Right(Stream<List<Announcement>>.empty());
      }

      final remoteStream =
          await broadcastRemoteDatasource.watchNewAnnouncements(
        afterCreatedAt: afterCreatedAt,
      );

      // Write new posts through to the local cache before handing them to the
      // cubit. The subscription is owned by the caller (cubit), so it is torn
      // down with the screen — no lingering singleton subscription.
      final synced = remoteStream.asyncMap((items) async {
        if (items.isNotEmpty) {
          await broadcastLocalDatasource.insertAnnouncements(items);
        }
        return items.cast<Announcement>();
      });

      return Right(synced);
    } on ServerException catch (error) {
      return Left(
        ServerFailure(message: error.errorMessage, code: error.errorCode),
      );
    } on CacheException catch (error) {
      return Left(
        CacheFailure(message: error.errorMessage, code: error.errorCode),
      );
    }
  }

  @override
  Future<Either<Failures, void>> addReaction({
    required String announcementId,
    required Reaction reaction,
  }) async {
    try {
      final isConnected = await networkInfo.isConnected ?? false;
      final authId = getIt<FirebaseAuth>().currentUser?.uid;
      if (authId == null) {
        return Left(
          ServerFailure(
            code: '07',
            message: 'Auth ID not found',
          ),
        );
      }

      final model = ReactionModel.fromEntity(
        reaction,
      ).copyWith(
        id: authId,
        userId: authId,
        userName: prefs.getUserName(),
      );

      await broadcastLocalDatasource.addReaction(
        announcementId: announcementId,
        reaction: model,
      );

      if (isConnected) {
        await broadcastRemoteDatasource.addReaction(
          announcementId: announcementId,
          reaction: model,
        );
        return Right(null);
      } else {
        return Right(
          await syncQueue.logSyncAction(
            AnnouncementsEvents.addReaction.name,
            "Add Reaction",
            model.toJson(),
          ),
        );
      }
    } on ServerException catch (error) {
      return Left(
        ServerFailure(
          message: error.errorMessage,
          code: error.errorCode,
        ),
      );
    } on CacheException catch (error) {
      return Left(
        CacheFailure(
          message: error.errorMessage,
          code: error.errorCode,
        ),
      );
    }
  }

  @override
  Future<Either<Failures, void>> updateComment({
    required String announcementId,
    required Comment comment,
  }) async {
    try {
      final isConnected = await networkInfo.isConnected ?? false;
      final authId = getIt<FirebaseAuth>().currentUser?.uid;
      if (authId == null) {
        return Left(
          ServerFailure(
            code: '07',
            message: 'Auth ID not found',
          ),
        );
      }

      await broadcastLocalDatasource.updateComment(
        announcementId: announcementId,
        comment: CommentModel.fromEntity(
          comment,
        ),
      );

      if (isConnected) {
        await broadcastRemoteDatasource.updateComment(
          announcementId: announcementId,
          comment: CommentModel.fromEntity(
            comment,
          ),
        );
        return Right(null);
      } else {
        return Right(
          await syncQueue.logSyncAction(
            AnnouncementsEvents.editComment.name,
            "Edit Comment",
            CommentModel.fromEntity(comment).toJson(),
          ),
        );
      }
    } on ServerException catch (error) {
      return Left(
        ServerFailure(
          message: error.errorMessage,
          code: error.errorCode,
        ),
      );
    } on CacheException catch (error) {
      return Left(
        CacheFailure(
          message: error.errorMessage,
          code: error.errorCode,
        ),
      );
    }
  }

  @override
  Future<Either<Failures, void>> updateReaction({
    required String announcementId,
    required Reaction reaction,
  }) async {
    try {
      final isConnected = await networkInfo.isConnected ?? false;
      final authId = getIt<FirebaseAuth>().currentUser?.uid;
      if (authId == null) {
        return Left(
          ServerFailure(
            code: '07',
            message: 'Auth ID not found',
          ),
        );
      }

      final model = ReactionModel.fromEntity(
        reaction,
      );

      await broadcastLocalDatasource.updateReaction(
        announcementId: announcementId,
        reaction: model,
      );

      if (isConnected) {
        await broadcastRemoteDatasource.updateReaction(
          announcementId: announcementId,
          reaction: model,
        );
        return Right(null);
      } else {
        return Right(
          await syncQueue.logSyncAction(
            AnnouncementsEvents.editReaction.name,
            "Edit Reaction",
            model.toJson(),
          ),
        );
      }
    } on ServerException catch (error) {
      return Left(
        ServerFailure(
          message: error.errorMessage,
          code: error.errorCode,
        ),
      );
    } on CacheException catch (error) {
      return Left(
        CacheFailure(
          message: error.errorMessage,
          code: error.errorCode,
        ),
      );
    }
  }

  @override
  Future<Either<Failures, void>> deleteAnnouncement({
    required String announcementId,
  }) async {
    try {
      final isConnected = await networkInfo.isConnected ?? false;
      final authId = getIt<FirebaseAuth>().currentUser?.uid;
      if (authId == null) {
        return Left(
          ServerFailure(
            code: '07',
            message: 'Auth ID not found',
          ),
        );
      }

      await broadcastLocalDatasource.deleteAnnouncement(
        announcementId: announcementId,
      );

      if (isConnected) {
        await broadcastRemoteDatasource.deleteAnnouncement(
            announcementId: announcementId);
        return Right(null);
      } else {
        return Right(
          await syncQueue.logSyncAction(
            AnnouncementsEvents.deleteEvent.name,
            "Delete Announcement",
            {'announcementId': announcementId},
          ),
        );
      }
    } on ServerException catch (error) {
      return Left(
        ServerFailure(
          message: error.errorMessage,
          code: error.errorCode,
        ),
      );
    } on CacheException catch (error) {
      return Left(
        CacheFailure(
          message: error.errorMessage,
          code: error.errorCode,
        ),
      );
    }
  }

  @override
  Future<Either<Failures, void>> editAnnouncement(
    Announcement announcement,
  ) async {
    try {
      final isConnected = await networkInfo.isConnected ?? false;
      final authId = getIt<FirebaseAuth>().currentUser?.uid;
      if (authId == null) {
        return Left(
          ServerFailure(
            code: '07',
            message: 'Auth ID not found',
          ),
        );
      }

      final model = AnnouncementModel.fromEntity(announcement);

      await broadcastLocalDatasource.editAnnouncement(
        model,
      );

      if (isConnected) {
        await broadcastRemoteDatasource.editAnnouncement(
          model,
        );
        return Right(null);
      } else {
        return Right(
          await syncQueue.logSyncAction(
            AnnouncementsEvents.editEvent.name,
            "Edit Announcement",
            model.toJson(),
          ),
        );
      }
    } on ServerException catch (error) {
      return Left(
        ServerFailure(
          message: error.errorMessage,
          code: error.errorCode,
        ),
      );
    } on CacheException catch (error) {
      return Left(
        CacheFailure(
          message: error.errorMessage,
          code: error.errorCode,
        ),
      );
    }
  }

  @override
  Future<Either<Failures, Stream<List<Comment>>>> watchCommentsByAnnouncementId(
    String announcementId,
  ) async {
    try {
      final isConnected = await networkInfo.isConnected ?? false;
      final localCommentsStream = await broadcastLocalDatasource
          .watchCommentsByAnnouncementId(announcementId);

      if (!isConnected) {
        return Right(localCommentsStream);
      }

      // Bridge remote -> local for the lifetime of THIS subscription only.
      // The subscriptions are owned by the returned stream (not by a shared
      // field on this singleton), so multiple concurrent watchers no longer
      // cancel each other's remote sync.
      final remoteCommentsStream = await broadcastRemoteDatasource
          .watchCommentsByAnnouncementId(announcementId);

      final controller = StreamController<List<Comment>>();
      StreamSubscription<List<Comment>>? localSub;
      StreamSubscription<List<CommentModel>>? remoteSub;

      controller.onListen = () {
        localSub = localCommentsStream.listen(
          controller.add,
          onError: controller.addError,
        );
        remoteSub = remoteCommentsStream.listen(
          (remoteComments) async {
            await broadcastLocalDatasource.insertComments(remoteComments);
          },
          onError: (_) {},
          cancelOnError: false,
        );
      };
      controller.onCancel = () async {
        await localSub?.cancel();
        await remoteSub?.cancel();
      };

      return Right(controller.stream);
    } on ServerException catch (error) {
      return Left(
        ServerFailure(
          message: error.errorMessage,
          code: error.errorCode,
        ),
      );
    } on CacheException catch (error) {
      return Left(
        CacheFailure(
          message: error.errorMessage,
          code: error.errorCode,
        ),
      );
    }
  }

  @override
  Future<Either<Failures, Stream<List<Reaction>>>>
      watchReactionsByAnnouncementId(
    String announcementId,
  ) async {
    try {
      final isConnected = await networkInfo.isConnected ?? false;
      final localReactionsStream = await broadcastLocalDatasource
          .watchReactionsByAnnouncementId(announcementId);

      if (!isConnected) {
        return Right(localReactionsStream);
      }

      // Bridge remote -> local, scoped to this subscription's lifetime (see
      // watchCommentsByAnnouncementId for the rationale). The UI reads from the
      // local stream so it stays consistent with the cached feed.
      final remoteReactionsStream = await broadcastRemoteDatasource
          .watchReactionsByAnnouncementId(announcementId);

      final controller = StreamController<List<Reaction>>();
      StreamSubscription<List<Reaction>>? localSub;
      StreamSubscription<List<ReactionModel>>? remoteSub;

      controller.onListen = () {
        localSub = localReactionsStream.listen(
          controller.add,
          onError: controller.addError,
        );
        remoteSub = remoteReactionsStream.listen(
          (remoteReactions) async {
            await broadcastLocalDatasource.insertReactions(remoteReactions);
          },
          onError: (_) {},
          cancelOnError: false,
        );
      };
      controller.onCancel = () async {
        await localSub?.cancel();
        await remoteSub?.cancel();
      };

      return Right(controller.stream);
    } on ServerException catch (error) {
      return Left(
        ServerFailure(
          message: error.errorMessage,
          code: error.errorCode,
        ),
      );
    } on CacheException catch (error) {
      return Left(
        CacheFailure(
          message: error.errorMessage,
          code: error.errorCode,
        ),
      );
    }
  }

  @override
  Future<Either<Failures, List<EmojiEntity>>> getEmojis() async {
    try {
      final isConnected = await networkInfo.isConnected ?? false;
      if (isConnected) {
        return Right(await broadcastRemoteDatasource.getEmojis());
      } else {
        return Left(
          ServerFailure(
            message: "Internet is not available",
          ),
        );
      }
    } on ServerException catch (error) {
      return Left(
        ServerFailure(
          message: error.errorMessage,
          code: error.errorCode,
        ),
      );
    } on CacheException catch (error) {
      return Left(
        CacheFailure(
          message: error.errorMessage,
          code: error.errorCode,
        ),
      );
    }
  }

  @override
  Future<Either<Failures, PaginatedAnnouncementsResult>>
      fetchAnnouncementsPaginated({
    int? lastCreatedAt,
    String? lastAnnouncementId,
    int limit = 10,
  }) async {
    try {
      final isConnected = await networkInfo.isConnected ?? false;

      if (isConnected) {
        final result =
            await broadcastRemoteDatasource.fetchAnnouncementsPaginated(
          lastCreatedAt: lastCreatedAt,
          lastAnnouncementId: lastAnnouncementId,
          limit: limit,
        );

        // Cache the fetched announcements locally
        await broadcastLocalDatasource
            .insertAnnouncements(result.announcements);

        return Right(result);
      } else {
        // Return cached data when offline
        return Left(
          NetworkFailure(
            message: 'No Internet Connection - showing cached data',
          ),
        );
      }
    } on ServerException catch (error) {
      return Left(
        ServerFailure(
          message: error.errorMessage,
          code: error.errorCode,
        ),
      );
    } on CacheException catch (error) {
      return Left(
        CacheFailure(
          message: error.errorMessage,
          code: error.errorCode,
        ),
      );
    }
  }
}
