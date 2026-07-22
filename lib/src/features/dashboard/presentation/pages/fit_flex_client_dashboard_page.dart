import 'package:fit_flex_club/src/core/common/theme/app_tokens.dart';
// import 'dart:ui';

// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:fit_flex_club/src/core/common/services/fcm_service.dart';
// import 'package:fit_flex_club/src/core/common/services/local_notification_service.dart';
// import 'package:fit_flex_club/src/core/common/services/service_locator.dart';
// import 'package:fit_flex_club/src/core/common/widgets/platform_dialog.dart';
// import 'package:fit_flex_club/src/core/util/network/network_info.dart';
// import 'package:fit_flex_club/src/core/util/sharedpref/shared_prefs_util.dart';
// import 'package:fit_flex_club/src/features/chat/domain/entities/chat_entity.dart';
// import 'package:fit_flex_club/src/features/chat/presentation/cubit/startchat/startchat_cubit.dart';
// import 'package:fit_flex_club/src/features/chat/presentation/cubit/watchchatstream/watchchatstream_cubit.dart';
// import 'package:fit_flex_club/src/features/chat/presentation/pages/fit_flex_client_chat_window_page.dart';
// import 'package:fit_flex_club/src/features/client_management/presentation/pages/fit_flex_client_profile_page.dart';
// import 'package:fit_flex_club/src/features/workout_history/presentation/bloc/workout_history_bloc.dart';
// import 'package:fit_flex_club/src/features/workout_management/presentation/bloc/workout_management_bloc.dart';
// import 'package:flutter/cupertino.dart';
// import 'package:flutter/material.dart';
// import 'package:go_router/go_router.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
// // ... other imports remain the same

// class FitFlexClientDashboardPage extends StatefulWidget {
//   final StatefulNavigationShell navigationShell;
//   final bool showBottomNavBar;
//   final bool showFloatingAction;
//   final bool showBlurEffectBottomNavbar;

//   const FitFlexClientDashboardPage({
//     super.key,
//     required this.navigationShell,
//     this.showBottomNavBar = false,
//     this.showFloatingAction = false,
//     this.showBlurEffectBottomNavbar = true,
//   });

//   @override
//   State<FitFlexClientDashboardPage> createState() =>
//       _FitFlexClientDashboardPageState();
// }

// class _FitFlexClientDashboardPageState
//     extends State<FitFlexClientDashboardPage> {
//   final ValueNotifier<int> selectedIndex = ValueNotifier<int>(0);

//   @override
//   void initState() {
//     super.initState();
//     final savedContext = context;
//     getIt<NetworkInfo>().isConnected?.then(
//       (isConnected) async {
//         if (isConnected) {
//           LocalNotificationService.initialize(context).then(
//             (value) async {
//               await FCMService.initializeFCM();
//             },
//           );
//         }
//       },
//     );
//     selectedIndex.value = widget.navigationShell.currentIndex;
//     context.read<WatchChatStreamCubit>().getChats();
//   }

