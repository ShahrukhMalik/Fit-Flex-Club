import 'package:fit_flex_club/src/core/common/theme/basic_theme.dart';
import 'package:fit_flex_club/src/features/broadcast/domain/entities/announcement_entity.dart';
import 'package:fit_flex_club/src/features/broadcast/domain/entities/comment_entity.dart';
import 'package:fit_flex_club/src/features/broadcast/domain/entities/emoji_entity.dart';
import 'package:fit_flex_club/src/features/broadcast/domain/entities/reaction_entity.dart';
import 'package:fit_flex_club/src/features/broadcast/presentation/cubit/addcomment/addcomment_cubit.dart';
import 'package:fit_flex_club/src/features/broadcast/presentation/cubit/addreaction/addreaction_cubit.dart';
import 'package:fit_flex_club/src/features/broadcast/presentation/cubit/watchcommentsbyannouncmentid/watchcommentsbyannouncmentid_cubit.dart';
import 'package:fit_flex_club/src/features/broadcast/presentation/pages/fit_flex_announcements_page.dart';
import 'package:fit_flex_club/src/features/broadcast/presentation/pages/fit_flex_post_announcments_page.dart';
import 'package:fit_flex_club/src/features/broadcast/presentation/pages/fit_flex_reactions_page.dart';
import 'package:fit_flex_club/src/features/broadcast/presentation/pages/fit_flex_trainer_hub_page.dart';
import 'package:fit_flex_club/src/features/broadcast/presentation/pages/fit_flex_view_image_page.dart';
import 'package:fit_flex_club/src/features/broadcast/presentation/widgets/announcement_image_widget.dart';
import 'package:fit_flex_club/src/features/broadcast/presentation/widgets/comment_sheet_widget.dart';
import 'package:fit_flex_club/src/features/broadcast/presentation/widgets/video_preview_widget.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Clean announcement card following graphic design principles:
/// - Hierarchy: Clear visual structure
/// - Balance: Symmetrical spacing
/// - Contrast: Dark text on light, white on gradients
/// - Negative Space: Generous padding
/// - Repetition: Consistent 8px/16px rhythm
class AnnouncementCard extends StatelessWidget {
  final Announcement announcement;
  final bool isTrainer;
  final List<EmojiEntity> emojis;
  final Reaction? myReaction;
  final Function(String announcementId, Reaction? reaction) onReactionUpdate;
  final String Function(DateTime) timeAgoFormatter;

  const AnnouncementCard({
    super.key,
    required this.announcement,
    required this.isTrainer,
    required this.emojis,
    required this.myReaction,
    required this.onReactionUpdate,
    required this.timeAgoFormatter,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: globalColorScheme.surface, // Warm cream instead of white
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(
          color: globalColorScheme.outline.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          _buildHeader(context),

          // Content text
          if ((announcement.content ?? '').isNotEmpty) _buildContent(),

          // Media
          _buildMedia(context),

          // Engagement stats
          _buildEngagementStats(context),

          // Divider
          Divider(
            height: 1,
            color: globalColorScheme.outline.withOpacity(0.3),
          ),

          // Actions
          _buildActions(context),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final name = announcement.postedFor == PostedFor.Gym
        ? announcement.gymName ?? 'Anonymous'
        : announcement.trainerName ?? 'Anonymous';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Row(
        children: [
          // Avatar
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: globalColorScheme.primary.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.fitness_center,
              color: globalColorScheme.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          // Name and time
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                    color: globalColorScheme.onSurface, // Main text color
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  timeAgoFormatter(announcement.createdAt),
                  style: TextStyle(
                    fontSize: 12,
                    color: globalColorScheme
                        .onSurfaceVariant, // Secondary text color
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Text(
        announcement.content ?? '',
        style: const TextStyle(
          fontSize: 14,
          color: Color(0xFF333333),
          height: 1.4,
        ),
      ),
    );
  }

  Widget _buildMedia(BuildContext context) {
    final maxMediaHeight = MediaQuery.of(context).size.height * 0.8;

    if (announcement.postType == PostType.image) {
      return ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxMediaHeight),
        child: GestureDetector(
          onTap: () => _openImage(context),
          child: AspectRatio(
            aspectRatio: 4 / 3,
            child: AnnouncementImageWidget(
              mediaUrl: announcement.mediaUrl,
              mediaBytes: announcement.mediaBytes,
            ),
          ),
        ),
      );
    }

    if (announcement.postType == PostType.video) {
      return ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxMediaHeight),
        child: VideoPreview(
          isTrainer: isTrainer,
          networkUrl: announcement.mediaUrl,
          bytes: announcement.mediaBytes,
        ),
      );
    }

    return const SizedBox.shrink();
  }

  void _openImage(BuildContext context) {
    final route = isTrainer
        ? '${FitFlexTrainerHubPage.route}/${FitFlexAnnouncementsPage.route}/${FitFlexViewImagePage.route}'
        : '${FitFlexAnnouncementsPage.clientRoute}/${FitFlexViewImagePage.route}';
    context.push(route, extra: {
      'mediaUrl': announcement.mediaUrl,
      'mediaBytes': announcement.mediaBytes,
    });
  }

