import 'package:fit_flex_club/src/core/common/theme/app_tokens.dart';
// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:fit_flex_club/src/core/common/widgets/fit_flex_header.dart';
import 'package:fit_flex_club/src/features/broadcast/presentation/pages/fit_flex_trainer_hub_page.dart';
import 'package:fit_flex_club/src/features/chat/domain/entities/chat_entity.dart';
import 'package:fit_flex_club/src/features/chat/presentation/pages/fit_flex_chat_window_page.dart';
import 'package:fit_flex_club/src/features/chat/presentation/pages/fit_flex_one_to_one_chat_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:fit_flex_club/src/core/common/widgets/fit_flex_skeleton.dart';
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
      selectedClients: selectedClients,
      forChat: forChat,
      currentChats: currentChats,
    );
  }
}

class GymClientsDashboard extends StatefulWidget {
  final List<ClientEntity?>? selectedClients;
  final bool forChat;
  final List<ChatEntity>? currentChats;

  const GymClientsDashboard({
    super.key,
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
      final filteredClients = existingClients
          ?.where((client) =>
              client.username != null &&
              client.username!
                  .toLowerCase()
                  .contains(searchQuery.toLowerCase()))
          .toList();
      clients.value = filteredClients;
    } else {
      clients.value = _originalList;
    }
  }

  String _initials(String? name) {
    if (name == null || name.trim().isEmpty) return '?';
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return (parts.first.characters.first + parts[1].characters.first)
        .toUpperCase();
  }

  void _toggle(ClientEntity? client) {
    final next = Set<ClientEntity?>.from(_selectedClients.value);
    if (next.contains(client)) {
      next.remove(client);
    } else {
      next.add(client);
    }
    _selectedClients.value = next;
  }

  void _onTapClient(ClientEntity? client) {
    if (widget.forChat) {
      final chat = findChatByUserId(widget.currentChats!, client!.id!);
      if (chat == null) {
        context.pop(client);
      } else {
        context.go(
          '${FitFlexTrainerHubPage.route}/${FitFlexOneToOneChatPage.route}/${FitFlexChatWindowPage.route}',
          extra: {'chat': chat},
        );
      }
    } else {
      _toggle(client);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && context.canPop()) {
          context.pop(_selectedClients.value.toList());
        }
      },
      child: Scaffold(
        backgroundColor: FitFlexTokens.surface,
        floatingActionButton: widget.forChat
            ? null
            : ValueListenableBuilder(
                valueListenable: _selectedClients,
                builder: (context, selected, _) {
                  return FloatingActionButton.extended(
                    onPressed: () =>
                        context.pop(_selectedClients.value.toList()),
                    backgroundColor: FitFlexTokens.peach,
                    foregroundColor: FitFlexTokens.ink,
                    elevation: 2,
                    icon: const Icon(Icons.check_rounded),
                    label: Text(
                      selected.isEmpty ? 'Done' : 'Done · ${selected.length}',
                      style: FitFlexTokens.bodyStrong,
                    ),
                  );
                },
              ),
        body: Column(
          children: [
            ValueListenableBuilder(
              valueListenable: _selectedClients,
              builder: (context, selected, _) {
                return FitFlexHeader(
                  title: 'Select Clients',
                  subtitle: widget.forChat
                      ? 'Tap a client to start a chat'
                      : selected.isEmpty
                          ? 'Tap clients to add them'
                          : '${selected.length} selected',
                  showBack: true,
                  onBack: () =>
                      context.pop(_selectedClients.value.toList()),
                );
              },
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                FitFlexTokens.space16,
                FitFlexTokens.space16,
                FitFlexTokens.space16,
                FitFlexTokens.space8,
              ),
              child: AppTextFields.searchTextField(
                hintText: 'Search by name',
                onChanged: (value) => _filterClients(value),
              ),
            ),
            BlocBuilder<TrainerProfileBloc, TrainerProfileState>(
              builder: (context, state) {
                if (state is TrainerProfileComplete) {
                  _originalList = state.entities
                      .where((element) => element.fcmToken != null)
                      .toList();
                  clients.value = _originalList;
                  return Expanded(
                    child: ValueListenableBuilder(
                      valueListenable: clients,
                      builder: (context, clientList, _) {
                        if (clientList?.isEmpty ?? false) {
                          return const _EmptyState();
                        }
                        return ListView.builder(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(
                            FitFlexTokens.space16,
                            FitFlexTokens.space8,
                            FitFlexTokens.space16,
                            120,
                          ),
                          itemCount: clientList?.length,
                          itemBuilder: (context, index) {
                            final client = clientList?[index];
                            return ValueListenableBuilder(
                              valueListenable: _selectedClients,
                              builder: (context, selectedClients, _) {
                                return _ClientSelectCard(
                                  client: client,
                                  initials: _initials(client?.username),
                                  selectable: !widget.forChat,
                                  selected: selectedClients.contains(client),
                                  onTap: () => _onTapClient(client),
                                );
                              },
                            );
                          },
                        );
                      },
                    ),
                  );
                }
                if (state is TrainerProfileLoading) {
                  return const Expanded(
                    child: SkeletonList(
                      itemCount: 6,
                      leadingCircle: true,
                      trailing: true,
                    ),
                  );
                }
                return const Expanded(
                  child: SkeletonList(
                    itemCount: 6,
                    leadingCircle: true,
                    trailing: true,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(FitFlexTokens.space32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                color: FitFlexTokens.peachTint,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.group_outlined,
                  color: FitFlexTokens.peachTextDeep, size: 30),
            ),
            const SizedBox(height: FitFlexTokens.space16),
            const Text(
              'No eligible clients',
              style: FitFlexTokens.titleSm,
            ),
            const SizedBox(height: FitFlexTokens.space4),
            const Text(
              'No clients are currently able to receive a notification.',
              textAlign: TextAlign.center,
              style: FitFlexTokens.caption,
            ),
          ],
        ),
      ),
    );
  }
}

