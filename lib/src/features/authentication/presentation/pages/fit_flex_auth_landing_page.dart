import 'dart:ui';

import 'package:fit_flex_club/src/core/common/theme/app_tokens.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_button.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_dialog.dart';
import 'package:fit_flex_club/src/features/authentication/presentation/pages/fit_flex_auth_log_in_page.dart';
import 'package:fit_flex_club/src/features/authentication/presentation/pages/fit_flex_auth_sign_up_page.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:fit_flex_club/src/features/authentication/presentation/bloc/authentication_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class FitFlexAuthLandingPage extends StatefulWidget {
  final bool? isUserActive;
  final bool? isUserLoggedOut;
  static const String route = '/fit-flex-landing/:flag';
  const FitFlexAuthLandingPage({
    super.key,
    this.isUserActive,
    this.isUserLoggedOut,
  });

  @override
  State<FitFlexAuthLandingPage> createState() => _FitFlexAuthLandingPageState();
}

class _FitFlexAuthLandingPageState extends State<FitFlexAuthLandingPage> {
  @override
  void initState() {
    super.initState();
    if (widget.isUserActive != null && !widget.isUserActive!) {
      WidgetsBinding.instance.addPostFrameCallback(
        (timeStamp) {
          PlatformDialog.showAlertDialog(
            context: context,
            title: "Account Inactive",
            message: "Your Account is not active!",
          );
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FitFlexTokens.ink,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Full-bleed photo hero.
          Image.asset(
            'assets/images/fit_flex_bg_wo_text.png',
            fit: BoxFit.cover,
            alignment: Alignment.center,
          ),
          // Ink scrim so the frosted panel reads cleanly against any photo.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Color(0x662D3142),
                  Color(0xE62D3142),
                ],
                stops: [0.35, 0.65, 1.0],
              ),
            ),
          ),
          // Frosted greeting panel anchored to the bottom.
          Align(
            alignment: Alignment.bottomCenter,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(FitFlexTokens.radiusHero),
              ),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: FitFlexTokens.ink.withValues(alpha: 0.62),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(FitFlexTokens.radiusHero),
                    ),
                    border: Border(
                      top: BorderSide(
                        color: FitFlexTokens.onInk.withValues(alpha: 0.10),
                      ),
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        FitFlexTokens.space24,
                        FitFlexTokens.space32,
                        FitFlexTokens.space24,
                        FitFlexTokens.space24,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            "Welcome to Fit Blitz",
                            textAlign: TextAlign.center,
                            style: FitFlexTokens.headline
                                .copyWith(color: FitFlexTokens.onInk),
                          ),
                          const SizedBox(height: FitFlexTokens.space8),
                          Text(
                            "Train smarter, track every rep, and stay on plan with your coach.",
                            textAlign: TextAlign.center,
                            style: FitFlexTokens.body
                                .copyWith(color: FitFlexTokens.onInkMuted),
                          ),
                          const SizedBox(height: FitFlexTokens.space32),
                          PlatformButton().buildButton(
                            width: double.infinity,
                            backgroundColor: FitFlexTokens.peach,
                            foregroundColor: FitFlexTokens.ink,
                            borderRadius: FitFlexTokens.radiusPill,
                            context: context,
                            type: ButtonType.primary,
                            textStyle: const TextStyle(
                              color: FitFlexTokens.ink,
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                            text: "Sign Up",
                            onPressed: () => context.push(
                                '${FitFlexAuthLandingPage.route}/${FitFlexAuthSignUpPage.route}'),
                          )!,
                          const SizedBox(height: FitFlexTokens.space12),
                          PlatformButton().buildButton(
                            width: double.infinity,
                            foregroundColor: FitFlexTokens.onInk,
                            borderRadius: FitFlexTokens.radiusPill,
                            context: context,
                            type: ButtonType.outlined,
                            border: BorderSide(
                              color: FitFlexTokens.onInk.withValues(alpha: 0.45),
                            ),
                            textStyle: const TextStyle(
                              color: FitFlexTokens.onInk,
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                            text: "Log In",
                            onPressed: () => context.push(
                                '${FitFlexAuthLandingPage.route}/${FitFlexAuthLogInPage.route}'),
                          )!,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
