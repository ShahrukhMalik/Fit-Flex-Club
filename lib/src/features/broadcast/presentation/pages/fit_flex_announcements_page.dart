import 'package:fit_flex_club/src/core/common/theme/app_tokens.dart';
import 'package:fit_flex_club/src/core/common/widgets/fit_flex_header.dart';
import 'package:fit_flex_club/src/core/common/theme/basic_theme.dart';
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

  // Header search + category filter.
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  PostType? _typeFilter; // null = All

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);
    _searchCtrl.addListener(() => setState(() => _query = _searchCtrl.text));
    context.read<WatchAnnouncementCubit>().getAnnouncements();
    context.read<GetEmojisCubit>().getEmojis();
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  List<Announcement> _applyFilters(List<Announcement> list) {
    final q = _query.trim().toLowerCase();
    return list.where((a) {
      final matchesType = _typeFilter == null || a.postType == _typeFilter;
      final matchesQuery =
          q.isEmpty || (a.content ?? '').toLowerCase().contains(q);
      return matchesType && matchesQuery;
    }).toList();
  }

  bool get _filtersActive => _query.trim().isNotEmpty || _typeFilter != null;

  Widget _buildHeader() {
    return BlocBuilder<WatchAnnouncementCubit, WatchAnnouncementState>(
      builder: (context, state) {
        final count = state is WatchAnnouncementComplete
            ? state.announcements.length
            : 0;
        return FitFlexHeader(
          title: 'Announcements',
          subtitle:
              '${widget.isTrainer ? 'Your posts' : 'Updates from your coach'} · $count post${count == 1 ? '' : 's'}',
          showBack: widget.isTrainer,
          onBack: () => context.pop(),
          leading: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: FitFlexTokens.peach.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(FitFlexTokens.radiusMd),
            ),
            child: const Icon(Icons.campaign_rounded,
                color: FitFlexTokens.peach, size: 26),
          ),
          bottom: _headerBottom(),
        );
      },
    );
  }

  Widget _headerBottom() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: FitFlexTokens.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 44,
            padding:
                const EdgeInsets.symmetric(horizontal: FitFlexTokens.space12),
            decoration: BoxDecoration(
              color: FitFlexTokens.onInk.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(FitFlexTokens.radiusMd),
            ),
            child: Row(
              children: [
                const Icon(Icons.search,
                    color: FitFlexTokens.onInkMuted, size: 20),
                const SizedBox(width: FitFlexTokens.space8),
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    style: FitFlexTokens.body
                        .copyWith(color: FitFlexTokens.onInk, fontSize: 14),
                    cursorColor: FitFlexTokens.peach,
                    decoration: InputDecoration(
                      isCollapsed: true,
                      border: InputBorder.none,
                      hintText: 'Search announcements',
                      hintStyle: FitFlexTokens.body.copyWith(
                          color: FitFlexTokens.onInkMuted, fontSize: 14),
                    ),
                  ),
                ),
                if (_query.isNotEmpty)
                  GestureDetector(
                    onTap: () => _searchCtrl.clear(),
                    child: const Icon(Icons.close_rounded,
                        color: FitFlexTokens.onInkMuted, size: 18),
                  ),
              ],
            ),
          ),
          const SizedBox(height: FitFlexTokens.space12),
          Row(
            children: [
              _filterChip('All', null),
              const SizedBox(width: FitFlexTokens.space8),
              _filterChip('Threads', PostType.text),
              const SizedBox(width: FitFlexTokens.space8),
              _filterChip('Gallery', PostType.image),
              const SizedBox(width: FitFlexTokens.space8),
              _filterChip('Clips', PostType.video),
            ],
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String label, PostType? type) {
    final selected = _typeFilter == type;
    return GestureDetector(
      onTap: () => setState(() => _typeFilter = type),
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: FitFlexTokens.space16, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? FitFlexTokens.peach
              : FitFlexTokens.onInk.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(FitFlexTokens.radiusMd),
        ),
        child: Text(
          label,
          style: FitFlexTokens.label.copyWith(
            color: selected ? FitFlexTokens.ink : FitFlexTokens.onInk,
          ),
        ),
      ),
    );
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
      backgroundColor: FitFlexTokens.surface,
      floatingActionButton: widget.isTrainer
          ? FloatingActionButton.extended(
              onPressed: () => context.go(
                '${FitFlexTrainerHubPage.route}/${FitFlexAnnouncementsPage.route}/${FitFlexPostAnnouncmentsPage.route}',
              ),
              backgroundColor: FitFlexTokens.peach,
              foregroundColor: FitFlexTokens.ink,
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
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: BlocListener<GetEmojisCubit, GetEmojisState>(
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
              final announcements = _applyFilters(state.announcements);

              if (announcements.isEmpty) {
                return Center(
                  child: Container(
                    width: 320,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: FitFlexTokens.surface,
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color:
                            FitFlexTokens.outline.withValues(alpha: 0.3),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: FitFlexTokens.peach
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
                                FitFlexTokens.peach,
                                FitFlexTokens.coral,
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
                            color: FitFlexTokens.ink,
                            size: 26,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          state.loadFailed
                              ? "Couldn't load announcements.\nCheck your connection and try again."
                              : _filtersActive
                                  ? 'No matching announcements'
                                  : 'No announcements yet',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                            color: FitFlexTokens.ink,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        if (!state.loadFailed) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Updates from your trainer and gym will appear here.',
                            style: TextStyle(
                              color: FitFlexTokens.inkSoft,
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
                              foregroundColor: FitFlexTokens.peach,
                            ),
                            icon: Icon(
                              Icons.refresh,
                              size: 20,
                              color: FitFlexTokens.peach,
                            ),
                            label: Text(
                              'Retry',
                              style: TextStyle(
                                color: FitFlexTokens.peach,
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
                color: FitFlexTokens.peach,
                onRefresh: () async {
                  await context
                      .read<WatchAnnouncementCubit>()
                      .refreshAnnouncements();
                },
                child: ListView.builder(
                  // Bottom inset only needs to clear the trainer's "New Post"
                  // FAB; the client view sits above the dashboard nav bar, so a
                  // small inset is enough (no dead space).
                  padding: EdgeInsets.fromLTRB(
                      16, 8, 16, widget.isTrainer ? 96 : 24),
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
                                  FitFlexTokens.peachDeep
                                      .withValues(alpha: 0.3),
                                  FitFlexTokens.peach
                                      .withValues(alpha: 0.1),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: FitFlexTokens.peach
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
                                        FitFlexTokens.peach,
                                        FitFlexTokens.coral,
                                      ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Icon(
                                    Icons.campaign_rounded,
                                    color: FitFlexTokens.ink,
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
                                          color: FitFlexTokens.ink,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 19,
                                          letterSpacing: -0.3,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        'News from your trainer and gym',
                                        style: TextStyle(
                                          color: FitFlexTokens.inkSoft,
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
                                color: FitFlexTokens.peachDeep
                                    .withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: CupertinoActivityIndicator(
                                color: FitFlexTokens.peach,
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
                      color: FitFlexTokens.peach,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Loading updates...',
                    style: TextStyle(
                      color: FitFlexTokens.inkSoft,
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
            ),
          ],
        ),
    );
  }
}
