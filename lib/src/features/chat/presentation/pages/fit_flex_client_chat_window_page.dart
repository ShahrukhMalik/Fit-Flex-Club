import 'package:fit_flex_club/src/core/common/theme/app_tokens.dart';
// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:ui';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:fit_flex_club/src/core/common/widgets/fit_flex_header.dart';
import 'package:fit_flex_club/src/features/broadcast/presentation/widgets/announcement_image_widget.dart'
    hide Colors;
import 'package:fit_flex_club/src/features/chat/presentation/cubit/updatemessage/updatemessage_cubit.dart';
import 'package:fit_flex_club/src/features/chat/presentation/widgets/audio_manager.dart';
import 'package:fit_flex_club/src/features/chat/presentation/widgets/audio_message_player_widget.dart';
import 'package:fit_flex_club/src/features/chat/presentation/widgets/audio_recording_overlay.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:fit_flex_club/src/core/common/services/service_locator.dart';
import 'package:fit_flex_club/src/core/common/theme/basic_theme.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_textfields.dart';
import 'package:fit_flex_club/src/features/chat/domain/entities/chat_entity.dart';
import 'package:fit_flex_club/src/features/client_management/presentation/pages/fit_flex_client_profile_page.dart';
import 'package:fit_flex_club/src/features/client_profile/presentation/bloc/client_profile_bloc.dart';
import 'package:fit_flex_club/src/features/client_profile/presentation/widgets/trainer_image_widget.dart';
import 'package:fit_flex_club/src/features/chat/domain/entities/message_entity.dart';
import 'package:fit_flex_club/src/features/chat/presentation/cubit/sendmessage/sendmessage_cubit.dart';
import 'package:fit_flex_club/src/features/chat/presentation/cubit/watchmessagesbychatid/watchmessagesbychatid_cubit.dart';

class FitFlexClientChatWindowPage extends StatefulWidget {
  static const route = 'chat_window';
  final ChatEntity? chat;
  const FitFlexClientChatWindowPage({
    super.key,
    this.chat,
  });

  @override
  State<FitFlexClientChatWindowPage> createState() =>
      _FitFlexClientChatWindowPageState();
}

