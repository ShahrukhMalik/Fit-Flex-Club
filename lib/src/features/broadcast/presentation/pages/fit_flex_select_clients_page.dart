import 'package:fit_flex_club/src/core/common/theme/app_tokens.dart';
// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:fit_flex_club/src/features/broadcast/presentation/pages/fit_flex_trainer_hub_page.dart';
import 'package:fit_flex_club/src/features/chat/domain/entities/chat_entity.dart';
import 'package:fit_flex_club/src/features/chat/presentation/pages/fit_flex_chat_window_page.dart';
import 'package:fit_flex_club/src/features/chat/presentation/pages/fit_flex_one_to_one_chat_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:fit_flex_club/src/core/common/theme/basic_theme.dart';
import 'package:fit_flex_club/src/core/common/widgets/platfom_loader.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_appbar.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_textfields.dart';
import 'package:fit_flex_club/src/features/client_profile/domain/entities/client_entity.dart';
import 'package:fit_flex_club/src/features/trainer_profile/presentation/bloc/trainer_profile_bloc.dart';

class FitFlexSelectClientsPage extends StatelessWidget {
  final List<ClientEntity?>? selectedClients;
  final List<ChatEntity>? currentChats;
  final bool forChat;
  static const route = 'select_clients_page';
  const FitFlexSelectClientsPage({
    super.key,
    required this.selectedClients,
    this.currentChats,
    this.forChat = false,
  });

  @override
  Widget build(BuildContext context) {
    return GymClientsDashboard(
      colorScheme: globalColorScheme,
      selectedClients: selectedClients,
      forChat: forChat,
      currentChats: currentChats,
    );
  }
}

class GymClientsDashboard extends StatefulWidget {
  final ColorScheme colorScheme;
  final List<ClientEntity?>? selectedClients;
  final bool forChat;
  final List<ChatEntity>? currentChats;

  const GymClientsDashboard({
    super.key,
    required this.colorScheme,
    required this.selectedClients,
    this.currentChats,
    this.forChat = false,
  });

  @override
  State<GymClientsDashboard> createState() => _GymClientsDashboardState();
}

class _GymClientsDashboardState extends State<GymClientsDashboard> {
  final ValueNotifier<List<ClientEntity>?> clients = ValueNotifier(null);
  final ValueNotifier<Set<ClientEntity?>> _selectedClients = ValueNotifier({});

  ChatEntity? findChatByUserId(List<ChatEntity> chatList, String userId) {
    try {
      return chatList.firstWhere(
        (chat) => chat.members.any((member) => member['userId'] == userId),
      );
    } catch (e) {
      // If not found, return null
      return null;
    }
  }

  List<ClientEntity> _originalList = [];
  @override
  void initState() {
    super.initState();
    context.read<TrainerProfileBloc>().add(TrainerProfileGetClientsEvent());
    final selectedClients = widget.selectedClients;
    if (selectedClients != null) {
      _selectedClients.value = selectedClients.toSet();
    }
  }

  void _filterClients(String? searchQuery) {
    final existingClients = clients.value;
    if (searchQuery != null && searchQuery.isNotEmpty) {
      // Use a separate filtered list instead of mutating the original.
      final filteredClients = existingClients
          ?.where((client) =>
              client.username != null &&
              client.username!
                  .toLowerCase()
                  .contains(searchQuery.toLowerCase()))
          .toList();

      // Assign the filtered list to clients.value.
      clients.value = filteredClients;
    } else {
      // If searchQuery is null or empty, reset the list to the original value.
      clients.value = _originalList; // Assuming you store the original list.
    }
  }