//   Widget _buildBottomNavOverlay(
//     BuildContext context,
//     double width,
//   ) {
//     return Container(
//       margin: EdgeInsets.symmetric(horizontal: 75, vertical: 10),
//       padding: EdgeInsets.all(5),
//       decoration: BoxDecoration(
//         color: FitFlexTokens.ink,
//         borderRadius: BorderRadius.circular(100),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.2),
//             spreadRadius: 2,
//             blurRadius: 10,
//             offset: Offset(0, 3),
//           ),
//         ],
//       ),
//       child: Stack(
//         alignment: Alignment.center,
//         children: [
//           ValueListenableBuilder<int>(
//             valueListenable: selectedIndex,
//             builder: (context, currentIndex, _) {
//               return AnimatedPositioned(
//                 duration: Duration(milliseconds: 300),
//                 curve: Curves.easeInOut,
//                 left: currentIndex * (width * 0.2),
//                 child: Container(
//                   width: 50,
//                   height: 50,
//                   decoration: BoxDecoration(
//                     color: FitFlexTokens.surface.withOpacity(0.2),
//                     shape: BoxShape.circle,
//                   ),
//                 ),
//               );
//             },
//           ),
//           Row(
//             mainAxisAlignment: MainAxisAlignment.spaceBetween,
//             mainAxisSize: MainAxisSize.max,
//             children: [
//               _buildIcon(
//                 0,
//                 Icons.person,
//                 selectedIndex,
//                 widget.navigationShell,
//               ),
//               _buildIcon(
//                 1,
//                 Icons.history_rounded,
//                 selectedIndex,
//                 widget.navigationShell,
//               ),
//               _buildIcon(
//                 2,
//                 Icons.campaign_rounded,
//                 selectedIndex,
//                 widget.navigationShell,
//               ),
//             ],
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildIcon(
//     int index,
//     IconData icon,
//     ValueNotifier<int> valueNotifier,
//     StatefulNavigationShell navigationShell,
//   ) {
//     return GestureDetector(
//       onTap: () {
//         valueNotifier.value = index;
//         navigationShell.goBranch(
//           index,
//           initialLocation: index == navigationShell.currentIndex,
//         );
//         if (index == 0) {
//           context.read<WorkoutManagementBloc>().add(
//                 GetWorkoutPlansForClientEvent(
//                   clientId: getIt<FirebaseAuth>().currentUser!.uid,
//                 ),
//               );
//         }
//         if (index == 1) {
//           context.read<WorkoutHistoryBloc>().add(
//                 GetWorkoutHistoryEvent(
//                   cliendId: getIt<FirebaseAuth>().currentUser?.uid,
//                 ),
//               );
//         }
//       },
//       child: ValueListenableBuilder<int>(
//         valueListenable: valueNotifier,
//         builder: (context, currentIndex, _) {
//           bool isSelected = currentIndex == index;
//           return Material(
//             color: Colors.transparent,
//             shape: const CircleBorder(),
//             child: InkWell(
//               borderRadius: BorderRadius.circular(50),
//               splashColor: FitFlexTokens.redDeep.withOpacity(0.4),
//               highlightColor:
//                   FitFlexTokens.surface.withOpacity(0.2),
//               child: AnimatedContainer(
//                 duration: Duration(milliseconds: 300),
//                 curve: Curves.easeInOut,
//                 decoration: isSelected
//                     ? BoxDecoration(
//                         color: FitFlexTokens.surface,
//                         shape: BoxShape.circle,
//                       )
//                     : null,
//                 padding: EdgeInsets.all(15),
//                 child: Icon(
//                   icon,
//                   color: isSelected
//                       ? FitFlexTokens.redDeep
//                       : FitFlexTokens.surface,
//                   size: isSelected ? 28 : 24,
//                 ),
//               ),
//             ),
//           );
//         },
//       ),
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     final double width = MediaQuery.of(context).size.width;
//     final double height = MediaQuery.of(context).size.height;

//     return SafeArea(
//       top: false,
//       child: Scaffold(
//         resizeToAvoidBottomInset: true,
//         backgroundColor: Colors.transparent,
//         floatingActionButton: !widget.showFloatingAction
//             ? null
//             : FloatingActionButton(
//                 onPressed: () {},
//                 child: BlocConsumer<WatchChatStreamCubit, WatchChatStreamState>(
//                   listener: (context, state) {},
//                   builder: (context, state) {
//                     // if (state is SubjectFailed) {
//                     //   return ErrorOutput(message: state.message);
//                     // }
//                     if (state is WatchChatStreamComplete) {
//                       final currentUserId =
//                           getIt<FirebaseAuth>().currentUser?.uid;

//                       final chats = state.chats
//                           .where(
//                             (chat) => chat.members.any(
//                               (member) => member['userId'] == currentUserId,
//                             ),
//                           )
//                           .toList();
//                       String unreadCount = '';
//                       ChatEntity? chat;

//                       if (chats.isNotEmpty) {
//                         chat = chats[0];
//                         unreadCount = (chat.unreadCount[getIt<FirebaseAuth>()
//                                         .currentUser
//                                         ?.uid] ??
//                                     0) >
//                                 0
//                             ? (chat.unreadCount[getIt<FirebaseAuth>()
//                                         .currentUser
//                                         ?.uid] ??
//                                     0)
//                                 .toString()
//                             : '';
//                       }
//                       return Stack(
//                         children: [
//                           BlocListener<StartChatCubit, StartChatState>(
//                             listener: (context, state) {
//                               if (state is StartChatLoading) {
//                                 PlatformDialog.showLoadingDialog(
//                                     context: context,
//                                     message: "Initiating Chat...");
//                               }

//                               if (state is StartChatComplete) {
//                                 context.pop();
//                                 context.push(
//                                   '${FitFlexClientProfilePage.route}/${FitFlexClientChatWindowPage.route}',
//                                   extra: {
//                                     'chat': chat,
//                                   },
//                                 );
//                               }
//                             },
//                             child: IconButton(
//                               onPressed: () {
//                                 if (chat != null) {
//                                   context.push(
//                                     '${FitFlexClientProfilePage.route}/${FitFlexClientChatWindowPage.route}',
//                                     extra: {
//                                       'chat': chat,
//                                     },
//                                   );
//                                 } else {
//                                   final clientId = currentUserId ??
//                                       getIt<SharedPrefsUtil>().getAuthUid();
//                                   final clientName =
//                                       getIt<SharedPrefsUtil>().getUserName();
//                                   final trainerId =
//                                       getIt<SharedPrefsUtil>().getTrainerId();

//                                   final chat = ChatEntity(
//                                     id: '',
//                                     members: [
//                                       {
//                                         'userId': clientId,
//                                         'userName': clientName,
//                                       },
//                                       {
//                                         'userId': trainerId,
//                                         'userName': "Trainer",
//                                       },
//                                     ],
//                                     lastMessage: 'No messages yet..',
//                                     lastSender: clientId ?? '',
//                                     lastTimestamp: DateTime.now(),
//                                     unreadCount: {
//                                       clientId ?? 'N/A': 0,
//                                       trainerId ?? "N/A": 0
//                                     },
//                                   );
//                                   context
//                                       .read<StartChatCubit>()
//                                       .startChat(chat);
//                                 }
//                               },
//                               icon: Icon(Icons.chat_bubble),
//                             ),
//                           ),
//                           if (unreadCount.isNotEmpty)
//                             Positioned(
//                               right: 0,
//                               top: 0,
//                               child: CircleAvatar(
//                                 backgroundColor:
//                                     FitFlexTokens.coralDeep,
//                                 minRadius: 12,
//                                 child: Center(
//                                   child: Text(
//                                     unreadCount,
//                                     style: TextStyle(
//                                       color: Colors.white,
//                                     ),
//                                   ),
//                                 ),
//                               ),
//                             )
//                         ],
//                       );
//                     }
//                     return CupertinoActivityIndicator();
//                   },
//                 ),
//               ),
//         body: Stack(
//           children: [
//             // Background (can be your main content or image)
//             Positioned.fill(
//               child: widget.navigationShell,
//             ),

//             // Glass overlay
//             if (widget.showBottomNavBar)
//               if (widget.showBlurEffectBottomNavbar)
//                 Positioned(
//                   bottom: 0, // or wherever you want
//                   left: 0,
//                   right: 0,
//                   child: ClipRRect(
//                     borderRadius: BorderRadius.only(
//                       topLeft: Radius.circular(20),
//                       topRight: Radius.circular(20),
//                     ), // Optional
//                     child: BackdropFilter(
//                       filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
//                       child: Container(
//                         padding: EdgeInsets.all(12),
//                         decoration: BoxDecoration(
//                           color: Colors.white
//                               .withOpacity(0.15), // Semi-transparent
//                           borderRadius: BorderRadius.only(
//                             topLeft: Radius.circular(20),
//                             topRight: Radius.circular(20),
//                           ),
//                           border: Border.all(
//                             color: Colors.white.withOpacity(0.2),
//                           ),
//                         ),
//                         child: _buildBottomNavOverlay(context, width),
//                       ),
//                     ),
//                   ),
//                 )
//               else
//                 Positioned(
//                   bottom: 0, // or wherever you want
//                   left: 0,
//                   right: 0,
//                   child: _buildBottomNavOverlay(context, width),
//                 ),
//           ],
//         )
//         // Column(
//         //   children: [
//         //     // Main content
//         //     Expanded(child: widget.navigationShell),
//         //     // Bottom navigation overlay
//         //     if (widget.showBottomNavBar)
//         //       ClipRRect(
//         //         // borderRadius: BorderRadius.circular(20), // Optional
//         //         child: BackdropFilter(
//         //           filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
//         //           child: Container(
//         //             padding: EdgeInsets.all(12),
//         //             decoration: BoxDecoration(
//         //               color: FitFlexTokens.peach.withOpacity(0.15), // Semi-transparent
//         //               // borderRadius: BorderRadius.circular(20),
//         //               border: Border.all(
//         //                 color: Colors.white.withOpacity(0.2),
//         //               ),
//         //             ),
//         //             child: _buildBottomNavOverlay(context, width),
//         //           ),
//         //         ),
//         //       )
//         //   ],
//         // )
//         ,
//       ),
//     );
//   }
// }

import 'dart:ui';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:fit_flex_club/src/core/common/services/service_locator.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_dialog.dart';
import 'package:fit_flex_club/src/core/util/sharedpref/shared_prefs_util.dart';
import 'package:fit_flex_club/src/features/chat/domain/entities/chat_entity.dart';
import 'package:fit_flex_club/src/features/chat/presentation/cubit/startchat/startchat_cubit.dart';
import 'package:fit_flex_club/src/features/chat/presentation/cubit/watchchatstream/watchchatstream_cubit.dart';
import 'package:fit_flex_club/src/features/chat/presentation/pages/fit_flex_client_chat_window_page.dart';
import 'package:fit_flex_club/src/features/client_management/presentation/pages/fit_flex_client_profile_page.dart';
import 'package:fit_flex_club/src/features/workout_history/presentation/bloc/workout_history_bloc.dart';
import 'package:fit_flex_club/src/features/workout_management/presentation/bloc/workout_management_bloc.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class FitFlexClientDashboardPage extends StatefulWidget {
  final StatefulNavigationShell navigationShell;
  final bool showBottomNavBar;
  final bool showFloatingAction;
  final bool showBlurEffectBottomNavbar;

  const FitFlexClientDashboardPage({
    super.key,
    required this.navigationShell,
    this.showBottomNavBar = false,
    this.showFloatingAction = false,
    this.showBlurEffectBottomNavbar = true,
  });

  @override
  State<FitFlexClientDashboardPage> createState() =>
      _FitFlexClientDashboardPageState();
}

