import 'package:fit_flex_club/src/core/common/theme/app_tokens.dart';
import 'package:fit_flex_club/src/core/common/validators/textform_field_validators.dart';
import 'package:fit_flex_club/src/core/common/widgets/fit_flex_header.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_button.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_dialog.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_textfields.dart';
import 'package:fit_flex_club/src/features/authentication/presentation/bloc/authentication_bloc.dart';
import 'package:fit_flex_club/src/features/authentication/presentation/pages/fit_flex_auth_forgot_password_page.dart';
import 'package:fit_flex_club/src/features/authentication/presentation/pages/fit_flex_auth_landing_page.dart';
import 'package:fit_flex_club/src/features/authentication/presentation/widgets/auth_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class FitFlexAuthLogInPage extends StatefulWidget {
  static const String route = 'log_in_page';
  const FitFlexAuthLogInPage({super.key});

  @override
  State<FitFlexAuthLogInPage> createState() => _FitFlexAuthLogInPageState();
}

class _FitFlexAuthLogInPageState extends State<FitFlexAuthLogInPage> {
  final ValueNotifier<bool> passwordVisible = ValueNotifier<bool>(true);
  final GlobalKey<FormState> formStateKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FitFlexTokens.canvas,
      body: Column(
        children: [
          FitFlexHeader(
            title: "Log In",
            subtitle: "Welcome back",
            showBack: true,
            onBack: () => context.go('/'),
          ),
          Expanded(
            child: Form(
              key: formStateKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(FitFlexTokens.space20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AuthField(
                      label: "Email",
                      hintText: "Enter your email",
                      controller: _emailController,
                      fieldType: TextFieldType.email,
                    ),
                    const SizedBox(height: FitFlexTokens.space20),
                    ValueListenableBuilder(
                      valueListenable: passwordVisible,
                      builder: (context, visible, _) {
                        return AuthPasswordField(
                          label: "Password",
                          controller: _passwordController,
                          validator: passwordValidator,
                          obscureText: visible,
                          onToggleVisibility: () =>
                              passwordVisible.value = !visible,
                        );
                      },
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: PlatformButton().buildButton(
                        context: context,
                        type: ButtonType.text,
                        backgroundColor: Colors.transparent,
                        textStyle: const TextStyle(
                          color: FitFlexTokens.peachTextDeep,
                          fontWeight: FontWeight.w600,
                        ),
                        text: "Forgot Password?",
                        onPressed: () {
                          context.push(
                            '${FitFlexAuthLandingPage.route}/${FitFlexAuthLogInPage.route}/${FitFlexAuthForgotPasswordPage.route}',
                          );
                        },
                      )!,
                    ),
                    const SizedBox(height: FitFlexTokens.space8),
                    BlocConsumer<AuthenticationBloc, AuthenticationState>(
                      listener: (context, state) {
                        if (state is AuthenticationComplete) {
                          if (state.entity?.isLoggedIn ?? false) {
                            if (!state.rebuild!) {
                              context
                                  .read<AuthenticationBloc>()
                                  .add(ListenToEvents());
                            }
                          }
                        }
                        if (state is AuthenticationError) {
                          PlatformDialog.showAlertDialog(
                            context: context,
                            title: "Log In",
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
                          text: "Log In",
                          onPressed: () {
                            if (formStateKey.currentState!.validate()) {
                              context.read<AuthenticationBloc>().add(
                                    LogInAuthenticationEvent(
                                      email: _emailController.text,
                                      password: _passwordController.text,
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
