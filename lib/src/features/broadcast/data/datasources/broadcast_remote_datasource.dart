// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:fit_flex_club/src/core/common/services/service_locator.dart';
import 'package:fit_flex_club/src/core/util/sharedpref/shared_prefs_util.dart';
import 'package:fit_flex_club/src/features/broadcast/data/models/emoji_model.dart';
import 'package:fit_flex_club/src/features/broadcast/domain/entities/emoji_entity.dart';
import 'package:fit_flex_club/src/core/util/error/exceptions.dart';
import 'package:fit_flex_club/src/features/broadcast/data/models/announcement_model.dart';
import 'package:fit_flex_club/src/features/broadcast/data/models/comment_model.dart';
import 'package:fit_flex_club/src/features/broadcast/data/models/notification_model.dart';
import 'package:fit_flex_club/src/features/broadcast/data/models/reaction_model.dart';
import 'package:fit_flex_club/src/features/broadcast/data/models/paginated_result.dart';

import 'package:fit_flex_club/src/features/broadcast/domain/entities/notification_entity.dart';
import 'package:injectable/injectable.dart';

import '../../domain/entities/announcement_entity.dart';

abstract class BroadcastRemoteDatasource {
  ///
  Future<List<EmojiEntity>> getEmojis();

  ///
  Future<void> sendNotification(
    NotificationEntity notification,
  );

  ///
  Future<AnnouncementModel> createAnnouncement(
    AnnouncementModel announcement,
  );

  ///
  Future<void> deleteAnnouncement({
    required String announcementId,
  });

  ///
  Future<void> editAnnouncement(
    AnnouncementModel announcement,
  );

  /// Bounded real-time listener: emits ONLY announcements created strictly
  /// after [afterCreatedAt] (millis-since-epoch). Used to prepend new posts to
  /// an already-loaded feed without re-fetching or re-emitting the whole list.
  Future<Stream<List<AnnouncementModel>>> watchNewAnnouncements({
    required int afterCreatedAt,
  });

  ///
  Future<void> addComment({
    required String announcementId,
    required CommentModel comment,
  });

  ///
  Future<void> updateComment({
    required String announcementId,
    required CommentModel comment,
  });

  ///
  Future<void> addReaction({
    required String announcementId,
    required ReactionModel reaction,
  });

  ///
  Future<void> updateReaction({
    required String announcementId,
    required ReactionModel reaction,
  });

  ///
  Future<Stream<List<CommentModel>>> watchCommentsByAnnouncementId(
      String announcementId);

  ///
  Future<Stream<List<ReactionModel>>> watchReactionsByAnnouncementId(
      String announcementId);

  /// Fetch paginated announcements using a `createdAt` millis cursor.
  Future<PaginatedAnnouncementsResult> fetchAnnouncementsPaginated({
    int? lastCreatedAt,
    String? lastAnnouncementId,
    int limit,
  });
}

@Singleton(as: BroadcastRemoteDatasource)
class BroadcastRemoteDatasourceImpl extends BroadcastRemoteDatasource {
  final FirebaseAuth auth;
  final FirebaseFirestore remoteDb;
  BroadcastRemoteDatasourceImpl({
    required this.auth,
    required this.remoteDb,
  });
  @override
  Future<void> sendNotification(NotificationEntity notification) async {
    try {
      print(
          "Request reached remote db: ${DateTime.now().millisecondsSinceEpoch}");
      final CollectionReference ref = remoteDb.collection('Notifications');
      final authId = auth.currentUser?.uid;

      if (authId == null) {
        throw ServerException(errorMessage: "No Auth ID found");
      }
      await ref.add(
        NotificationModel(
          notificationTitle: notification.notificationTitle,
          notificationBody: notification.notificationBody,
          selectedClients: notification.selectedClients,
        ).toJson(
          trainerId: authId,
        ),
      );
    } on FirebaseException catch (err) {
      throw ServerException(
        errorMessage: err.message ?? "Something went wrong!",
        errorCode: err.code,
      );
    }
  }

  @override
  Future<void> addComment({
    required String announcementId,
    required CommentModel comment,
  }) async {
    try {
      final CollectionReference announcementsRef =
          remoteDb.collection('announcements');
      await announcementsRef
          .doc(announcementId)
          .collection('comments')
          .doc(
            comment.id,
          )
          .set(
            comment.toJson(),
            SetOptions(
              merge: true,
            ),
          );
    } on FirebaseException catch (err) {
      throw ServerException(
        errorMessage: err.message ?? "Something went wrong!",
        errorCode: err.code,
      );
    }
  }