class _FitFlexClientDashboardPageState
    extends State<FitFlexClientDashboardPage> {
  final ValueNotifier<int> selectedIndex = ValueNotifier<int>(0);

  @override
  void initState() {
    super.initState();
    selectedIndex.value = widget.navigationShell.currentIndex;
    context.read<WatchChatStreamCubit>().getChats();
  }

  void _onTabTap(int index) {
    selectedIndex.value = index;
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
    if (index == 0) {
      context.read<WorkoutManagementBloc>().add(
            GetWorkoutPlansForClientEvent(
              clientId: getIt<FirebaseAuth>().currentUser!.uid,
            ),
          );
    }
    if (index == 1) {
      context.read<WorkoutHistoryBloc>().add(
            GetWorkoutHistoryEvent(
              cliendId: getIt<FirebaseAuth>().currentUser?.uid,
            ),
          );
    }
  }

  Widget _buildBottomNav(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF33374A), FitFlexTokens.ink],
        ),
        // borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        border: Border(
          top: BorderSide(color: FitFlexTokens.onInk.withValues(alpha: 0.06)),
        ),
        boxShadow: [
          BoxShadow(
            color: FitFlexTokens.ink.withValues(alpha: 0.18),
            blurRadius: 20,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _navItem(0, Icons.home_rounded, 'Home'),
          _navItem(1, Icons.history_rounded, 'History'),
          _navItem(2, Icons.campaign_rounded, 'Updates'),
        ],
      ),
    );
  }

  Widget _navItem(int index, IconData icon, String label) {
    return ValueListenableBuilder<int>(
      valueListenable: selectedIndex,
      builder: (context, current, _) {
        final selected = current == index;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _onTabTap(index),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            padding: EdgeInsets.symmetric(
              horizontal: selected ? 18 : 20,
              vertical: 10,
            ),
            decoration: BoxDecoration(
              color: selected ? FitFlexTokens.peach : Colors.transparent,
              borderRadius: BorderRadius.circular(22),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: FitFlexTokens.peach.withValues(alpha: 0.28),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 23,
                  color:
                      selected ? FitFlexTokens.ink : FitFlexTokens.onInkMuted,
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  child: selected
                      ? Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: Text(
                            label,
                            style: const TextStyle(
                              color: FitFlexTokens.ink,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Scaffold(
        backgroundColor: FitFlexTokens.surface,
        bottomNavigationBar:
            widget.showBottomNavBar ? _buildBottomNav(context) : null,
        floatingActionButton: !widget.showFloatingAction
            ? null
            : FloatingActionButton(
                onPressed: () {},
                child: BlocConsumer<WatchChatStreamCubit, WatchChatStreamState>(
                  listener: (context, state) {},
                  builder: (context, state) {
                    // if (state is SubjectFailed) {
                    //   return ErrorOutput(message: state.message);
                    // }
                    if (state is WatchChatStreamComplete) {
                      final currentUserId =
                          getIt<FirebaseAuth>().currentUser?.uid;

                      final chats = state.chats
                          .where(
                            (chat) => chat.members.any(
                              (member) => member['userId'] == currentUserId,
                            ),
                          )
                          .toList();
                      String unreadCount = '';
                      ChatEntity? chat;

                      if (chats.isNotEmpty) {
                        chat = chats[0];
                        unreadCount = (chat.unreadCount[getIt<FirebaseAuth>()
                                        .currentUser
                                        ?.uid] ??
                                    0) >
                                0
                            ? (chat.unreadCount[getIt<FirebaseAuth>()
                                        .currentUser
                                        ?.uid] ??
                                    0)
                                .toString()
                            : '';
                      }
                      return Stack(
                        children: [
                          BlocListener<StartChatCubit, StartChatState>(
                            listener: (context, state) {
                              if (state is StartChatLoading) {
                                PlatformDialog.showLoadingDialog(
                                  context: context,
                                  message: "Initiating Chat...",
                                );
                              }

                              if (state is StartChatComplete) {
                                context.pop();
                                context.push(
                                  '${FitFlexClientProfilePage.route}/${FitFlexClientChatWindowPage.route}',
                                  extra: {
                                    'chat': chat,
                                  },
                                );
                              }

                              if (state is StartChatError) {
                                context.pop(); // Dismiss loading dialog
                                PlatformDialog.showAlertDialog(
                                  context: context,
                                  title: "Chat",
                                  message: state.failure.message ??
                                      "Failed to start chat",
                                );
                              }
                            },
                            child: IconButton(
                              onPressed: () {
                                if (chat != null) {
                                  context.push(
                                    '${FitFlexClientProfilePage.route}/${FitFlexClientChatWindowPage.route}',
                                    extra: {
                                      'chat': chat,
                                    },
                                  );
                                } else {
                                  final clientId = currentUserId ??
                                      getIt<SharedPrefsUtil>().getAuthUid();
                                  final clientName =
                                      getIt<SharedPrefsUtil>().getUserName();
                                  final trainerId =
                                      getIt<SharedPrefsUtil>().getTrainerId();

                                  final chat = ChatEntity(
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
                                  context
                                      .read<StartChatCubit>()
                                      .startChat(chat);
                                }
                              },
                              icon: Icon(Icons.chat_bubble),
                            ),
                          ),
                          if (unreadCount.isNotEmpty)
                            Positioned(
                              right: 0,
                              top: 0,
                              child: CircleAvatar(
                                backgroundColor: FitFlexTokens.coralDeep,
                                minRadius: 12,
                                child: Center(
                                  child: Text(
                                    unreadCount,
                                    style: TextStyle(
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            )
                        ],
                      );
                    }
                    return CupertinoActivityIndicator();
                  },
                ),
              ),
        body: widget.navigationShell,
      ),
    );
  }
}
