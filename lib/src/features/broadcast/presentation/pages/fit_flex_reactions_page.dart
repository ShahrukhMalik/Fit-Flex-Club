import 'package:fit_flex_club/src/core/common/theme/basic_theme.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_appbar.dart';
import 'package:fit_flex_club/src/features/broadcast/data/models/emoji_model.dart';
import 'package:fit_flex_club/src/features/broadcast/domain/entities/reaction_entity.dart';
import 'package:fit_flex_club/src/features/broadcast/presentation/cubit/watchreactionsbyannouncmentid/watchreactionsbyannouncmentid_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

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
      appBar: PlatformAppbar.basicAppBar(
        title: "Reactions",
        foregroundColor: globalColorScheme.onSurface,
        context: context,
        backgroundColor: globalColorScheme.surface,
      ),
      body: BlocListener<WatchReactionsbyAnnouncmentIdCubit,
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
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: globalColorScheme.primaryContainer
                            .withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.emoji_emotions_outlined,
                        size: 40,
                        color: globalColorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'No reactions yet',
                      style: TextStyle(
                        color: globalColorScheme.onSurfaceVariant,
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              );
            }

            return Column(
              children: [
                TabBar(
                  tabAlignment: TabAlignment.start,
                  controller: _tabController!,
                  isScrollable: true,
                  labelColor: globalColorScheme.onSurface,
                  unselectedLabelColor: globalColorScheme.onSurfaceVariant,
                  indicatorColor: globalColorScheme.primary,
                  indicatorSize: TabBarIndicatorSize.tab,
                  dividerColor:
                      globalColorScheme.outline.withValues(alpha: 0.3),
                  labelPadding:
                      const EdgeInsets.symmetric(horizontal: 12),
                  tabs: emojis.map((emoji) {
                    if (emoji.emoji.emojiTitle == "All") {
                      return const Tab(
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16.0),
                          child: Text('All'),
                        ),
                      );
                    }
                    return Tab(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8.0),
                        child: SizedBox(
                          width: 24,
                          height: 24,
                          child: Image.network(
                            emoji.emoji.emojiUrl,
                            fit: BoxFit.contain,
                            semanticLabel: emoji.emoji.emojiTitle,
                            errorBuilder: (context, error, stackTrace) =>
                                const Icon(Icons.error_outline, size: 24),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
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
                            return Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: globalColorScheme
                                          .primaryContainer
                                          .withValues(alpha: 0.2),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.emoji_emotions_outlined,
                                      size: 40,
                                      color: globalColorScheme.primary,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    'No reactions yet',
                                    style: TextStyle(
                                      color:
                                          globalColorScheme.onSurfaceVariant,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }

                          return ListView.builder(
                            itemCount: filtered.length,
                            itemBuilder: (_, i) => Container(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: ListTile(
                                dense: true,
                                leading: CircleAvatar(
                                  backgroundColor: Colors.transparent,
                                  child: Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          globalColorScheme.primary,
                                          globalColorScheme.secondary,
                                        ],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      ),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Center(
                                      child: Text(
                                        filtered[i].userName.isNotEmpty
                                            ? filtered[i].userName[0]
                                            : '?',
                                        style: TextStyle(
                                          color:
                                              globalColorScheme.onPrimary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                title: Text(
                                  filtered[i].userName,
                                  style: TextStyle(
                                    color: globalColorScheme.onSurface,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  timeAgoSinceDate(
                                    filtered[i].timestamp,
                                  ),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color:
                                        globalColorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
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
    );
  }
}