class _FitFlexClientChatWindowPageState
    extends State<FitFlexClientChatWindowPage> {
  final _messageController = TextEditingController();
  final ValueNotifier<bool> showMessageSendIcon = ValueNotifier(false);
  late String? currentUserId;
  ChatEntity? chat;
  bool _isRecording = false;
  @override
  void initState() {
    super.initState();
    chat = widget.chat;
    currentUserId = getIt<FirebaseAuth>().currentUser?.uid;
    if (chat != null) {
      context.read<WatchMessagesbyChatIdCubit>().getMessagesByChatId(chat!.id);
    } else {}

    _messageController.addListener(
      () {
        // Trim so a whitespace-only draft ("   ") keeps the mic icon and does
        // not surface the send button.
        if (_messageController.text.trim().isEmpty) {
          showMessageSendIcon.value = false;
        } else {
          showMessageSendIcon.value = true;
        }
      },
    );
  }

  @override
  void dispose() {
    // Stop any audio message that is still playing when leaving the chat.
    AudioPlayerManager().stopCurrent();
    _messageController.dispose();
    showMessageSendIcon.dispose();
    super.dispose();
  }

  Widget buildMessageContent(
    MessageEntity message,
    bool isCurrentUser,
    String formattedTime,
  ) {
    switch (message.type) {
      case MessageType.text:
        return Container(
          margin: const EdgeInsets.symmetric(vertical: 2),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: isCurrentUser ? FitFlexTokens.peach : FitFlexTokens.ink,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: Radius.circular(isCurrentUser ? 18 : 4),
              bottomRight: Radius.circular(isCurrentUser ? 4 : 18),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: Text(
                  message.messageText,
                  style: TextStyle(
                    color:
                        isCurrentUser ? FitFlexTokens.ink : FitFlexTokens.onInk,
                  ),
                ),
              ),
              SizedBox(width: 6),
              Text(
                formattedTime,
                style: TextStyle(
                  color: isCurrentUser
                      ? FitFlexTokens.ink.withValues(alpha: 0.55)
                      : FitFlexTokens.onInkMuted,
                  fontSize: 9,
                ),
              )
            ],
          ),
        );

      case MessageType.image:
        return AnnouncementImageWidget(
          mediaBytes: message.mediaBytes,
          mediaUrl: message.mediaUrl,
        );

      case MessageType.audio:
        return AudioMessagePlayerWidget(
          key: ValueKey(message.id),
          mediaBytes: message.mediaBytes,
          mediaUrl: message.mediaUrl,
          timestamp: formattedTime,
          isCurrentUser: isCurrentUser,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onHorizontalDragUpdate: (details) {
        // if (details.primaryDelta != null && details.primaryDelta! > 15) {
        //   context.go(FitFlexClientProfilePage.route);
        // }
      },
      child: PopScope(
        canPop: true,
        onPopInvokedWithResult: (didPop, result) {
          print(didPop);
        },
        child: Container(
          decoration: const BoxDecoration(
            image: DecorationImage(
              image: AssetImage('assets/images/chat_bg_fit_flex_club.png'),
              fit: BoxFit.cover,
            ),
          ),
          child: Scaffold(
            backgroundColor: Colors.transparent,
            body:
                // BlocConsumer<GetChatCubit, GetChatState>(
                //   listener: (context, state) {
                //     // if (state is GetChatComplete) {
                //     //   final chat = state.chat;
                //     //   final id = chat?.id;
                //     //   if (id != null) {
                //     //     context
                //     //         .read<WatchMessagesbyChatIdCubit>()
                //     //         .getMessagesByChatId(id);
                //     //   }
                //     // }
                //   },
                //   builder: (context, state) {
                //     if (state is GetChatError) {
                //       // return ErrorOutput(message: state.message);
                //     }
                //     if (state is GetChatComplete) {
                //       final chat = state.chat;
                //       if (chat != null) {
                //         return

                Column(
              children: [
                BlocBuilder<ClientProfileBloc, ClientProfileState>(
                  builder: (context, state) {
                    final trainer =
                        state is GetProfileComplete ? state.entity : null;
                    // void goBack() => context.canPop()
                    //     ? context.pop()
                    //     : context.go(FitFlexClientProfilePage.route);
                    return FitFlexHeader(
                      title: (trainer?.trainerName?.trim().isNotEmpty ?? false)
                          ? trainer!.trainerName!
                          : 'Coach',
                      subtitle: 'Your Coach',
                      showBack: false,
                      leading: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        // onTap: goBack,
                        child: ClipOval(
                          child: SizedBox(
                            width: 40,
                            height: 40,
                            child: TrainerImageWidget(
                              mediaUrl: trainer?.trainerImageUrl,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
                Expanded(
                  child: Stack(
                    children: [
                      ///
                      if (chat != null) ...[
                        Positioned.fill(
                          bottom: 76,
                          child: BlocConsumer<WatchMessagesbyChatIdCubit,
                              WatchMessagesbyChatIdState>(
                            listener: (context, state) {
                              if (state is WatchMessagesbyChatIdComplete) {
                                final messages = state.messages;
                                final unReadMessages = messages.where(
                                  (message) {
                                    if (!(message.readBy
                                        .contains(currentUserId))) {
                                      return true;
                                    } else {
                                      return false;
                                    }
                                  },
                                ).toList();

                                context
                                    .read<UpdateMessageCubit>()
                                    .updateMessageStatus(
                                      unReadMessages: unReadMessages,
                                      chat: chat!,
                                    );
                              }
                            },
                            builder: (context, state) {
                              if (state is WatchMessagesbyChatIdLoading) {
                                return Center(
                                    child: CircularProgressIndicator());
                              }

                              if (state is WatchMessagesbyChatIdComplete) {
                                if (widget.chat != null) {
                                  final messages = state.messages
                                      .reversed; // Make sure this is a List<MessageEntity>

                                  if (messages.isNotEmpty) {
                                    final List<dynamic> groupedItems = [];
                                    String? lastDate;

                                    for (var msg in messages) {
                                      final msgDate = DateFormat('yyyyMMdd')
                                          .format(msg.timestamp);

                                      if (lastDate != msgDate) {
                                        groupedItems.add(
                                            '__DATE__${msg.timestamp.toIso8601String()}');
                                        lastDate = msgDate;
                                      }

                                      groupedItems.add(msg);
                                    }

                                    // Reverse the list AFTER building, to match reverse: true
                                    final reversedItems =
                                        groupedItems.reversed.toList();

                                    return ListView.builder(
                                      reverse: true,
                                      itemCount: reversedItems.length,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 16, vertical: 8),
                                      itemBuilder: (context, index) {
                                        final item = reversedItems[index];
                                        if (item is String &&
                                            item.startsWith('__DATE__')) {
                                          final date = DateTime.parse(item
                                              .replaceFirst('__DATE__', ''));
                                          final now = DateTime.now();

                                          final isToday = DateFormat('yyyyMMdd')
                                                  .format(date) ==
                                              DateFormat('yyyyMMdd')
                                                  .format(now);
                                          final isYesterday =
                                              DateFormat('yyyyMMdd')
                                                      .format(date) ==
                                                  DateFormat('yyyyMMdd').format(
                                                      now.subtract(
                                                          Duration(days: 1)));

                                          String formattedDate =
                                              DateFormat('dd/MM/yyyy')
                                                  .format(date);
                                          if (isToday) {
                                            formattedDate = 'Today';
                                          } else if (isYesterday) {
                                            formattedDate = 'Yesterday';
                                          }

                                          return Padding(
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 10),
                                            child: Center(
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        vertical: 4,
                                                        horizontal: 12),
                                                decoration: BoxDecoration(
                                                  color: FitFlexTokens.ink
                                                      .withValues(alpha: 0.3),
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                                child: Text(
                                                  formattedDate,
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    color: FitFlexTokens.peach,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          );
                                        }

                                        // Message bubble rendering
                                        final message = item as MessageEntity;
                                        final isCurrentUser =
                                            message.senderId == currentUserId;
                                        final formattedTime = DateFormat.Hm()
                                            .format(message.timestamp);

                                        return Align(
                                            alignment: isCurrentUser
                                                ? Alignment.centerRight
                                                : Alignment.centerLeft,
                                            child: buildMessageContent(message,
                                                isCurrentUser, formattedTime)
                                            // Container(
                                            //   margin: const EdgeInsets.symmetric(
                                            //       vertical: 1.5),
                                            //   padding: const EdgeInsets.symmetric(
                                            //       horizontal: 10, vertical: 5),
                                            //   decoration: BoxDecoration(
                                            //     color: isCurrentUser
                                            //         ? FitFlexTokens.peach
                                            //             .withOpacity(0.8)
                                            //         : FitFlexTokens.ink
                                            //             .withOpacity(0.7),
                                            //     borderRadius: BorderRadius.circular(8),
                                            //   ),
                                            //   child: Row(
                                            //     mainAxisSize: MainAxisSize.min,
                                            //     children: [
                                            //       Flexible(
                                            //         child: Text(
                                            //           message.messageText,
                                            //           style: TextStyle(
                                            //             color: isCurrentUser
                                            //                 ? FitFlexTokens.ink
                                            //                 : globalColorScheme
                                            //                     .onSecondary,
                                            //           ),
                                            //         ),
                                            //       ),
                                            //       SizedBox(width: 6),
                                            //       Align(
                                            //         alignment: Alignment.bottomCenter,
                                            //         child: Text(
                                            //           formattedTime,
                                            //           style: TextStyle(
                                            //             color: isCurrentUser
                                            //                 ? globalColorScheme
                                            //                     .onPrimaryContainer
                                            //                     .withOpacity(0.8)
                                            //                 : FitFlexTokens.surface
                                            //                     .withOpacity(0.7),
                                            //             fontSize: 9,
                                            //           ),
                                            //         ),
                                            //       )
                                            //     ],
                                            //   ),
                                            // ),
                                            );
                                      },
                                    );
                                  } else {
                                    return Center(
                                        child: Text('No messages yet..'));
                                  }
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
                                            color: Colors.white
                                                .withValues(alpha: 0.8),
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: const Text(
                                            'Chat is not yet initiated from trainer...',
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

                              // Initial state: messages are still being
                              // fetched, so show a loading indicator rather
                              // than an empty/"No messages" state.
                              return Center(
                                  child: CircularProgressIndicator());
                            },
                          ),
                        ),

                        ///
                        Positioned(
                          bottom: 12,
                          left: 20,
                          right: 70,
                          child: Row(
                            spacing: 0,
                            children: [
                              Expanded(
                                child: AppTextFields.prefixSuffixTextField(
                                  usePadding: true,
                                  onFieldSubmitted: (message) {
                                    final trimmed = message.trim();
                                    if (trimmed.isNotEmpty) {
                                      context
                                          .read<SendMessageCubit>()
                                          .sendMessage(
                                            message: MessageEntity(
                                              id: '',
                                              chatId: chat!.id,
                                              senderId: currentUserId ?? '',
                                              messageText: trimmed,
                                              timestamp: DateTime.now(),
                                              type: MessageType.text,
                                              sentTo: [],
                                              deliveredTo: [],
                                              readBy: [],
                                            ),
                                            chat: chat!,
                                          );
                                    }
                                    _messageController.clear();
                                  },
                                  controller: _messageController,
                                  filledColor:
                                      FitFlexTokens.ink.withValues(alpha: 1),
                                  style: TextStyle(
                                    color: FitFlexTokens.peach,
                                  ),
                                ),
                              ),
                              // DragExpandMic()
                              // IconButton(
                              //   style: IconButton.styleFrom(
                              //       backgroundColor:
                              //           FitFlexTokens.peach.withOpacity(0.3)),
                              //   icon: Icon(
                              //     Icons.send_sharp,
                              //     color: FitFlexTokens.ink,
                              //   ),
                              //   onPressed: () {
                              //     if (_messageController.text.isNotEmpty) {
                              //       context.read<SendMessageCubit>().sendMessage(
                              //             message: MessageEntity(
                              //               id: '',
                              //               chatId: chat!.id,
                              //               senderId: '',
                              //               messageText: _messageController.text.trim(),
                              //               timestamp: DateTime.now(),
                              //               type: MessageType.text,
                              //               sentTo: [],
                              //               deliveredTo: [],
                              //               readBy: [],
                              //             ),
                              //             chat: chat!,
                              //           );
                              //     }
                              //     _messageController.clear();
                              //   },
                              // ),
                            ],
                          ),
                        ),
                        Positioned(
                          bottom: 12,
                          right: 10,
                          child: ValueListenableBuilder(
                            valueListenable: showMessageSendIcon,
                            builder: (context, showMessageIcon, _) {
                              if (showMessageIcon) {
                                return InkWell(
                                  onTap: () {
                                    if (_messageController.text
                                        .trim()
                                        .isNotEmpty) {
                                      context
                                          .read<SendMessageCubit>()
                                          .sendMessage(
                                            message: MessageEntity(
                                              id: '',
                                              chatId: chat!.id,
                                              senderId: '',
                                              messageText: _messageController
                                                  .text
                                                  .trim(),
                                              timestamp: DateTime.now(),
                                              type: MessageType.text,
                                              sentTo: [],
                                              deliveredTo: [],
                                              readBy: [],
                                            ),
                                            chat: chat!,
                                          );
                                    }
                                    _messageController.clear();
                                  },
                                  child: Container(
                                    padding: EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: FitFlexTokens.ink,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.send_sharp,
                                      size: 30,
                                      color: Colors.white,
                                    ),
                                  ),
                                );
                              } else {
                                return GestureDetector(
                                  onTap: () =>
                                      setState(() => _isRecording = true),
                                  child: Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: FitFlexTokens.ink,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.mic,
                                      size: 28,
                                      color: Colors.white,
                                    ),
                                  ),
                                );
                              }
                            },
                          ),
                        ),
                        // Recording overlay
                        if (_isRecording)
                          Positioned.fill(
                            child: AudioRecordingOverlay(
                              onClose: () =>
                                  setState(() => _isRecording = false),
                              onSend: (audioBytes) {
                                context.read<SendMessageCubit>().sendMessage(
                                      message: MessageEntity(
                                        id: '',
                                        chatId: chat!.id,
                                        senderId: '',
                                        messageText: '',
                                        timestamp: DateTime.now(),
                                        type: MessageType.audio,
                                        mediaBytes: audioBytes,
                                        sentTo: [],
                                        deliveredTo: [],
                                        readBy: [],
                                      ),
                                      chat: chat!,
                                    );
                              },
                            ),
                          ),
                      ] else
                        Positioned.fill(
                          child: BackdropFilter(
                            filter: ImageFilter.blur(
                              sigmaX: 6.0,
                              sigmaY: 6.0,
                            ),
                            child: Center(
                              child: Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.8),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Text(
                                  'Chat is not yet initiated from trainer...',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                          ),
                        )
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
