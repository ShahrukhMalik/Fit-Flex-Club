import 'package:fit_flex_club/src/core/common/theme/app_tokens.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fit_flex_club/src/core/common/services/service_locator.dart';
import 'package:fit_flex_club/src/core/common/widgets/fit_flex_header.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_dialog.dart';
import 'package:fit_flex_club/src/core/util/error/exceptions.dart';
import 'package:fit_flex_club/src/features/broadcast/presentation/pages/fit_flex_select_clients_page.dart';
import 'package:fit_flex_club/src/features/broadcast/presentation/pages/fit_flex_trainer_hub_page.dart';
import 'package:fit_flex_club/src/features/chat/domain/entities/chat_entity.dart';
import 'package:fit_flex_club/src/features/chat/domain/repositories/chat_repository.dart';
import 'package:fit_flex_club/src/features/chat/presentation/cubit/startchat/startchat_cubit.dart';
import 'package:fit_flex_club/src/features/chat/presentation/cubit/watchchatstream/watchchatstream_cubit.dart';
import 'package:fit_flex_club/src/features/chat/presentation/pages/fit_flex_chat_window_page.dart';
import 'package:fit_flex_club/src/features/client_profile/data/models/client_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class FitFlexOneToOneChatPage extends StatefulWidget {
  static const route = 'one_to_one_chat';

  const FitFlexOneToOneChatPage({
    super.key,
  });

  @override
  State<FitFlexOneToOneChatPage> createState() =>
      _FitFlexOneToOneChatPageState();
}

class _FitFlexOneToOneChatPageState extends State<FitFlexOneToOneChatPage> {
  final ValueNotifier<List<ChatEntity>> chatsNotifier = ValueNotifier([]);

  late String currentUserId;
  @override
  void initState() {
    super.initState();
    currentUserId = getIt<FirebaseAuth>().currentUser!.uid;
    context.read<WatchChatStreamCubit>().getChats();
  }

