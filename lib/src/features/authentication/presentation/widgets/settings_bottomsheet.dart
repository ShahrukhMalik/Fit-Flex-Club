import 'package:fit_flex_club/src/core/common/theme/app_tokens.dart';
import 'package:fit_flex_club/src/features/authentication/presentation/bloc/authentication_bloc.dart';
import 'package:fit_flex_club/src/features/authentication/presentation/bloc/deleteaccount/deleteaccount_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

Future<void> showAccountOptionsBottomSheet(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    useRootNavigator: true,
    backgroundColor: FitFlexTokens.canvas,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (_) {
      return BlocProvider.value(
        value: context.read<DeleteAccountCubit>(),
        child: const _AccountOptionsSheet(),
      );
    },
  );
}

class _AccountOptionsSheet extends StatelessWidget {
  const _AccountOptionsSheet();

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<DeleteAccountCubit, DeleteAccountState>(
      listener: (context, state) async {
        if (state is DeleteAccountComplete) {
          context.pop();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Account deleted successfully")),
          );
          context.read<AuthenticationBloc>().add(LogOutAuthenticationEvent());
        } else if (state is DeleteAccountError) {
          if (state.failure.code == "requires-recent-login") {
            // Prompt for password if re-authentication is required.
            final password = await _showPasswordDialog(context);
            if (password != null && password.isNotEmpty) {
              context
                  .read<DeleteAccountCubit>()
                  .deleteAccount(password: password);
            }
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text("Error: ${state.failure.message}")),
            );
          }
        }
      },
      builder: (context, state) {
        final isLoading = state is DeleteAccountLoading;

        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Grab handle.
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: FitFlexTokens.outlineVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Padding(
                  padding: EdgeInsets.only(left: 4, bottom: 14),
                  child: Text('Account', style: FitFlexTokens.title),
                ),
                _SheetOption(
                  icon: Icons.logout_rounded,
                  label: 'Log out',
                  subtitle: 'Sign out of your account',
                  onTap: isLoading
                      ? null
                      : () {
                          Navigator.of(context).pop();
                          context
                              .read<AuthenticationBloc>()
                              .add(LogOutAuthenticationEvent());
                        },
                ),
                const SizedBox(height: 10),
                _SheetOption(
                  icon: Icons.delete_forever_rounded,
                  label: 'Delete account',
                  subtitle: 'Permanently remove your data',
                  destructive: true,
                  loading: isLoading,
                  onTap: isLoading
                      ? null
                      : () async {
                          final confirmed =
                              await _showDeleteConfirmationDialog(context);
                          if (confirmed == true) {
                            context.read<DeleteAccountCubit>().deleteAccount();
                          }
                        },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// 🔹 Helper: Password input dialog
  static Future<String?> _showPasswordDialog(BuildContext context) async {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: FitFlexTokens.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titleTextStyle: FitFlexTokens.title,
        title: const Text("Re-enter password"),
        content: TextField(
          controller: controller,
          obscureText: true,
          style: const TextStyle(color: FitFlexTokens.ink),
          cursorColor: FitFlexTokens.ink,
          decoration: InputDecoration(
            labelText: "Password",
            labelStyle: const TextStyle(color: FitFlexTokens.inkSoft),
            floatingLabelStyle:
                const TextStyle(color: FitFlexTokens.peachTextDeep),
            filled: true,
            fillColor: FitFlexTokens.peachTint,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: FitFlexTokens.peachDeep),
            ),
          ),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            style:
                TextButton.styleFrom(foregroundColor: FitFlexTokens.inkSoft),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            style: TextButton.styleFrom(
              backgroundColor: FitFlexTokens.peach,
              foregroundColor: FitFlexTokens.ink,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              shape:
                  RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              textStyle:
                  const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            child: const Text("Confirm"),
          ),
        ],
      ),
    );
  }

  static Future<bool?> _showDeleteConfirmationDialog(
      BuildContext context) async {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: FitFlexTokens.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titleTextStyle: FitFlexTokens.title,
        contentTextStyle:
            FitFlexTokens.body.copyWith(color: FitFlexTokens.inkSoft),
        title: const Text("Delete account?"),
        content: const Text(
          "This permanently deletes your account and all your data. "
          "This action cannot be undone.",
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            style:
                TextButton.styleFrom(foregroundColor: FitFlexTokens.inkSoft),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(
              backgroundColor: FitFlexTokens.red,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              shape:
                  RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              textStyle:
                  const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            child: const Text("Delete"),
          ),
        ],
      ),
    );
  }
}

/// A single tappable account action row — soft card with an icon tile,
/// title/subtitle, and a chevron. [destructive] renders it in the red family.
class _SheetOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final bool destructive;
  final bool loading;
  final VoidCallback? onTap;

  const _SheetOption({
    required this.icon,
    required this.label,
    required this.subtitle,
    this.destructive = false,
    this.loading = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Color accent = destructive ? FitFlexTokens.red : FitFlexTokens.ink;
    final Color tileBg =
        destructive ? FitFlexTokens.errorTint : FitFlexTokens.peachTint;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: FitFlexTokens.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: FitFlexTokens.cardBorder),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: tileBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: FitFlexTokens.red,
                      ),
                    )
                  : Icon(icon, color: accent, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: FitFlexTokens.bodyStrong.copyWith(color: accent),
                  ),
                  const SizedBox(height: 2),
                  Text(subtitle, style: FitFlexTokens.caption),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: FitFlexTokens.inkSoft.withValues(alpha: 0.6),
            ),
          ],
        ),
      ),
    );
  }
}
