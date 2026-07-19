import 'package:fit_flex_club/src/core/common/theme/basic_theme.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_appbar.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_dialog.dart';
import 'package:fit_flex_club/src/features/broadcast/domain/entities/announcement_entity.dart';
import 'package:fit_flex_club/src/features/broadcast/domain/entities/emoji_entity.dart';
import 'package:fit_flex_club/src/features/broadcast/domain/entities/reaction_entity.dart';
import 'package:fit_flex_club/src/features/broadcast/presentation/cubit/getemojis/getemojis_cubit.dart';
import 'package:fit_flex_club/src/features/broadcast/presentation/cubit/watchannouncement/watchannouncement_cubit.dart';
import 'package:fit_flex_club/src/features/broadcast/presentation/pages/fit_flex_post_announcments_page.dart';
import 'package:fit_flex_club/src/features/broadcast/presentation/pages/fit_flex_trainer_hub_page.dart';
import 'package:fit_flex_club/src/features/broadcast/presentation/widgets/announcement_card_widget.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class FitFlexAnnouncementsPage extends StatefulWidget {
  static const route = 'announcements_page';
  static const clientRoute = '/announcements_page';
  final bool isTrainer;
  const FitFlexAnnouncementsPage({
    super.key,
    this.isTrainer = false,
  });

  @override
  State<FitFlexAnnouncementsPage> createState() =>
      _FitFlexAnnouncementsPageState();
}

class _FitFlexAnnouncementsPageState extends State<FitFlexAnnouncementsPage> {
  final ValueNotifier<List<EmojiEntity>> emojisNotifier = ValueNotifier([]);
  final ValueNotifier<Map<String, Reaction?>> reactionsNotifier =
      ValueNotifier<Map<String, Reaction?>>({});

  // Announcement ids the user has reacted to in this session. For these, the
  // optimistic local value is authoritative and must not be overwritten by the
  // (possibly stale) server-enriched `myReaction` on later stream emissions.
  final Set<String> _userReactedIds = {};