  Future<void> onAddChat() async {
    final result = await context.push(
      '${FitFlexTrainerHubPage.route}/${FitFlexOneToOneChatPage.route}/${FitFlexSelectClientsPage.route}',
      extra: {
        'forChat': true,
        'selectedClients': null,
        'currentChats': chatsNotifier.value
      },
    );

    if (result.runtimeType == ClientModel) {
      if (!mounted) return;
      final client = result as ClientModel;
      if (client.id == null) {
        Fluttertoast.showToast(msg: 'Client Id not found');
        return;
      }
      final chat = ChatEntity(
        id: '',
        members: [
          {
            'userId': client.id,
            'userName': client.username,
          },
          {
            'userId': currentUserId,
            'userName': "Trainer",
          },
        ],
        lastMessage: 'No messages yet..',
        lastSender: currentUserId,
        lastTimestamp: DateTime.now(),
        unreadCount: {client.id ?? 'N/A': 0, currentUserId: 0},
      );
      context.read<StartChatCubit>().startChat(chat);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FitFlexTokens.surface,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: FitFlexTokens.peach,
        foregroundColor: FitFlexTokens.ink,
        onPressed: onAddChat,
        icon: const Icon(Icons.add_comment_rounded),
        label: const Text('New chat', style: FitFlexTokens.bodyStrong),
      ),
      body: Column(
        children: [
          FitFlexHeader(
            title: 'Messages',
            subtitle: 'Chat directly with your clients',
            showBack: true,
            onBack: () => context.pop(),
          ),
          Expanded(
            child: BlocListener<StartChatCubit, StartChatState>(
              listener: (context, state) {
                if (state is StartChatLoading) {
                  PlatformDialog.showLoadingDialog(
                    context: context,
                    message: "Initiating a chat",
                  );
                }

                if (state is StartChatComplete) {
                  context.pop();
                }

                if (state is StartChatError) {
                  context.pop(); // Dismiss loading dialog
                  PlatformDialog.showAlertDialog(
                    context: context,
                    title: "Chat",
                    message: state.failure.message ?? "Failed to start chat",
                  );
                }
              },
              child: BlocConsumer<WatchChatStreamCubit, WatchChatStreamState>(
                listener: (context, state) {
                  if (state is WatchChatStreamComplete) {
                    final chats = state.chats;

                    if (chats.isEmpty) {
                      try {
                        getIt<ChatRepository>().getAllChats();
                      } on ServerException catch (error) {
                        Fluttertoast.showToast(msg: error.errorMessage);
                      } on CacheException catch (error) {
                        Fluttertoast.showToast(msg: error.errorMessage);
                      }
                    } else {
                      chatsNotifier.value = chats;
                    }
                  }
                },
                builder: (context, state) {
                  if (state is WatchChatStreamComplete) {
                    final chats = state.chats;
                    if (chats.isNotEmpty) {
                      return ListView.separated(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(
                          FitFlexTokens.space16,
                          FitFlexTokens.space16,
                          FitFlexTokens.space16,
                          100,
                        ),
                        itemCount: chats.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: FitFlexTokens.space12),
                        itemBuilder: (context, index) {
                          final chat = chats[index];
                          final userName = chat.members
                              .where(
                                (element) =>
                                    element['userId'] != currentUserId,
                              )
                              .first['userName'] as String;
                          final unread = chat.unreadCount[currentUserId] ?? 0;
                          final formattedTime =
                              DateFormat.Hm().format(chat.lastTimestamp);
                          return _ChatCard(
                            userName: userName,
                            lastMessage: chat.lastMessage,
                            time: formattedTime,
                            unreadCount: unread,
                            onTap: () {
                              context.push(
                                '${FitFlexTrainerHubPage.route}/${FitFlexOneToOneChatPage.route}/${FitFlexChatWindowPage.route}',
                                extra: {
                                  'chat': chat,
                                  'currentUserId': currentUserId,
                                },
                              );
                            },
                          );
                        },
                      );
                    } else {
                      return const _EmptyChats();
                    }
                  }
                  return const _EmptyChats(loading: true);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatCard extends StatelessWidget {
  final String userName;
  final String lastMessage;
  final String time;
  final int unreadCount;
  final VoidCallback onTap;

  const _ChatCard({
    required this.userName,
    required this.lastMessage,
    required this.time,
    required this.unreadCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasUnread = unreadCount > 0;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: FitFlexTokens.card,
          borderRadius: BorderRadius.circular(FitFlexTokens.radiusLg),
          border: Border.all(color: FitFlexTokens.cardBorder, width: 1),
        ),
        child: Row(
          children: [
            Container(
              width: FitFlexTokens.iconTile,
              height: FitFlexTokens.iconTile,
              decoration: const BoxDecoration(
                color: FitFlexTokens.peachTint,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                userName.isNotEmpty ? userName[0].toUpperCase() : '?',
                style: const TextStyle(
                  color: FitFlexTokens.peachTextDeep,
                  fontWeight: FontWeight.w600,
                  fontSize: 18,
                ),
              ),
            ),
            const SizedBox(width: FitFlexTokens.space12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    userName,
                    style: FitFlexTokens.bodyStrong,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    lastMessage,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: hasUnread
                        ? FitFlexTokens.body.copyWith(
                            color: FitFlexTokens.ink,
                            fontWeight: FontWeight.w500)
                        : FitFlexTokens.caption,
                  ),
                ],
              ),
            ),
            const SizedBox(width: FitFlexTokens.space8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(time, style: FitFlexTokens.caption),
                const SizedBox(height: 6),
                if (hasUnread)
                  Container(
                    padding: const EdgeInsets.all(6),
                    constraints:
                        const BoxConstraints(minWidth: 22, minHeight: 22),
                    decoration: const BoxDecoration(
                      color: FitFlexTokens.peachDeep,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      unreadCount > 99 ? '99+' : unreadCount.toString(),
                      style: const TextStyle(
                        color: FitFlexTokens.ink,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        height: 1,
                      ),
                    ),
                  )
                else
                  const SizedBox(height: 22),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyChats extends StatelessWidget {
  final bool loading;
  const _EmptyChats({this.loading = false});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(FitFlexTokens.space32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: FitFlexTokens.peachTint,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.forum_outlined,
                size: 34,
                color: FitFlexTokens.peachTextDeep,
              ),
            ),
            const SizedBox(height: FitFlexTokens.space16),
            Text(
              loading ? 'Getting your chats…' : 'No conversations yet',
              style: FitFlexTokens.titleSm,
            ),
            if (!loading) ...[
              const SizedBox(height: FitFlexTokens.space4),
              const Text(
                'Start a chat with your clients to see it here.',
                textAlign: TextAlign.center,
                style: FitFlexTokens.caption,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