  Widget _buildEngagementStats(BuildContext context) {
    final hasReactions = (announcement.reactionCount ?? 0) > 0;
    final hasComments = (announcement.commentsCount ?? 0) > 0;

    if (!hasReactions && !hasComments) return const SizedBox(height: 12);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        children: [
          if (hasReactions)
            GestureDetector(
              onTap: () => _openReactions(context),
              child: Text(
                '${announcement.reactionCount} reactions',
                style: TextStyle(
                    fontSize: 13, color: globalColorScheme.onSurfaceVariant),
              ),
            ),
          if (hasReactions && hasComments)
            Text(' • ',
                style: TextStyle(color: globalColorScheme.onSurfaceVariant)),
          if (hasComments)
            GestureDetector(
              onTap: () => _openComments(context),
              child: Text(
                '${announcement.commentsCount} comments',
                style: TextStyle(
                    fontSize: 13, color: globalColorScheme.onSurfaceVariant),
              ),
            ),
        ],
      ),
    );
  }

  void _openReactions(BuildContext context) {
    final route = isTrainer
        ? '${FitFlexTrainerHubPage.route}/${FitFlexAnnouncementsPage.route}/${FitFlexReactionsPage.route}'
        : '${FitFlexAnnouncementsPage.clientRoute}/${FitFlexReactionsPage.route}';
    context.go(route, extra: {'announcementId': announcement.id});
  }

  void _openComments(BuildContext context) {
    context
        .read<WatchCommentsByAnnouncmentIdCubit>()
        .getCommentsByAnnouncement(announcement.id);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => _CommentsSheetBuilder(
        announcementId: announcement.id,
      ),
    );
  }

  Widget _buildActions(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: [
          // Like button
          Expanded(
            child: _ActionButton(
              icon: myReaction != null
                  ? Image.network(myReaction!.emoji.emojiUrl,
                      width: 24, height: 24)
                  : Image.asset('assets/emojis/like.png',
                      width: 24, height: 24),
              label: myReaction?.emoji.emojiTitle ?? 'Like',
              onTap: () => _handleLike(context),
              onLongPress: () => _showReactionPicker(context),
            ),
          ),
          Container(
              width: 1,
              height: 24,
              color: globalColorScheme.outline.withOpacity(0.5)),
          // Comment button
          Expanded(
            child: _ActionButton(
              icon: Image.asset('assets/emojis/comments.png',
                  width: 24, height: 24),
              label: 'Comment',
              onTap: () => _openComments(context),
            ),
          ),
        ],
      ),
    );
  }

  void _handleLike(BuildContext context) {
    final reaction = Reaction(
      userId: '',
      id: '',
      announcementId: announcement.id,
      userName: '',
      emoji: EmojiEntity(
        emojiId: 'OrdFvRtWZeQFLhd0xUBa',
        emojiTitle: 'Like',
        emojiUrl:
            'https://firebasestorage.googleapis.com/v0/b/fitflexclub-fa604.firebasestorage.app/o/emojis%2Flike_emoji.png?alt=media&token=dbfaf7c5-de85-4bb5-9e12-87b9c1297e81',
      ),
      timestamp: DateTime.now(),
    );
    onReactionUpdate(announcement.id, reaction);
    context
        .read<AddReactionCubit>()
        .addReaction(reaction: reaction, announcementId: announcement.id);
  }

  void _showReactionPicker(BuildContext context) {
    showDialog(
      context: context,
      barrierColor: Colors.transparent,
      builder: (dialogContext) => Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 32),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(32),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.15),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: emojis.map((emoji) {
              return GestureDetector(
                onTap: () {
                  Navigator.pop(dialogContext);
                  final reaction = Reaction(
                    userId: '',
                    id: '',
                    announcementId: announcement.id,
                    userName: '',
                    emoji: emoji,
                    timestamp: DateTime.now(),
                  );
                  onReactionUpdate(announcement.id, reaction);
                  context.read<AddReactionCubit>().addReaction(
                        reaction: reaction,
                        announcementId: announcement.id,
                      );
                },
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Image.network(emoji.emojiUrl, width: 32, height: 32),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final Widget icon;
  final String label;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            icon,
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: globalColorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CommentsSheetBuilder extends StatelessWidget {
  final String announcementId;

  const _CommentsSheetBuilder({required this.announcementId});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<WatchCommentsByAnnouncmentIdCubit,
        WatchCommentsByAnnouncmentIdState>(
      builder: (context, state) {
        if (state is WatchCommentsByAnnouncmentIdComplete) {
          return Padding(
            padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom),
            child: CommentsSheet(
              comments: state.comments,
              onSend: (text) {
                context.read<AddcommentCubit>().addComment(
                      comment: Comment(
                        id: '',
                        userId: '',
                        announcementId: announcementId,
                        content: text,
                        timestamp: DateTime.now(),
                        userName: '',
                      ),
                      announcementId: announcementId,
                    );
              },
            ),
          );
        }
        return const SizedBox(
          height: 200,
          child: Center(child: CupertinoActivityIndicator()),
        );
      },
    );
  }
}
