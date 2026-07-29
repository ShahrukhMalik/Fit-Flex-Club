import 'package:fit_flex_club/src/core/common/theme/app_tokens.dart';
import 'package:fit_flex_club/src/core/common/widgets/fit_flex_header.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_dialog.dart';
import 'package:fit_flex_club/src/features/broadcast/domain/entities/notification_entity.dart';
import 'package:fit_flex_club/src/features/broadcast/presentation/cubit/sendnotification/sendnotification_cubit.dart';
import 'package:fit_flex_club/src/features/broadcast/presentation/pages/fit_flex_select_clients_page.dart';
import 'package:fit_flex_club/src/features/broadcast/presentation/pages/fit_flex_trainer_hub_page.dart';
import 'package:fit_flex_club/src/features/client_profile/domain/entities/client_entity.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:go_router/go_router.dart';

class FitFlexPersonalizedNotificationPage extends StatelessWidget {
  static const route = 'personalized_notification';
  const FitFlexPersonalizedNotificationPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: FitFlexTokens.surface,
      body: EnhancedFcmForm(),
    );
  }
}

class EnhancedFcmForm extends StatefulWidget {
  const EnhancedFcmForm({super.key});

  @override
  State<EnhancedFcmForm> createState() => _EnhancedFcmFormState();
}

