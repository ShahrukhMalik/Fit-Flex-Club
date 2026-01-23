import 'dart:ui';

import 'package:fit_flex_club/src/core/common/theme/basic_theme.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_appbar.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_dialog.dart';
import 'package:fit_flex_club/src/features/broadcast/domain/entities/emoji_entity.dart';
import 'package:fit_flex_club/src/features/broadcast/domain/entities/reaction_entity.dart';
import 'package:fit_flex_club/src/features/broadcast/presentation/cubit/getemojis/getemojis_cubit.dart';
import 'package:fit_flex_club/src/features/broadcast/presentation/cubit/watchannouncement/watchannouncement_cubit.dart';
import 'package:fit_flex_club/src/features/broadcast/presentation/pages/fit_flex_post_announcments_page.dart';
import 'package:fit_flex_club/src/features/broadcast/presentation/pages/fit_flex_trainer_hub_page.dart';
import 'package:fit_flex_club/src/features/broadcast/presentation/widgets/announcement_card_widget.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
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

  void updateReaction(String announcementId, Reaction? reaction) {
    final currentReactions =
        Map<String, Reaction?>.from(reactionsNotifier.value);
    currentReactions[announcementId] = reaction;
    reactionsNotifier.value = currentReactions;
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
      appBar: PlatformAppbar.basicAppBar(
        title: "Announcements",
        foregroundColor: globalColorScheme.primary,
        context: context,
        backgroundColor: globalColorScheme.onPrimaryContainer,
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
              icon: IconButton.filled(
                onPressed: null,
                icon: Icon(
                  Icons.add,
                ),
              ),
              label: Text(
                'Post',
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
        child: Container(
          color: globalColorScheme.surfaceContainerHighest, // Warm background
          child: BlocConsumer<WatchAnnouncementCubit, WatchAnnouncementState>(
            builder: (context, state) {
              if (state is WatchAnnouncementComplete) {
                final announcements = state.announcements;

                if (announcements.isEmpty) {
                  if (state.firstLoad) {
                    return Center(
                      child: CircularProgressIndicator(),
                    );
                  } else {
                    return Positioned.fill(
                      child: BackdropFilter(
                        filter: ImageFilter.blur(
                          sigmaX: 6.0,
                          sigmaY: 6.0,
                        ),
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.8),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              'No announcments done yet..',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ),
                    );
                  }
                }

                // Extract pagination state for UI
                final isLoadingMore = state.isLoadingMore;

                return RefreshIndicator(
                  onRefresh: () async {
                    await context
                        .read<WatchAnnouncementCubit>()
                        .refreshAnnouncements();
                  },
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 110),
                    child: ListView.builder(
                      controller: _scrollController,
                      physics: const AlwaysScrollableScrollPhysics(),
                      cacheExtent: MediaQuery.of(context).size.height * 2,
                      // Add 1 for loading indicator when there's more to load
                      itemCount: announcements.length + (isLoadingMore ? 1 : 0),
                      itemBuilder: (context, index) {
                        // Show loading indicator at the end
                        if (index == announcements.length) {
                          return Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Center(
                              child: CupertinoActivityIndicator(),
                            ),
                          );
                        }
                        final announcement = announcements[index];
                        return ValueListenableBuilder(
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
                child: CircularProgressIndicator(),
              );
            },
            listener: (context, state) {
              if (state is WatchAnnouncementComplete) {
                final announcements = state.announcements;
                for (final announcement in announcements) {
                  updateReaction(
                    announcement.id,
                    announcement.myReaction,
                  );
                }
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
      ),
    );
  }
}