class _ClientSelectCard extends StatelessWidget {
  final ClientEntity? client;
  final String initials;
  final bool selectable;
  final bool selected;
  final VoidCallback onTap;

  const _ClientSelectCard({
    required this.client,
    required this.initials,
    required this.selectable,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isMale = client?.gender == 'Male';
    final hasPlan = client?.currentWorkoutPlanName != null;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: FitFlexTokens.space12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? FitFlexTokens.peachTint : FitFlexTokens.card,
          borderRadius: BorderRadius.circular(FitFlexTokens.radiusLg),
          border: Border.all(
            color: selected
                ? FitFlexTokens.peachDeep
                : FitFlexTokens.cardBorder,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isMale
                        ? FitFlexTokens.peachTint
                        : FitFlexTokens.coralTint,
                  ),
                  child: Text(
                    initials,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: isMale
                          ? FitFlexTokens.peachTextDeep
                          : FitFlexTokens.coralTextDeep,
                    ),
                  ),
                ),
                const SizedBox(width: FitFlexTokens.space12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        client?.username ?? "",
                        style: FitFlexTokens.bodyStrong,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isMale ? Icons.male_rounded : Icons.female_rounded,
                            size: 13,
                            color: FitFlexTokens.inkSoft,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            client?.gender ?? '',
                            style: FitFlexTokens.caption,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (selectable)
                  _SelectIndicator(selected: selected)
                else
                  const Icon(Icons.chat_bubble_outline_rounded,
                      color: FitFlexTokens.inkSoft, size: 20),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: FitFlexTokens.space12),
              child: Container(height: 1, color: FitFlexTokens.cardBorder),
            ),
            Row(
              children: [
                const Icon(Icons.fitness_center_rounded,
                    size: 16, color: FitFlexTokens.inkSoft),
                const SizedBox(width: FitFlexTokens.space8),
                const Text('Program', style: FitFlexTokens.caption),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 11, vertical: 3),
                  decoration: BoxDecoration(
                    color: hasPlan
                        ? FitFlexTokens.peachTint
                        : FitFlexTokens.coralTint,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Text(
                    hasPlan ? client!.currentWorkoutPlanName! : 'Not assigned',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: hasPlan
                          ? FitFlexTokens.peachTextDeep
                          : FitFlexTokens.coralTextDeep,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectIndicator extends StatelessWidget {
  final bool selected;
  const _SelectIndicator({required this.selected});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: selected ? FitFlexTokens.peachDeep : Colors.transparent,
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? FitFlexTokens.peachDeep : FitFlexTokens.outlineVariant,
          width: 1.5,
        ),
      ),
      child: selected
          ? const Icon(Icons.check_rounded, size: 16, color: FitFlexTokens.ink)
          : null,
    );
  }
}
