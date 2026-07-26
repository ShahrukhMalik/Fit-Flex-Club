import 'package:fit_flex_club/src/core/common/theme/app_tokens.dart';
import 'package:fit_flex_club/src/core/common/widgets/fit_flex_header.dart';
import 'package:fit_flex_club/src/features/broadcast/data/models/emoji_model.dart';
import 'package:fit_flex_club/src/features/broadcast/domain/entities/reaction_entity.dart';
import 'package:fit_flex_club/src/features/broadcast/presentation/cubit/watchreactionsbyannouncmentid/watchreactionsbyannouncmentid_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class FitFlexReactionsPage extends StatefulWidget {
  final String announcementId;
  const FitFlexReactionsPage({
    super.key,
    required this.announcementId,
  });

  static const route = 'reactions_page';

  @override
  State<FitFlexReactionsPage> createState() => _FitFlexReactionsPageState();
}

class _FitFlexReactionsPageState extends State<FitFlexReactionsPage>
    with TickerProviderStateMixin {
  final ValueNotifier<List<Reaction>> originalReactionsNotifier =
      ValueNotifier([]);
  final ValueNotifier<List<Reaction>> emojiTabs = ValueNotifier([]);
  TabController? _tabController;

  @override
  void initState() {
    super.initState();
    context
        .read<WatchReactionsbyAnnouncmentIdCubit>()
        .getReactionsByAnnouncementId(widget.announcementId);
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

  void _updateEmojiTabs(List<Reaction> reactions) {
    final uniqueEmojiReactions = <String, Reaction>{};

    for (var reaction in reactions) {
      uniqueEmojiReactions.putIfAbsent(
          reaction.emoji.emojiTitle, () => reaction);
    }

    final uniqueReactions = uniqueEmojiReactions.values.toList()
      ..sort(
        (a, b) => a.emoji.emojiTitle.compareTo(b.emoji.emojiTitle),
      );

    _tabController?.dispose();
    _tabController = TabController(length: uniqueReactions.length, vsync: this);

    emojiTabs.value = uniqueReactions;
  }

  @override
  void dispose() {
    _tabController?.dispose();
    originalReactionsNotifier.dispose();
    emojiTabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FitFlexTokens.surface,
      body: Column(
        children: [
          FitFlexHeader(
            title: 'Reactions',
            showBack: true,
            onBack: () => context.pop(),
          ),
          Expanded(
            child: BlocListener<WatchReactionsbyAnnouncmentIdCubit,
                WatchReactionsbyAnnouncmentIdState>(
              listener: (context, state) {
                if (state is WatchReactionsbyAnnouncmentIdComplete) {
                  originalReactionsNotifier.value = state.reactions;
                  _updateEmojiTabs([
                    Reaction(
                      userId: '',
                      id: '',
                      announcementId: '',
                      userName: '',
                      emoji: EmojiModel(
                        emojiId: '',
                        emojiTitle: 'All',
                        emojiUrl: "",
                      ),
                      timestamp: DateTime.now(),
                    ),
                    ...state.reactions
                  ]);
                }
              },
              child: ValueListenableBuilder(
                valueListenable: emojiTabs,
                builder: (context, emojis, _) {
                  if (emojis.isEmpty || _tabController == null) {
                    return const _EmptyReactions();
                  }

                  return Column(
                    children: [
                      Container(
                        margin: const EdgeInsets.fromLTRB(
                          FitFlexTokens.space16,
                          FitFlexTokens.space16,
                          FitFlexTokens.space16,
                          FitFlexTokens.space8,
                        ),
                        decoration: BoxDecoration(
                          color: FitFlexTokens.card,
                          borderRadius:
                              BorderRadius.circular(FitFlexTokens.radiusPill),
                          border: Border.all(
                              color: FitFlexTokens.cardBorder, width: 1),
                        ),
                        child: TabBar(
                          tabAlignment: TabAlignment.start,
                          controller: _tabController!,
                          isScrollable: true,
                          labelColor: FitFlexTokens.ink,
                          unselectedLabelColor: FitFlexTokens.inkSoft,
                          indicator: BoxDecoration(
                            color: FitFlexTokens.peachTint,
                            borderRadius:
                                BorderRadius.circular(FitFlexTokens.radiusPill),
                          ),
                          indicatorSize: TabBarIndicatorSize.tab,
                          dividerColor: Colors.transparent,
                          splashBorderRadius:
                              BorderRadius.circular(FitFlexTokens.radiusPill),
                          labelStyle: FitFlexTokens.label,
                          padding:
                              const EdgeInsets.all(FitFlexTokens.space4),
                          labelPadding: const EdgeInsets.symmetric(
                              horizontal: FitFlexTokens.space4),
                          tabs: emojis.map((emoji) {
                            if (emoji.emoji.emojiTitle == "All") {
                              return const Tab(
                                child: Padding(
                                  padding:
                                      EdgeInsets.symmetric(horizontal: 16.0),
                                  child: Text('All'),
                                ),
                              );
                            }
                            return Tab(
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12.0),
                                child: SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: Image.network(
                                    emoji.emoji.emojiUrl,
                                    fit: BoxFit.contain,
                                    semanticLabel: emoji.emoji.emojiTitle,
                                    errorBuilder:
                                        (context, error, stackTrace) =>
                                            const Icon(Icons.error_outline,
                                                size: 24),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      Expanded(
                        child: TabBarView(
                          controller: _tabController!,
                          children: emojis.map((emoji) {
                            return ValueListenableBuilder(
                              valueListenable: originalReactionsNotifier,
                              builder: (context, reactions, _) {
                                final filtered = emoji.emoji.emojiTitle == "All"
                                    ? reactions
                                    : reactions
                                        .where((r) =>
                                            r.emoji.emojiTitle ==
                                            emoji.emoji.emojiTitle)
                                        .toList();

                                if (filtered.isEmpty) {
                                  return const _EmptyReactions();
                                }

                                return ListView.separated(
                                  physics: const BouncingScrollPhysics(),
                                  padding: const EdgeInsets.fromLTRB(
                                    FitFlexTokens.space16,
                                    FitFlexTokens.space8,
                                    FitFlexTokens.space16,
                                    FitFlexTokens.space24,
                                  ),
                                  itemCount: filtered.length,
                                  separatorBuilder: (_, __) => const SizedBox(
                                      height: FitFlexTokens.space8),
                                  itemBuilder: (_, i) => _ReactionTile(
                                    reaction: filtered[i],
                                    timeAgo:
                                        timeAgoSinceDate(filtered[i].timestamp),
                                  ),
                                );
                              },
                            );
                          }).toList(),
                        ),
                      )
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReactionTile extends StatelessWidget {
  final Reaction reaction;
  final String timeAgo;
  const _ReactionTile({required this.reaction, required this.timeAgo});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: FitFlexTokens.card,
        borderRadius: BorderRadius.circular(FitFlexTokens.radiusLg),
        border: Border.all(color: FitFlexTokens.cardBorder, width: 1),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: FitFlexTokens.peachTint,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              reaction.userName.isNotEmpty
                  ? reaction.userName[0].toUpperCase()
                  : '?',
              style: const TextStyle(
                color: FitFlexTokens.peachTextDeep,
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
            ),
          ),
          const SizedBox(width: FitFlexTokens.space12),
          Expanded(
            child: Text(
              reaction.userName.isNotEmpty ? reaction.userName : 'Someone',
              style: FitFlexTokens.bodyStrong,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (reaction.emoji.emojiUrl.isNotEmpty) ...[
            SizedBox(
              width: 22,
              height: 22,
              child: Image.network(
                reaction.emoji.emojiUrl,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) =>
                    const SizedBox(width: 22, height: 22),
              ),
            ),
            const SizedBox(width: FitFlexTokens.space8),
          ],
          Text(timeAgo, style: FitFlexTokens.caption),
        ],
      ),
    );
  }
}

class _EmptyReactions extends StatelessWidget {
  const _EmptyReactions();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
              color: FitFlexTokens.peachTint,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.emoji_emotions_outlined,
              size: 34,
              color: FitFlexTokens.peachTextDeep,
            ),
          ),
          const SizedBox(height: FitFlexTokens.space16),
          const Text('No reactions yet', style: FitFlexTokens.titleSm),
        ],
      ),
    );
  }
}