  @override
  Future<void> addReaction({
    required String announcementId,
    required ReactionModel reaction,
  }) async {
    try {
      final CollectionReference announcementsRef =
          remoteDb.collection('announcements');
      await announcementsRef
          .doc(announcementId)
          .collection('reactions')
          .doc(reaction.id)
          .set(reaction.toJson(), SetOptions(merge: true));
    } on FirebaseException catch (err) {
      throw ServerException(
        errorMessage: err.message ?? "Something went wrong!",
        errorCode: err.code,
      );
    }
  }

  @override
  Future<AnnouncementModel> createAnnouncement(
      AnnouncementModel announcement) async {
    try {
      final authId = auth.currentUser?.uid;

      if (authId == null) {
        throw ServerException(errorMessage: "No Auth ID found");
      }
      final CollectionReference announcementsRef =
          remoteDb.collection('announcements');

      String? mediaUrl;

      final hasBytes = announcement.mediaBytes != null;
      final hasPath = announcement.mediaPath != null;

      if (hasBytes || hasPath) {
        // Determine owner ID (gym or trainer)
        final ownerId = announcement.gymId ?? authId;

        final fileExtension =
            announcement.postType == PostType.image ? 'jpg' : 'mp4';

        // Construct path in Firebase Storage
        final filePath =
            'announcements/$ownerId/${announcement.id}_$ownerId.$fileExtension';

        // Upload to Firebase Storage. Video is streamed from disk via putFile
        // so the whole file never has to be held in memory; images (small) are
        // uploaded from their in-memory bytes.
        final storageRef = FirebaseStorage.instance.ref().child(filePath);
        final uploadTask = hasPath
            ? await storageRef.putFile(File(announcement.mediaPath!))
            : await storageRef.putData(announcement.mediaBytes!);
        mediaUrl = await uploadTask.ref.getDownloadURL();
      }

      // Save to Firestore
      await announcementsRef
          .doc(announcement.id)
          .set(announcement.toJson(mediaUrl));
      // Return the server-ready representation so the local cache gets the
      // Storage URL immediately instead of rendering a media-less optimistic
      // card until the next full refresh.
      return AnnouncementModel.fromFirestore(
        json: announcement.toJson(mediaUrl),
        docId: announcement.id,
      );
    } on FirebaseException catch (err) {
      throw ServerException(
        errorMessage: err.message ?? "Something went wrong!",
        errorCode: err.code,
      );
    }
  }

  @override
  Future<void> deleteAnnouncement({required String announcementId}) async {
    try {
      final CollectionReference announcementsRef =
          remoteDb.collection('announcements');
      await announcementsRef.doc(announcementId).delete();
    } on FirebaseException catch (err) {
      throw ServerException(
        errorMessage: err.message ?? "Something went wrong!",
        errorCode: err.code,
      );
    }
  }

  @override
  Future<void> editAnnouncement(AnnouncementModel announcement) async {
    try {
      final CollectionReference announcementsRef =
          remoteDb.collection('announcements');
      await announcementsRef.doc(announcement.id).update(
            announcement.toJson(),
          );
    } on FirebaseException catch (err) {
      throw ServerException(
        errorMessage: err.message ?? "Something went wrong!",
        errorCode: err.code,
      );
    }
  }

  @override
  Future<void> updateComment({
    required String announcementId,
    required CommentModel comment,
  }) async {
    try {
      final CollectionReference announcementsRef =
          remoteDb.collection('announcements');
      await announcementsRef
          .doc(announcementId)
          .collection('comments')
          .doc(
            comment.id,
          )
          .update(comment.toJson());
    } on FirebaseException catch (err) {
      throw ServerException(
        errorMessage: err.message ?? "Something went wrong!",
        errorCode: err.code,
      );
    }
  }

  @override
  Future<void> updateReaction({
    required String announcementId,
    required ReactionModel reaction,
  }) async {
    try {
      final CollectionReference announcementsRef =
          remoteDb.collection('announcements');
      await announcementsRef
          .doc(announcementId)
          .collection('reactions')
          .doc(
            reaction.id,
          )
          .update(reaction.toJson());
    } on FirebaseException catch (err) {
      throw ServerException(
        errorMessage: err.message ?? "Something went wrong!",
        errorCode: err.code,
      );
    }
  }

  /// Audience scope tokens for the viewer; mirrors [AnnouncementModel.audienceIds].
  List<String> _audienceScopes(String? trainerIdForQuery, String? gymId) => [
        if (trainerIdForQuery != null) 'trainer_$trainerIdForQuery',
        if (gymId != null) 'gym_$gymId',
      ];

