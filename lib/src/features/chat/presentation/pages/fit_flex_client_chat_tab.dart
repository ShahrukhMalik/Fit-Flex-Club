import 'package:firebase_auth/firebase_auth.dart';
import 'package:fit_flex_club/src/core/common/services/service_locator.dart';
import 'package:fit_flex_club/src/core/util/sharedpref/shared_prefs_util.dart';
import 'package:fit_flex_club/src/features/chat/domain/entities/chat_entity.dart';
import 'package:fit_flex_club/src/features/chat/presentation/cubit/startchat/startchat_cubit.dart';
import 'package:fit_flex_club/src/features/chat/presentation/cubit/watchchatstream/watchchatstream_cubit.dart';
import 'package:fit_flex_club/src/features/chat/presentation/pages/fit_flex_client_chat_window_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class FitFlexClientChatTab extends StatelessWidget {
  static const route = '/chat-tab';
  const FitFlexClientChatTab({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<WatchChatStreamCubit, WatchChatStreamState>(
      listener: (context, state) {},
      builder: (context, state) {
        if (state is WatchChatStreamComplete) {
          final currentUserId = getIt<FirebaseAuth>().currentUser?.uid;

          final chats = state.chats
              .where(
                (chat) => chat.members.any(
                  (member) => member['userId'] == currentUserId,
                ),
              )
              .toList();

          ChatEntity? chat;

          if (chats.isNotEmpty) {
            chat = chats[0];
            return FitFlexClientChatWindowPage(
              key: ValueKey(chat.id),
              chat: chat,
            );
          } else {
            // No chat found, we should create one or show an empty state.
            // But let's create one or show a button to start chat.
            final clientId =
                currentUserId ?? getIt<SharedPrefsUtil>().getAuthUid();
            final clientName = getIt<SharedPrefsUtil>().getUserName();
            final trainerId = getIt<SharedPrefsUtil>().getTrainerId();

            final newChat = ChatEntity(
              id: '',
              members: [
                {
                  'userId': clientId,
                  'userName': clientName,
                },
                {
                  'userId': trainerId,
                  'userName': "Trainer",
                },
              ],
              lastMessage: 'No messages yet..',
              lastSender: clientId ?? '',
              lastTimestamp: DateTime.now(),
              unreadCount: {
                clientId ?? 'N/A': 0,
                trainerId ?? "N/A": 0
              },
            );
            
            return FitFlexClientChatWindowPage(
              key: const ValueKey('new_chat'),
              chat: newChat,
            );
          }
        }
        return const Scaffold(
          body: Center(
            child: CupertinoActivityIndicator(),
          ),
        );
      },
    );
  }
}