class _EnhancedFcmFormState extends State<EnhancedFcmForm> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();
  final ValueNotifier<List<ClientEntity?>> selectedClientsNotifier =
      ValueNotifier([]);

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    selectedClientsNotifier.dispose();
    super.dispose();
  }

  Future<void> _selectClients() async {
    final result = await context.push(
      '${FitFlexTrainerHubPage.route}/${FitFlexPersonalizedNotificationPage.route}/${FitFlexSelectClientsPage.route}',
      extra: {
        'selectedClients': selectedClientsNotifier.value,
      },
    );
    if (result.runtimeType == List<ClientEntity?>) {
      selectedClientsNotifier.value = result as List<ClientEntity?>;
    }
  }

  Future<void> _sendNotification() async {
    if (_formKey.currentState?.validate() ?? false) {
      if (selectedClientsNotifier.value.isEmpty) {
        Fluttertoast.showToast(msg: "You haven't selected a single client!");
      } else {
        await context.read<SendNotificationCubit>().sendNotification(
              NotificationEntity(
                notificationTitle: _titleController.text.trim(),
                notificationBody: _bodyController.text.trim(),
                selectedClients: selectedClientsNotifier.value,
              ),
            );
      }
    }
  }

  InputDecoration _fieldDecoration({
    required String label,
    required String hint,
    required IconData icon,
    bool alignLabelWithHint = false,
  }) {
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(FitFlexTokens.radiusMd),
          borderSide: BorderSide(color: color, width: width),
        );
    return InputDecoration(
      labelText: label,
      hintText: hint,
      alignLabelWithHint: alignLabelWithHint,
      filled: true,
      fillColor: FitFlexTokens.card,
      labelStyle: FitFlexTokens.label.copyWith(color: FitFlexTokens.inkSoft),
      floatingLabelStyle:
          FitFlexTokens.label.copyWith(color: FitFlexTokens.peachTextDeep),
      hintStyle: FitFlexTokens.body.copyWith(color: FitFlexTokens.inkSoft),
      prefixIcon: Icon(icon, color: FitFlexTokens.inkSoft, size: 20),
      contentPadding: const EdgeInsets.symmetric(
          horizontal: FitFlexTokens.space16, vertical: FitFlexTokens.space16),
      border: border(FitFlexTokens.cardBorder, 1),
      enabledBorder: border(FitFlexTokens.cardBorder, 1),
      focusedBorder: border(FitFlexTokens.peachDeep, 1.5),
      errorBorder: border(FitFlexTokens.red, 1),
      focusedErrorBorder: border(FitFlexTokens.red, 1.5),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        FitFlexHeader(
          title: 'Send Notification',
          subtitle: 'Reach specific clients directly',
          showBack: true,
          onBack: () => context.pop(),
        ),
        Expanded(
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.all(FitFlexTokens.space16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _SectionLabel('Recipients'),
                  const SizedBox(height: FitFlexTokens.space8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(FitFlexTokens.space16),
                    decoration: BoxDecoration(
                      color: FitFlexTokens.card,
                      borderRadius:
                          BorderRadius.circular(FitFlexTokens.radiusLg),
                      border:
                          Border.all(color: FitFlexTokens.cardBorder, width: 1),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ValueListenableBuilder(
                          valueListenable: selectedClientsNotifier,
                          builder: (context, selectedClients, _) {
                            final hasSelection = selectedClients.isNotEmpty;
                            return Row(
                              children: [
                                Icon(
                                  hasSelection
                                      ? Icons.group_rounded
                                      : Icons.group_outlined,
                                  size: 20,
                                  color: hasSelection
                                      ? FitFlexTokens.peachTextDeep
                                      : FitFlexTokens.inkSoft,
                                ),
                                const SizedBox(width: FitFlexTokens.space8),
                                Expanded(
                                  child: Text(
                                    hasSelection
                                        ? selectedClients
                                            .map((e) => e?.username)
                                            .join(', ')
                                        : 'No clients selected yet',
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 2,
                                    style: hasSelection
                                        ? FitFlexTokens.body
                                        : FitFlexTokens.body.copyWith(
                                            color: FitFlexTokens.inkSoft),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: FitFlexTokens.space12),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: _selectClients,
                            icon: const Icon(Icons.person_add_alt_1_rounded,
                                size: 18),
                            label: const Text('Select clients'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: FitFlexTokens.peachTextDeep,
                              backgroundColor: FitFlexTokens.peachTint,
                              side: const BorderSide(
                                  color: FitFlexTokens.peachTintBorder),
                              padding: const EdgeInsets.symmetric(
                                  vertical: FitFlexTokens.space12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                    FitFlexTokens.radiusMd),
                              ),
                              textStyle: FitFlexTokens.bodyStrong,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: FitFlexTokens.space24),
                  const _SectionLabel('Message'),
                  const SizedBox(height: FitFlexTokens.space8),
                  TextFormField(
                    controller: _titleController,
                    style: FitFlexTokens.body,
                    cursorColor: FitFlexTokens.peachDeep,
                    decoration: _fieldDecoration(
                      label: 'Title',
                      hint: 'e.g. New program is live',
                      icon: Icons.title_rounded,
                    ),
                    validator: (val) => val == null || val.trim().isEmpty
                        ? 'Enter a title'
                        : null,
                  ),
                  const SizedBox(height: FitFlexTokens.space12),
                  TextFormField(
                    controller: _bodyController,
                    maxLines: 5,
                    style: FitFlexTokens.body,
                    cursorColor: FitFlexTokens.peachDeep,
                    decoration: _fieldDecoration(
                      label: 'Body',
                      hint: 'Write your message…',
                      icon: Icons.message_rounded,
                      alignLabelWithHint: true,
                    ),
                    validator: (val) => val == null || val.trim().isEmpty
                        ? 'Enter a message'
                        : null,
                  ),
                  const SizedBox(height: FitFlexTokens.space24),
                  BlocConsumer<SendNotificationCubit, SendNotificationState>(
                    listener: (context, state) {
                      if (state is SendNotificationError) {
                        PlatformDialog.showAlertDialog(
                          context: context,
                          title: "Notification",
                          message:
                              state.failures.message ?? 'Something Went Wrong',
                        );
                      }
                      if (state is SendNotificationComplete) {
                        PlatformDialog.showAlertDialog(
                          context: context,
                          title: "Notification",
                          message:
                              'Notification is queued successfully, it should reach the client shortly.',
                          onConfirm: () => context.pop(),
                        );
                      }
                    },
                    builder: (context, state) {
                      final isLoading = state is SendNotificationLoading;
                      return SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: isLoading ? null : _sendNotification,
                          icon: isLoading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: FitFlexTokens.ink,
                                  ),
                                )
                              : const Icon(Icons.send_rounded, size: 18),
                          label: Text(isLoading ? 'Sending…' : 'Send Notification'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: FitFlexTokens.peach,
                            foregroundColor: FitFlexTokens.ink,
                            disabledBackgroundColor: FitFlexTokens.peachSoft,
                            disabledForegroundColor: FitFlexTokens.ink,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(
                                vertical: FitFlexTokens.space16),
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(FitFlexTokens.radiusMd),
                            ),
                            textStyle: FitFlexTokens.bodyStrong,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: FitFlexTokens.overline,
    );
  }
}