  /// One collection-group read (chunked to Firestore's 30-value `whereIn` cap)
  /// for the current user's reactions across a whole page of announcements,
  /// keyed by announcementId. Replaces the previous per-item reaction lookup.
  Future<Map<String, ReactionModel>> _fetchMyReactions(
    String authId,
    List<String> announcementIds,
  ) async {
    final result = <String, ReactionModel>{};
    for (var i = 0; i < announcementIds.length; i += 30) {
      final end =
          i + 30 > announcementIds.length ? announcementIds.length : i + 30;
      final chunk = announcementIds.sublist(i, end);
      final snap = await remoteDb
          .collectionGroup('reactions')
          .where('userId', isEqualTo: authId)
          .where('announcementId', whereIn: chunk)
          .get();
      for (final doc in snap.docs) {
        final reaction = ReactionModel.fromFirestore(
          doc.data() as Map<String, dynamic>,
          doc.id,
        );
        result[reaction.announcementId] = reaction;
      }
    }
    return result;
  }

  /// Map a page of announcement docs to models, attaching each one's "my
  /// reaction" from a single batched lookup instead of N per-item reads.
  Future<List<AnnouncementModel>> _toAnnouncements(
    List<QueryDocumentSnapshot> docs,
    String authId,
  ) async {
    if (docs.isEmpty) return <AnnouncementModel>[];
    final myReactions =
        await _fetchMyReactions(authId, docs.map((d) => d.id).toList());
    return docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      // Media bytes are loaded lazily by the UI widgets, not here.
      data['mediaBytes'] = null;
      final announcement =
          AnnouncementModel.fromFirestore(json: data, docId: doc.id);
      return announcement.copyWithModel(myReaction: myReactions[doc.id]);
    }).toList();
  }

  @override
  Future<Stream<List<AnnouncementModel>>> watchNewAnnouncements({
    required int afterCreatedAt,
  }) async {
    try {
      final CollectionReference announcementsRef =
          remoteDb.collection('announcements');

      final authId = auth.currentUser?.uid;
      final gymId = getIt<SharedPrefsUtil>().getGymId();
      final trainerId = getIt<SharedPrefsUtil>().getTrainerId();
      final role = getIt<SharedPrefsUtil>().getAuthRole();

      if (role == null) {
        throw ServerException(errorMessage: "No Auth role found");
      }
      if (authId == null) {
        throw ServerException(errorMessage: "No Auth ID found");
      }
      final trainerIdForQuery = role == 'client' ? trainerId : authId;
      if (role == 'client' && trainerIdForQuery == null) {
        throw ServerException(errorMessage: "No trainer ID found");
      }

      final scopes = _audienceScopes(trainerIdForQuery, gymId);
      if (scopes.isEmpty) {
        return Stream<List<AnnouncementModel>>.value(<AnnouncementModel>[]);
      }

      // Include the boundary timestamp. Several posts can be created in the
      // same millisecond, and the cubit de-duplicates the known boundary item
      // by id so a new same-millisecond post is never missed.
      final stream = announcementsRef
          .where('audienceIds', arrayContainsAny: scopes)
          .where('createdAt', isGreaterThanOrEqualTo: afterCreatedAt)
          .orderBy('createdAt', descending: true)
          .snapshots();

      return stream.asyncMap((snap) => _toAnnouncements(snap.docs, authId));
    } on FirebaseException catch (err) {
      throw ServerException(
        errorMessage: err.message ?? "Something went wrong!",
        errorCode: err.code,
      );
    }
  }

  @override
  Future<Stream<List<CommentModel>>> watchCommentsByAnnouncementId(
    String announcementId,
  ) async {
    try {
      final CollectionReference commentsRef = remoteDb
          .collection('announcements')
          .doc(announcementId)
          .collection('comments');
      // final snapshot = await commentsRef.get();

      // final comments = snapshot.docs
      //     .map(
      //       (doc) => CommentModel.fromFirestore(
      //         doc.data() as Map<String, dynamic>,
      //         doc.id,
      //       ),
      //     )
      //     .toList();
      // print('FB $announcementId');
      // print(comments.length);
      // return comments;
      return commentsRef.snapshots().map(
        (snapshot) {
          return snapshot.docs.map(
            (doc) {
              final data = doc.data() as Map<String, dynamic>;
              return CommentModel.fromFirestore(data, doc.id);
            },
          ).toList();
        },
      );
    } on FirebaseException catch (err) {
      throw ServerException(
        errorMessage: err.message ?? "Something went wrong!",
        errorCode: err.code,
      );
    }
  }

  @override
  Future<Stream<List<ReactionModel>>> watchReactionsByAnnouncementId(
      String announcementId) async {
    try {
      final CollectionReference reactionsRef = remoteDb
          .collection('announcements')
          .doc(announcementId)
          .collection('reactions');

      return reactionsRef.snapshots().map(
        (snapshot) {
          return snapshot.docs.map(
            (doc) {
              final data = doc.data() as Map<String, dynamic>;
              return ReactionModel.fromFirestore(data, doc.id);
            },
          ).toList();
        },
      );
    } on FirebaseException catch (err) {
      throw ServerException(
        errorMessage: err.message ?? "Something went wrong!",
        errorCode: err.code,
      );
    }
  }

  @override
  Future<List<EmojiEntity>> getEmojis() async {
    try {
      final emojiDoc = await remoteDb
          .collection('emojis')
          .orderBy('emojiSeq', descending: false)
          .get();
      return emojiDoc.docs
          .map(
            (obj) => EmojiModel.fromFirestore(obj),
          )
          .toList();
    } on FirebaseException catch (err) {
      throw ServerException(
        errorMessage: err.message ?? "Something went wrong!",
        errorCode: err.code,
      );
    }
  }

  @override
  Future<PaginatedAnnouncementsResult> fetchAnnouncementsPaginated({
    int? lastCreatedAt,
    String? lastAnnouncementId,
    int limit = 10,
  }) async {
    try {
      final CollectionReference announcementsRef =
          remoteDb.collection('announcements');

      final authId = auth.currentUser?.uid;
      final gymId = getIt<SharedPrefsUtil>().getGymId();
      final trainerId = getIt<SharedPrefsUtil>().getTrainerId();
      final role = getIt<SharedPrefsUtil>().getAuthRole();

      if (role == null) {
        throw ServerException(errorMessage: "No Auth role found");
      }

      if (authId == null) {
        throw ServerException(errorMessage: "No Auth ID found");
      }

      final trainerIdForQuery = role == 'client' ? trainerId : authId;

      if (role == 'client' && trainerIdForQuery == null) {
        throw ServerException(errorMessage: "No trainer ID found");
      }

      final scopes = _audienceScopes(trainerIdForQuery, gymId);
      if (scopes.isEmpty) {
        return const PaginatedAnnouncementsResult(
          announcements: [],
          lastCreatedAt: null,
          lastAnnouncementId: null,
          hasMore: false,
        );
      }

      // Single ordered, correctly-paginable query over the viewer's audience.
      // This replaces the two-query (trainerId / gymId) union that was merged
      // and truncated client-side, which silently dropped items at page
      // boundaries.
      Query query = announcementsRef
          .where('audienceIds', arrayContainsAny: scopes)
          .orderBy('createdAt', descending: true)
          .orderBy(FieldPath.documentId, descending: true);
      if (lastCreatedAt != null && lastAnnouncementId != null) {
        query = query.startAfter([lastCreatedAt, lastAnnouncementId]);
      }
      query = query.limit(limit + 1);

      // Force a SERVER read: on iOS cold start the default (serverAndCache)
      // source can silently return the empty on-device cache before the
      // connection is warm. The caller gates this on connectivity, so offline
      // never reaches here.
      final snap = await query.get(const GetOptions(source: Source.server));
      final docs = snap.docs;
      final hasMore = docs.length > limit;
      final pageDocs = hasMore ? docs.take(limit).toList() : docs;

      final announcements = await _toAnnouncements(pageDocs, authId);

      return PaginatedAnnouncementsResult(
        announcements: announcements,
        lastCreatedAt: announcements.isNotEmpty
            ? announcements.last.createdAt.millisecondsSinceEpoch
            : null,
        lastAnnouncementId:
            announcements.isNotEmpty ? announcements.last.id : null,
        hasMore: hasMore,
      );
    } on FirebaseException catch (err) {
      throw ServerException(
        errorMessage: err.message ?? "Something went wrong!",
        errorCode: err.code,
      );
    }
  }
}

/// Utility function to extract extension from MIME type
String? extensionFromMime(String? mimeType) {
  if (mimeType == null) return null;
  final typeMap = {
    'image/jpeg': 'jpg',
    'image/png': 'png',
    'video/mp4': 'mp4',
    'image/gif': 'gif',
  };
  return typeMap[mimeType];
}