  @override
  Widget build(BuildContext context) {
    // Sample data with gender added

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        print(didPop);
        if (!didPop && context.canPop()) {
          context.pop(_selectedClients.value.toList());
        }
      },
      child: Scaffold(
        backgroundColor: widget.colorScheme.onTertiary,
        floatingActionButton: widget.forChat
            ? null
            : FloatingActionButton(
                onPressed: () => context.pop(_selectedClients.value.toList()),
                child: Icon(Icons.add_circle_outline),
              ),
        appBar: PlatformAppbar.basicAppBar(
          automaticallyImplyLeading: true,
          backgroundColor: FitFlexTokens.ink,
          title: ValueListenableBuilder(
            valueListenable: _selectedClients,
            builder: (context, selectedIndex, _) {
              final count = selectedIndex.length;
              if (count > 0) {
                return Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    count.toString(),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFFFCD7C),
                      fontSize: 20,
                    ),
                  ),
                );
              } else {
                return Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    "Select Clients",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFFFCD7C),
                      fontSize: 20,
                    ),
                  ),
                );
              }
            },
          ),
          context: context,
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Search Bar
                    Padding(
                      padding:
                          const EdgeInsets.only(left: 10, right: 10, top: 10),
                      child: AppTextFields.searchTextField(
                        onChanged: (value) => _filterClients(value),
                      ),
                    ),

                    // Clients List
                    BlocBuilder<TrainerProfileBloc, TrainerProfileState>(
                      builder: (context, state) {
                        if (state is TrainerProfileLoading) {
                          return Expanded(
                            child: SingleChildScrollView(
                              child: Column(
                                children: List.generate(
                                  6,
                                  (index) => Padding(
                                    padding: const EdgeInsets.all(10),
                                    child: PlatformLoader().buildLoader(
                                      type: LoaderType.shimmer,
                                      height: 100,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }
                        if (state is TrainerProfileComplete) {
                          _originalList = state.entities
                              .where(
                                (element) => element.fcmToken != null,
                              )
                              .toList();
                          clients.value = _originalList;
                          print(
                            "Complete state received at UI: "
                            '${DateTime.now().millisecondsSinceEpoch}',
                          );
                          return Expanded(
                            child: ValueListenableBuilder(
                                valueListenable: clients,
                                builder: (context, clients, _) {
                                  print(
                                    "UI being rebuilt: "
                                    '${DateTime.now().millisecondsSinceEpoch}',
                                  );
                                  if (clients?.isEmpty ?? false) {
                                    return Center(
                                      child: Text(
                                        "No Clients Found Eligible to receive a notification.",
                                      ),
                                    );
                                  }
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 10),
                                    child: ListView.builder(
                                      itemCount: clients?.length,
                                      itemBuilder: (context, index) {
                                        final client = clients?[index];
                                        return ValueListenableBuilder(
                                            valueListenable: _selectedClients,
                                            builder:
                                                (context, selectedClients, _) {
                                              return InkWell(
                                                onLongPress: widget.forChat
                                                    ? null
                                                    : () {
                                                        if (selectedClients
                                                            .contains(client)) {
                                                          return;
                                                        } else {
                                                          selectedClients
                                                              .add(client);
                                                          _selectedClients
                                                                  .value =
                                                              selectedClients
                                                                  .map(
                                                                    (e) => e,
                                                                  )
                                                                  .toSet();
                                                        }
                                                      },
                                                onTap: () {
                                                  // Optional: reset long-press if tapped again
                                                  if (widget.forChat) {
                                                    final chat =
                                                        findChatByUserId(
                                                      widget.currentChats!,
                                                      client!.id!,
                                                    );
                                                    if (chat == null) {
                                                      context.pop(client);
                                                    } else {
                                                      context.go(
                                                        '${FitFlexTrainerHubPage.route}/${FitFlexOneToOneChatPage.route}/${FitFlexChatWindowPage.route}',
                                                        extra: {
                                                          'chat': chat,
                                                        },
                                                      );
                                                    }
                                                  } else {
                                                    if (selectedClients
                                                        .contains(client)) {
                                                      selectedClients
                                                          .remove(client);
                                                      _selectedClients.value =
                                                          selectedClients
                                                              .map(
                                                                (e) => e,
                                                              )
                                                              .toSet();
                                                    }
                                                  }
                                                },
                                                child: AnimatedContainer(
                                                  // width: double.maxFinite,
                                                  duration: const Duration(
                                                    milliseconds: 300,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: selectedClients
                                                            .contains(client)
                                                        ? widget.colorScheme
                                                            .secondary
                                                            .withValues(
                                                                alpha: 0.2)
                                                        : Colors.transparent,
                                                  ),
                                                  child: Card(
                                                    elevation: 0,
                                                    margin:
                                                        const EdgeInsets.only(
                                                      bottom: 12,
                                                      left: 12,
                                                      right: 12,
                                                    ),
                                                    color: selectedClients
                                                            .contains(client)
                                                        ? widget
                                                            .colorScheme.primary
                                                        : widget.colorScheme
                                                            .surfaceContainerHighest,
                                                    shape:
                                                        RoundedRectangleBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              10),
                                                      side: BorderSide(
                                                        color: widget
                                                            .colorScheme
                                                            .outline,
                                                      ),
                                                    ),
                                                    child: Padding(
                                                      padding:
                                                          const EdgeInsets.all(
                                                              16.0),
                                                      child: Column(
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .start,
                                                        children: [
                                                          // Client Name and Gender
                                                          Row(
                                                            children: [
                                                              Expanded(
                                                                child: Text(
                                                                  client?.username ??
                                                                      "",
                                                                  style:
                                                                      TextStyle(
                                                                    fontSize:
                                                                        18,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .bold,
                                                                    color: widget
                                                                        .colorScheme
                                                                        .onSurface,
                                                                  ),
                                                                ),
                                                              ),
                                                              Container(
                                                                padding:
                                                                    const EdgeInsets
                                                                        .symmetric(
                                                                  horizontal:
                                                                      12,
                                                                  vertical: 4,
                                                                ),
                                                                decoration:
                                                                    BoxDecoration(
                                                                  color: client
                                                                              ?.gender ==
                                                                          'Male'
                                                                      ? widget
                                                                          .colorScheme
                                                                          .tertiary
                                                                          .withValues(
                                                                              alpha:
                                                                                  0.1)
                                                                      : widget
                                                                          .colorScheme
                                                                          .secondary
                                                                          .withValues(
                                                                              alpha: 0.1),
                                                                  borderRadius:
                                                                      BorderRadius
                                                                          .circular(
                                                                              50),
                                                                ),
                                                                child: Row(
                                                                  mainAxisSize:
                                                                      MainAxisSize
                                                                          .min,
                                                                  children: [
                                                                    Icon(
                                                                      client?.gender ==
                                                                              'Male'
                                                                          ? Icons
                                                                              .male
                                                                          : Icons
                                                                              .female,
                                                                      size: 16,
                                                                      color: client?.gender ==
                                                                              'Male'
                                                                          ? widget
                                                                              .colorScheme
                                                                              .tertiary
                                                                          : widget
                                                                              .colorScheme
                                                                              .secondary,
                                                                    ),
                                                                    const SizedBox(
                                                                        width:
                                                                            4),
                                                                    Text(
                                                                      client?.gender ??
                                                                          "",
                                                                      style:
                                                                          TextStyle(
                                                                        color: client?.gender ==
                                                                                'Male'
                                                                            ? widget.colorScheme.tertiary
                                                                            : widget.colorScheme.secondary,
                                                                        fontWeight:
                                                                            FontWeight.w500,
                                                                      ),
                                                                    ),
                                                                  ],
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                          const SizedBox(
                                                              height: 12),

                                                          // // Client Details Row
                                                          // Row(
                                                          //   children: [
                                                          //     _buildDetailItem(
                                                          //       icon: Icons.calendar_today,
                                                          //       label: 'Age',
                                                          //       value: '${client?.age} years',
                                                          //       colorScheme:
                                                          //           widget.colorScheme,
                                                          //     ),
                                                          //     const SizedBox(width: 16),
                                                          //     _buildDetailItem(
                                                          //       icon: Icons.monitor_weight,
                                                          //       label: 'Weight',
                                                          //       value:
                                                          //           '${client?.weightInKg} kg',
                                                          //       colorScheme:
                                                          //           widget.colorScheme,
                                                          //     ),
                                                          //   ],
                                                          // ),
                                                          // const SizedBox(height: 12),

                                                          // Program Status
                                                          Row(
                                                            children: [
                                                              Icon(
                                                                Icons
                                                                    .fitness_center,
                                                                size: 20,
                                                                color: widget
                                                                    .colorScheme
                                                                    .onSurfaceVariant,
                                                              ),
                                                              const SizedBox(
                                                                  width: 8),
                                                              Text(
                                                                'Program:',
                                                                style:
                                                                    TextStyle(
                                                                  color: widget
                                                                      .colorScheme
                                                                      .onSurfaceVariant,
                                                                ),
                                                              ),
                                                              const SizedBox(
                                                                  width: 8),
                                                              Container(
                                                                padding:
                                                                    const EdgeInsets
                                                                        .symmetric(
                                                                  horizontal:
                                                                      12,
                                                                  vertical: 6,
                                                                ),
                                                                decoration:
                                                                    BoxDecoration(
                                                                  color: client
                                                                              ?.currentWorkoutPlanName !=
                                                                          null
                                                                      ? widget
                                                                          .colorScheme
                                                                          .primary
                                                                      : widget
                                                                          .colorScheme
                                                                          .secondary,
                                                                  borderRadius:
                                                                      BorderRadius
                                                                          .circular(
                                                                              20),
                                                                ),
                                                                child: Text(
                                                                  client?.currentWorkoutPlanName !=
                                                                          null
                                                                      ? client!
                                                                          .currentWorkoutPlanName!
                                                                      : 'Not Assigned',
                                                                  style:
                                                                      TextStyle(
                                                                    color: client?.currentWorkoutPlanName !=
                                                                            null
                                                                        ? widget
                                                                            .colorScheme
                                                                            .onPrimary
                                                                        : widget
                                                                            .colorScheme
                                                                            .onSecondary,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .w500,
                                                                  ),
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              );
                                            });
                                      },
                                    ),
                                  );
                                }),
                          );
                        }
                        return Expanded(
                          child: SingleChildScrollView(
                            child: Column(
                              children: List.generate(
                                6,
                                (index) => Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: PlatformLoader().buildLoader(
                                    type: LoaderType.shimmer,
                                    height: 100,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        // FAB for quick actions
        // floatingActionButton: FloatingActionButton(
        //   onPressed: () {},
        //   backgroundColor: widget.colorScheme.primaryContainer,
        //   child: Icon(Icons.filter_list,
        //       color: widget.colorScheme.onPrimaryContainer),
        // ),
      ),
    );
  }

  Widget _buildDetailItem({
    required IconData icon,
    required String label,
    required String value,
    required ColorScheme colorScheme,
  }) {
    return Expanded(
      child: Row(
        children: [
          Icon(
            icon,
            size: 20,
            color: colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: colorScheme.onSurfaceVariant,
                  fontSize: 12,
                ),
              ),
              Text(
                value,
                style: TextStyle(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
