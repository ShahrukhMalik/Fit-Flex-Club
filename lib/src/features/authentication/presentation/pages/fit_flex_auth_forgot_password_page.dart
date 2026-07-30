import 'package:fit_flex_club/src/core/common/theme/app_tokens.dart';
import 'package:fit_flex_club/src/core/common/widgets/fit_flex_header.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_button.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_dialog.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_textfields.dart';
import 'package:fit_flex_club/src/features/authentication/presentation/bloc/authentication_bloc.dart';
import 'package:fit_flex_club/src/features/authentication/presentation/widgets/auth_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class FitFlexAuthForgotPasswordPage extends StatefulWidget {
  static const String route = 'forgot-password';
  const FitFlexAuthForgotPasswordPage({super.key});

  @override
  State<FitFlexAuthForgotPasswordPage> createState() =>
      _FitFlexAuthForgotPasswordPageState();
}

class _FitFlexAuthForgotPasswordPageState
    extends State<FitFlexAuthForgotPasswordPage> {
  final GlobalKey<FormState> formStateKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FitFlexTokens.canvas,
      body: Column(
        children: [
          FitFlexHeader(
            title: "Forgot Password",
            subtitle: "We'll email you a reset link",
            showBack: true,
            onBack: () => context.pop(),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(FitFlexTokens.space20),
              child: Form(
                key: formStateKey,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      "Enter the email linked to your account and we'll send you a link to reset your password.",
                      style: FitFlexTokens.body
                          .copyWith(color: FitFlexTokens.inkSoft),
                    ),
                    const SizedBox(height: FitFlexTokens.space24),
                    AuthField(
                      label: "Email",
                      hintText: "Enter your email address",
                      controller: _emailController,
                      fieldType: TextFieldType.email,
                    ),
                    const SizedBox(height: FitFlexTokens.space24),
                    BlocConsumer<AuthenticationBloc, AuthenticationState>(
                      listener: (context, state) {
                        if (state is AuthenticationComplete) {
                          if (state.entity?.mailSent ?? false) {
                            // Confirm success to the user, then return to login.
                            // This page is pushed on top of the login page, so
                            // we pop back to it (context.go with a bare relative
                            // segment trips a go_router matching assertion).
                            PlatformDialog.showAlertDialog(
                              context: context,
                              title: "Check your email",
                              message:
                                  "We've sent a password reset link to ${_emailController.text.trim()}. "
                                  "Follow it to set a new password, then log in.",
                              confirmText: "Back to login",
                              onConfirm: () {
                                if (context.canPop()) {
                                  context.pop();
                                }
                              },
                            );
                          }
                        }
                        if (state is AuthenticationError) {
                          PlatformDialog.showAlertDialog(
                            context: context,
                            title: "Forgot Password",
                            message:
                                state.failures.message ?? "Something went wrong!",
                          );
                        }
                      },
                      builder: (context, state) {
                        return PlatformButton().buildButton(
                          borderRadius: FitFlexTokens.radiusPill,
                          context: context,
                          isLoading: state is AuthenticationLoading,
                          type: ButtonType.primary,
                          backgroundColor: FitFlexTokens.peach,
                          foregroundColor: FitFlexTokens.ink,
                          textStyle: const TextStyle(
                            color: FitFlexTokens.ink,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                          text: "Send Email",
                          onPressed: () {
                            if (formStateKey.currentState!.validate()) {
                              context.read<AuthenticationBloc>().add(
                                    ForgotPasswordAuthenticationEvent(
                                      email: _emailController.text,
                                    ),
                                  );
                            }
                          },
                          width: double.maxFinite,
                        )!;
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
