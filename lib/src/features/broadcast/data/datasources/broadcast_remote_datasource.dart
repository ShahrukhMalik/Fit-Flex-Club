// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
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
import 'package:rxdart/rxdart.dart';

import '../../domain/entities/announcement_entity.dart';

abstract class BroadcastRemoteDatasource {
  ///
  Future<List<EmojiEntity>> getEmojis();

  ///
  Future<void> sendNotification(
    NotificationEntity notification,
  );

  ///
  Future<void> createAnnouncement(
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

  ///
  Future<Stream<List<AnnouncementModel>>> watchAnnouncements();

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
  Future<List<ReactionModel>> watchReactionsByAnnouncementId(
      String announcementId);

  /// Fetch paginated announcements using cursor-based pagination
  Future<PaginatedAnnouncementsResult> fetchAnnouncementsPaginated({
    DocumentSnapshot? lastDocument,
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
  Future<void> createAnnouncement(AnnouncementModel announcement) async {
    try {
      final authId = auth.currentUser?.uid;

      if (authId == null) {
        throw ServerException(errorMessage: "No Auth ID found");
      }
      final CollectionReference announcementsRef =
          remoteDb.collection('announcements');

      String? mediaUrl;

      if (announcement.mediaBytes != null) {
        // Determine owner ID (gym or trainer)
        final ownerId = announcement.gymId ?? authId;

        // Determine file extension (e.g. jpg, mp4)
        // final mimeType = lookupMimeType(
        //   '',
        //   headerBytes: announcement.mediaBytes,
        // );
        final fileExtension =
            announcement.postType == PostType.image ? 'jpg' : 'mp4';

        // Construct path in Firebase Storage
        final filePath =
            'announcements/$ownerId/${announcement.id}_$ownerId.$fileExtension';

        // Upload to Firebase Storage
        final storageRef = FirebaseStorage.instance.ref().child(filePath);
        final uploadTask = await storageRef.putData(announcement.mediaBytes!);
        mediaUrl = await uploadTask.ref.getDownloadURL();

        // // Attach generated fields to announcement model
        // announcement = announcement.copyWithModel(
        //   mediaUrl: mediaUrl,
        // );
      }

      // Save to Firestore
      await announcementsRef
          .doc(announcement.id)
          .set(announcement.toJson(mediaUrl));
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

  @override
  Future<Stream<List<AnnouncementModel>>> watchAnnouncements() async {
    try {
      final CollectionReference announcementsRef =
          remoteDb.collection('announcements');

      final authId = auth.currentUser?.uid;
      final gymId = getIt<SharedPrefsUtil>().getGymId();
      final trainedId = getIt<SharedPrefsUtil>().getTrainerId();

      final role = getIt<SharedPrefsUtil>().getAuthRole();

      if (role == null) {
        throw ServerException(errorMessage: "No Auth role found");
      }

      if (role == 'client' && trainedId == null) {
        throw ServerException(errorMessage: "No trainer ID found");
      }

      if (authId == null) {
        throw ServerException(errorMessage: "No Auth ID found");
      }

      final trainedIdForWhere = role == 'client' ? trainedId : authId;

      // NOTE: Don't use limit() without orderBy() - it returns arbitrary documents
      // Limit is applied client-side after sorting
      debugPrint(
          '[Announcements] Role: $role, TrainerId: $trainedIdForWhere, GymId: $gymId');

      final trainerQuery = announcementsRef
          .where('trainerId', isEqualTo: trainedIdForWhere)
          .snapshots();

      final gymQuery =
          announcementsRef.where('gymId', isEqualTo: gymId).snapshots();

      final combinedStream = Rx.combineLatest2<QuerySnapshot, QuerySnapshot,
          List<DocumentReference>>(
        trainerQuery,
        gymQuery,
        (trainerSnap, gymSnap) {
          final trainerRefs = trainerSnap.docs.map((doc) => doc.reference);
          final gymRefs = gymSnap.docs.map((doc) => doc.reference);

          final allRefs = [...trainerRefs, ...gymRefs];

          // Deduplicate and sort by createdAt
          final uniqueRefs = {
            for (var ref in allRefs) ref.id: ref,
          }.values.toList();

          return uniqueRefs;
        },
      );

      return combinedStream.asyncMap((docRefs) async {
        final enrichedList = await Future.wait(docRefs.map(
          (docRef) async {
            final docSnap = await docRef.get();
            final data = docSnap.data() as Map<String, dynamic>;

            // Fetch my comment and my reaction in PARALLEL
            // NOTE: Media bytes are loaded lazily in UI widgets, not here
            final results = await Future.wait([
              // My comment query
              docRef
                  .collection('comments')
                  .where('userId', isEqualTo: authId)
                  .limit(1)
                  .get(),
              // My reaction lookup
              docRef.collection('reactions').doc(authId).get(),
            ]);

            final myCommentSnap = results[0] as QuerySnapshot;
            final myReactionSnap = results[1] as DocumentSnapshot;

            // Media bytes will be loaded lazily by the widget
            data['mediaBytes'] = null;
            final announcement = AnnouncementModel.fromFirestore(
              json: data,
              docId: docRef.id,
            );

            final myComment = myCommentSnap.docs.isNotEmpty
                ? CommentModel.fromFirestore(
                    myCommentSnap.docs.first.data() as Map<String, dynamic>,
                    myCommentSnap.docs.first.id,
                  )
                : null;

            final myReaction = myReactionSnap.exists
                ? ReactionModel.fromFirestore(
                    myReactionSnap.data() as Map<String, dynamic>,
                    myReactionSnap.id,
                  )
                : null;

            return announcement.copyWithModel(
              myComment: myComment,
              myReaction: myReaction,
            );
          },
        ));

        // Sort by createdAt descending since we merged two queries
        enrichedList.sort((a, b) => b.createdAt.compareTo(a.createdAt));

        return enrichedList;
      });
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
  Future<List<ReactionModel>> watchReactionsByAnnouncementId(
      String announcementId) async {
    try {
      final CollectionReference commentsRef = remoteDb
          .collection('announcements')
          .doc(announcementId)
          .collection('reactions');

      final snapshot = await commentsRef.get();

      final reactions = snapshot.docs
          .map(
            (doc) => ReactionModel.fromFirestore(
              doc.data() as Map<String, dynamic>,
              doc.id,
            ),
          )
          .toList();
      return reactions;
      // return commentsRef.snapshots().map(
      //   (snapshot) {
      //     return snapshot.docs.map(
      //       (doc) {
      //         final data = doc.data() as Map<String, dynamic>;
      //         return ReactionModel.fromFirestore(data, doc.id);
      //       },
      //     ).toList();
      //   },
      // );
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
    DocumentSnapshot? lastDocument,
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

      debugPrint(
          '[Announcements Paginated] Role: $role, TrainerId: $trainerIdForQuery, GymId: $gymId, Limit: $limit');

      // Build base queries for trainer and gym announcements
      Query trainerQuery = announcementsRef
          .where('trainerId', isEqualTo: trainerIdForQuery)
          .orderBy('createdAt', descending: true);

      Query gymQuery = announcementsRef
          .where('gymId', isEqualTo: gymId)
          .orderBy('createdAt', descending: true);

      // Apply pagination cursor if provided
      if (lastDocument != null) {
        trainerQuery = trainerQuery.startAfterDocument(lastDocument);
        gymQuery = gymQuery.startAfterDocument(lastDocument);
      }

      // Apply limit - fetch a bit more to determine hasMore
      trainerQuery = trainerQuery.limit(limit + 1);
      gymQuery = gymQuery.limit(limit + 1);

      // Execute both queries in parallel
      final results = await Future.wait([
        trainerQuery.get(),
        gymQuery.get(),
      ]);

      final trainerDocs = results[0].docs;
      final gymDocs = results[1].docs;

      // Merge and deduplicate by document ID
      final Map<String, QueryDocumentSnapshot> uniqueDocs = {};
      for (final doc in [...trainerDocs, ...gymDocs]) {
        uniqueDocs[doc.id] = doc;
      }

      // Sort by createdAt descending - handle both Timestamp and int types
      final sortedDocs = uniqueDocs.values.toList()
        ..sort((a, b) {
          final aTime = (a.data() as Map<String, dynamic>)['createdAt'];
          final bTime = (b.data() as Map<String, dynamic>)['createdAt'];
          if (aTime == null || bTime == null) return 0;

          // Convert to milliseconds for comparison (handles both Timestamp and int)
          final aMillis = aTime is Timestamp
              ? aTime.millisecondsSinceEpoch
              : (aTime is int ? aTime : 0);
          final bMillis = bTime is Timestamp
              ? bTime.millisecondsSinceEpoch
              : (bTime is int ? bTime : 0);

          return bMillis.compareTo(aMillis); // Descending order
        });

      // Determine if there are more items
      final hasMore = sortedDocs.length > limit;
      final docsToProcess =
          hasMore ? sortedDocs.take(limit).toList() : sortedDocs;

      // Enrich each announcement with user's reaction and comment
      final enrichedList = await Future.wait(docsToProcess.map((docSnap) async {
        final data = docSnap.data() as Map<String, dynamic>;

        // Fetch my comment and my reaction in parallel
        final enrichResults = await Future.wait([
          docSnap.reference
              .collection('comments')
              .where('userId', isEqualTo: authId)
              .limit(1)
              .get(),
          docSnap.reference.collection('reactions').doc(authId).get(),
        ]);

        final myCommentSnap = enrichResults[0] as QuerySnapshot;
        final myReactionSnap = enrichResults[1] as DocumentSnapshot;

        data['mediaBytes'] = null;
        final announcement = AnnouncementModel.fromFirestore(
          json: data,
          docId: docSnap.id,
        );

        final myComment = myCommentSnap.docs.isNotEmpty
            ? CommentModel.fromFirestore(
                myCommentSnap.docs.first.data() as Map<String, dynamic>,
                myCommentSnap.docs.first.id,
              )
            : null;

        final myReaction = myReactionSnap.exists
            ? ReactionModel.fromFirestore(
                myReactionSnap.data() as Map<String, dynamic>,
                myReactionSnap.id,
              )
            : null;

        return announcement.copyWithModel(
          myComment: myComment,
          myReaction: myReaction,
        );
      }));

      return PaginatedAnnouncementsResult(
        announcements: enrichedList,
        lastDocument: docsToProcess.isNotEmpty ? docsToProcess.last : null,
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
