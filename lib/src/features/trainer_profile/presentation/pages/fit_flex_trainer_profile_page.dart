import 'package:fit_flex_club/src/core/common/theme/app_tokens.dart';
import 'package:fit_flex_club/src/core/common/theme/basic_theme.dart';
import 'package:fit_flex_club/src/core/common/widgets/platfom_loader.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_appbar.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_button.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_textfields.dart';
import 'package:fit_flex_club/src/features/authentication/presentation/bloc/authentication_bloc.dart';
import 'package:fit_flex_club/src/features/authentication/presentation/widgets/settings_bottomsheet.dart';
import 'package:fit_flex_club/src/features/client_profile/domain/entities/client_entity.dart';
import 'package:fit_flex_club/src/features/trainer_profile/presentation/bloc/trainer_profile_bloc.dart';
import 'package:fit_flex_club/src/features/trainer_profile/presentation/pages/fit_flex_trainer_client_details_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class FitFlexTrainerProfilePage extends StatelessWidget {
  static const String route = "/fit-flex-trainer-profile";
  const FitFlexTrainerProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return GymClientsDashboard(
      colorScheme: globalColorScheme,
    );
  }
}

class GymClientsDashboard extends StatefulWidget {
  final ColorScheme colorScheme;

  const GymClientsDashboard({
    super.key,
    required this.colorScheme,
  });

  @override
  State<GymClientsDashboard> createState() => _GymClientsDashboardState();
}

class _GymClientsDashboardState extends State<GymClientsDashboard> {
  final ValueNotifier<List<ClientEntity>?> clients = ValueNotifier(null);
  List<ClientEntity> _originalList = [];
  @override
  void initState() {
    super.initState();
    context.read<TrainerProfileBloc>().add(TrainerProfileGetClientsEvent());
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
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        print(didPop);
      },
      child: Scaffold(
        backgroundColor: widget.colorScheme.surface,
        appBar: PlatformAppbar.basicAppBar(
          automaticallyImplyLeading: false,
          backgroundColor: FitFlexTokens.ink,
          title: "Client Profiles",
          context: context,
          trailing: PlatformButton().buildButton(
            context: context,
            type: ButtonType.icon,
            icon: Icons.settings,
            foregroundColor: FitFlexTokens.peachSoft,
            text: "",
            onPressed: () => showAccountOptionsBottomSheet(context),
          )!,
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Search Bar
                AppTextFields.searchTextField(
                  onChanged: (value) => _filterClients(value),
                  // decoration: InputDecoration(
                  //   labelText: 'Search by Name',
                  //   hintText: 'Search by Name',
                  // ),
                ),

                const SizedBox(height: 16),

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
                      clients.value = state.entities;
                      _originalList = state.entities;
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
                                    "No Clients Added Yet",
                                  ),
                                );
                              }
                              return ListView.builder(
                                itemCount: clients?.length,
                                itemBuilder: (context, index) {
                                  final client = clients?[index];
                                  return _buildClientCard(context, client);
                                },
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

  String _initials(String? name) {
    if (name == null || name.trim().isEmpty) return '?';
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return (parts.first.characters.first + parts[1].characters.first)
        .toUpperCase();
  }

  Widget _metaChip(IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: FitFlexTokens.inkSoft),
        const SizedBox(width: 3),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: FitFlexTokens.inkSoft),
        ),
      ],
    );
  }

  Widget _buildClientCard(BuildContext context, ClientEntity? client) {
    final isMale = client?.gender == 'Male';
    final hasPlan = client?.currentWorkoutPlanName != null;
    return GestureDetector(
      onTap: () => context.push(
        '${FitFlexTrainerProfilePage.route}/${FitFlexTrainerClientDetailsPage.route}',
        extra: {'client': client},
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: FitFlexTokens.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: FitFlexTokens.cardBorder, width: 1),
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
                    _initials(client?.username),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: isMale
                          ? FitFlexTokens.peachTextDeep
                          : FitFlexTokens.coralTextDeep,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        client?.username ?? "",
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: FitFlexTokens.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 14,
                        runSpacing: 4,
                        children: [
                          _metaChip(Icons.cake_outlined, '${client?.age} yrs'),
                          _metaChip(Icons.monitor_weight_outlined,
                              '${client?.weightInKg} kg'),
                          _metaChip(
                            isMale ? Icons.male_rounded : Icons.female_rounded,
                            client?.gender ?? '',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right,
                    color: FitFlexTokens.peachTextSoft, size: 22),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Container(height: 1, color: FitFlexTokens.cardBorder),
            ),
            Row(
              children: [
                const Icon(Icons.fitness_center_rounded,
                    size: 16, color: FitFlexTokens.inkSoft),
                const SizedBox(width: 8),
                const Text('Program',
                    style:
                        TextStyle(fontSize: 13, color: FitFlexTokens.inkSoft)),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 11, vertical: 3),
                  decoration: BoxDecoration(
                    color: hasPlan
                        ? FitFlexTokens.peachTint
                        : FitFlexTokens.coralTint,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Text(
                    hasPlan
                        ? client!.currentWorkoutPlanName!
                        : 'Not assigned',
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
