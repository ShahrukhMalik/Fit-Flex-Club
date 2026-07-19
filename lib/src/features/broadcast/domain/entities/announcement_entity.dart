// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:typed_data';

import 'package:equatable/equatable.dart';

import 'package:fit_flex_club/src/features/broadcast/domain/entities/comment_entity.dart';
import 'package:fit_flex_club/src/features/broadcast/domain/entities/reaction_entity.dart';
import 'package:fit_flex_club/src/features/broadcast/presentation/pages/fit_flex_post_announcments_page.dart';

enum PostType { text, image, video }

class Announcement extends Equatable {
  final String id;
  final String? trainerId;
  final int? commentsCount;
  final int? reactionCount;
  final Reaction? myReaction;
  final Comment? myComment;
  final String? gymId;
  final String? gymName;
  final String? trainerName;
  final PostedFor postedFor;
  final String? content;
  final String? mediaUrl;
  final Uint8List? mediaBytes;

  /// Local file path of picked media (transient; used to stream large media
  /// such as video to storage via `putFile` without loading it into memory).
  /// Not persisted to the local DB or Firestore.
  final String? mediaPath;
  final PostType postType;
  final DateTime createdAt;

  const Announcement({
    required this.id,
    this.trainerId,
    this.commentsCount,
    this.reactionCount,
    this.myReaction,
    this.myComment,
    this.gymId,
    this.gymName,
    this.trainerName,
    required this.postedFor,
    this.content,
    this.mediaUrl,
    this.mediaBytes,
    this.mediaPath,
    required this.postType,
    required this.createdAt,
  });

  Announcement copyWith({
    String? id,
    String? trainerId,
    String? gymId,
    String? gymName,
    int? commentsCount,
    int? reactionCount,
    Reaction? myReaction,
    Comment? myComment,
    String? trainerName,
    PostedFor? postedFor,
    String? content,
    String? mediaUrl,
    Uint8List? mediaBytes,
    String? mediaPath,
    PostType? postType,
    DateTime? createdAt,
  }) {
    return Announcement(
      id: id ?? this.id,
      trainerId: trainerId ?? this.trainerId,
      commentsCount: commentsCount ?? this.commentsCount,
      reactionCount: reactionCount ?? this.reactionCount,
      myComment: myComment ?? this.myComment,
      myReaction: myReaction ?? this.myReaction,
      gymId: gymId ?? this.gymId,
      gymName: gymName ?? this.gymName,
      trainerName: trainerName ?? this.trainerName,
      postedFor: postedFor ?? this.postedFor,
      content: content ?? this.content,
      mediaUrl: mediaUrl ?? this.mediaUrl,
      mediaBytes: mediaBytes ?? this.mediaBytes,
      mediaPath: mediaPath ?? this.mediaPath,
      postType: postType ?? this.postType,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        trainerId,
        gymId,
        content,
        mediaUrl,
        mediaBytes,
        mediaPath,
        postType,
        createdAt,
        trainerName,
        postedFor,
        postType,
        commentsCount,
        reactionCount,
        myReaction,
        myComment,
      ];
}