  // ScrollController for infinite scroll pagination
  late ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);
    context.read<WatchAnnouncementCubit>().getAnnouncements();
    context.read<GetEmojisCubit>().getEmojis();
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  /// Scroll listener for infinite scroll - triggers load more when near bottom
  void _onScroll() {
    if (_isNearBottom) {
      context.read<WatchAnnouncementCubit>().loadMoreAnnouncements();
    }
  }

  /// Check if user has scrolled to 80% of the list
  bool get _isNearBottom {
    if (!_scrollController.hasClients) return false;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.offset;
    return currentScroll >= (maxScroll * 0.8);
  }

  /// User tapped a reaction: mark this announcement as user-owned and apply the
  /// optimistic value.
  void updateReaction(String announcementId, Reaction? reaction) {
    _userReactedIds.add(announcementId);
    final currentReactions =
        Map<String, Reaction?>.from(reactionsNotifier.value);
    currentReactions[announcementId] = reaction;
    reactionsNotifier.value = currentReactions;
  }

  /// Seed reactions from the server-enriched entities, but never override an
  /// announcement the user has already reacted to this session.
  void _seedReactionsFromServer(List<Announcement> announcements) {
    final currentReactions =
        Map<String, Reaction?>.from(reactionsNotifier.value);
    var changed = false;
    for (final announcement in announcements) {
      if (_userReactedIds.contains(announcement.id)) continue;
      if (currentReactions[announcement.id] != announcement.myReaction) {
        currentReactions[announcement.id] = announcement.myReaction;
        changed = true;
      }
    }
    if (changed) reactionsNotifier.value = currentReactions;
  }

  String timeAgoSinceDate(DateTime postDate) {
    final now = DateTime.now();
    final difference = now.difference(postDate);

    if (difference.inSeconds < 60) {
      return '${difference.inSeconds}s';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h';
    } else if (difference.inDays < 30) {
      return '${difference.inDays}d';
    } else if (difference.inDays < 365) {
      final months = (difference.inDays / 30).floor();
      return '${months}mon';
    } else {
      final years = (difference.inDays / 365).floor();
      return '${years}yr';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: globalColorScheme.surfaceContainerHighest,
      appBar: PlatformAppbar.basicAppBar(
        title: "Announcements",
        foregroundColor: globalColorScheme.primary,
        context: context,
        backgroundColor: globalColorScheme.surface,
        automaticallyImplyLeading: widget.isTrainer,
        onLeadingPressed: widget.isTrainer
            ? () {
                if (widget.isTrainer) {
                  context.pop();
                } else {
                  context.go('/');
                }
              }
            : null,
        // trailing: IconButton(onPressed: () {}, icon: Icon(Icons.more_vert)),
      ),
      floatingActionButton: widget.isTrainer
          ? FloatingActionButton.extended(
              onPressed: () => context.go(
                '${FitFlexTrainerHubPage.route}/${FitFlexAnnouncementsPage.route}/${FitFlexPostAnnouncmentsPage.route}',
              ),
              backgroundColor: globalColorScheme.primary,
              foregroundColor: globalColorScheme.onPrimary,
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              extendedPadding:
                  const EdgeInsets.symmetric(horizontal: 20),
              icon: const Icon(Icons.edit_note_rounded),
              label: const Text(
                'New Post',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  letterSpacing: 0.5,
                ),
              ),
            )
          : null,
      body: BlocListener<GetEmojisCubit, GetEmojisState>(
        listener: (context, state) {
          if (state is GetEmojisComplete) {
            emojisNotifier.value = state.emojis;
            // context.pop();
          }

          if (state is GetEmojisLoading) {
            // PlatformDialog.showLoadingDialog(context: context);
          }

          if (state is GetEmojisError) {
            WidgetsBinding.instance.addPostFrameCallback(
              (timeStamp) {
                PlatformDialog.showAlertDialog(
                  context: context,
                  title: "Announcement",
                  message: state.failure.message ?? "Something went wrong.",
                );
              },
            );
          }
        },
        child: BlocConsumer<WatchAnnouncementCubit, WatchAnnouncementState>(
          builder: (context, state) {
            if (state is WatchAnnouncementComplete) {
              final announcements = state.announcements;

              if (announcements.isEmpty) {
                return Center(
                  child: Container(
                    width: 320,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: globalColorScheme.surface,
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color:
                            globalColorScheme.outline.withValues(alpha: 0.3),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: globalColorScheme.primary
                              .withValues(alpha: 0.1),
                          blurRadius: 20,
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                globalColorScheme.primary,
                                globalColorScheme.secondary,
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Icon(
                            state.loadFailed
                                ? Icons.cloud_off_outlined
                                : Icons.campaign_outlined,
                            color: globalColorScheme.onPrimary,
                            size: 26,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          state.loadFailed
                              ? "Couldn't load announcements.\nCheck your connection and try again."
                              : 'No announcements yet',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                            color: globalColorScheme.onSurface,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        if (!state.loadFailed) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Updates from your trainer and gym will appear here.',
                            style: TextStyle(
                              color: globalColorScheme.onSurfaceVariant,
                              fontSize: 13.5,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                        if (state.loadFailed) ...[
                          const SizedBox(height: 12),
                          TextButton.icon(
                            onPressed: () => context
                                .read<WatchAnnouncementCubit>()
                                .refreshAnnouncements(),
                            style: TextButton.styleFrom(
                              foregroundColor: globalColorScheme.primary,
                            ),
                            icon: Icon(
                              Icons.refresh,
                              size: 20,
                              color: globalColorScheme.primary,
                            ),
                            label: Text(
                              'Retry',
                              style: TextStyle(
                                color: globalColorScheme.primary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }

              // Extract pagination state for UI
              final isLoadingMore = state.isLoadingMore;

              return RefreshIndicator(
                color: globalColorScheme.primary,
                onRefresh: () async {
                  await context
                      .read<WatchAnnouncementCubit>()
                      .refreshAnnouncements();
                },
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 104),
                  child: ListView.builder(
                    scrollCacheExtent: ScrollCacheExtent.pixels(
                        MediaQuery.of(context).size.height * 2),
                    controller: _scrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    // Header + optional footer loader.
                    itemCount:
                        announcements.length + (isLoadingMore ? 1 : 0) + 1,
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return Padding(
                          padding: const EdgeInsets.fromLTRB(0, 8, 0, 16),
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  globalColorScheme.primaryContainer
                                      .withValues(alpha: 0.3),
                                  globalColorScheme.primary
                                      .withValues(alpha: 0.1),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: globalColorScheme.primary
                                    .withValues(alpha: 0.2),
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        globalColorScheme.primary,
                                        globalColorScheme.secondary,
                                      ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Icon(
                                    Icons.campaign_rounded,
                                    color: globalColorScheme.onPrimary,
                                    size: 24,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Community Updates',
                                        style: TextStyle(
                                          color: globalColorScheme.onSurface,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 19,
                                          letterSpacing: -0.3,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        'News from your trainer and gym',
                                        style: TextStyle(
                                          color: globalColorScheme
                                              .onSurfaceVariant,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }
                      index -= 1;
                      // Show loading indicator at the end
                      if (index == announcements.length) {
                        return Padding(
                          padding: const EdgeInsets.all(20),
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: globalColorScheme.primaryContainer
                                    .withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: CupertinoActivityIndicator(
                                color: globalColorScheme.primary,
                              ),
                            ),
                          ),
                        );
                      }
                      final announcement = announcements[index];
                      // Stable per-item key: when items are prepended/merged,
                      // Flutter matches existing cards by id and preserves
                      // their state (video playback, scroll) instead of
                      // rebuilding the whole list.
                      return KeyedSubtree(
                        key: ValueKey(announcement.id),
                        child: ValueListenableBuilder(
                          valueListenable: reactionsNotifier,
                          builder: (context, reactions, _) {
                            return ValueListenableBuilder(
                              valueListenable: emojisNotifier,
                              builder: (context, emojis, _) {
                                return AnnouncementCard(
                                  announcement: announcement,
                                  isTrainer: widget.isTrainer,
                                  emojis: emojis,
                                  myReaction: reactions[announcement.id],
                                  onReactionUpdate: updateReaction,
                                  timeAgoFormatter: timeAgoSinceDate,
                                );
                              },
                            );
                          },
                        ),
                      );
                    },
                  ),
                ),
              );
            }
            if (state is WatchAnnouncementError) {
              return Center(
                child: Text(
                  textAlign: TextAlign.justify,
                  state.failure.message ?? "Something went wrong",
                ),
              );
              // PlatformDialog.showAlertDialog(
              //   context: context,
              //   title: "Announcements",
              //   message: state.failure.message ?? "Something went wrong",
              // );
            }
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 40,
                    height: 40,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: globalColorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Loading updates...',
                    style: TextStyle(
                      color: globalColorScheme.onSurfaceVariant,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            );
          },
          listener: (context, state) {
            if (state is WatchAnnouncementComplete) {
              _seedReactionsFromServer(state.announcements);
            }
            if (state is WatchAnnouncementError) {
              PlatformDialog.showAlertDialog(
                onConfirm: () {
                  // context.pop();
                  context.go('/');
                },
                context: context,
                title: "Announcements",
                message: state.failure.message ?? "Something went wrong",
              );
            }
          },
        ),
      ),
    );
  }
}
