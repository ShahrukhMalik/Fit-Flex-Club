import 'package:fit_flex_club/src/core/common/theme/app_tokens.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_textfields.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Small uppercase-ish field label used above every onboarding input, so the
/// auth screens read the same as the rest of the app (ink label, not the old
/// peach-on-photo label).
class AuthLabel extends StatelessWidget {
  final String text;
  const AuthLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: FitFlexTokens.space8),
      child: Text(text, style: FitFlexTokens.label),
    );
  }
}

/// A soft, token-styled wrapper for any input on the onboarding screens.
///
/// Renders an [AuthLabel] above a white, hairline-bordered `radiusMd` well that
/// turns its border peach while a descendant is focused. Use [child] to drop in
/// anything (password field, dropdown, phone field) so every row matches the
/// warm-canvas + soft-card language used across the redesigned app.
class AuthFieldShell extends StatefulWidget {
  final String label;
  final Widget child;

  /// Interior padding of the well. Compact by default so single-line fields sit
  /// on a comfortable ~48px tap target without feeling tall.
  final EdgeInsets padding;

  const AuthFieldShell({
    super.key,
    required this.label,
    required this.child,
    this.padding =
        const EdgeInsets.symmetric(horizontal: FitFlexTokens.space16, vertical: 2),
  });

  @override
  State<AuthFieldShell> createState() => _AuthFieldShellState();
}

class _AuthFieldShellState extends State<AuthFieldShell> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AuthLabel(widget.label),
        Focus(
          canRequestFocus: false,
          onFocusChange: (has) => setState(() => _focused = has),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: widget.padding,
            decoration: BoxDecoration(
              color: FitFlexTokens.card,
              borderRadius: BorderRadius.circular(FitFlexTokens.radiusMd),
              border: Border.all(
                color: _focused
                    ? FitFlexTokens.peachDeep
                    : FitFlexTokens.cardBorder,
                width: _focused ? 1.5 : 1,
              ),
            ),
            child: widget.child,
          ),
        ),
      ],
    );
  }
}

/// A basic labeled text input (name / email) in the onboarding soft-field style.
///
/// Delegates to [AppTextFields.basicTextField] so validators and the
/// iOS/Android branches stay shared — this only restyles it (ink text, no
/// underline) and drops it into an [AuthFieldShell].
class AuthField extends StatelessWidget {
  final String label;
  final String hintText;
  final TextEditingController? controller;
  final TextFieldType? fieldType;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? textInputFormatter;

  const AuthField({
    super.key,
    required this.label,
    required this.hintText,
    this.controller,
    this.fieldType,
    this.keyboardType,
    this.textInputFormatter,
  });

  @override
  Widget build(BuildContext context) {
    return AuthFieldShell(
      label: label,
      child: AppTextFields.basicTextField(
        textAlign: TextAlign.start,
        hintText: hintText,
        hintColor: FitFlexTokens.inkSoft,
        controller: controller,
        fieldType: fieldType,
        keyboardType: keyboardType,
        textInputFormatter: textInputFormatter,
        style: FitFlexTokens.body,
        // Strip the default underline / grey box — the shell owns the border.
        border: InputBorder.none,
        boxDecoration: const BoxDecoration(),
      ),
    );
  }
}

/// A labeled password input in the onboarding soft-field style.
///
/// Delegates to [AppTextFields.passwordTextField] for the obscure/validator
/// behaviour but renders its own trailing ink eye toggle so the control looks
/// the same on iOS and Android (the Cupertino field can't host a suffix), and
/// sits flush inside the [AuthFieldShell].
class AuthPasswordField extends StatelessWidget {
  final String label;
  final TextEditingController? controller;
  final bool obscureText;
  final VoidCallback onToggleVisibility;
  final String? Function(String?)? validator;

  const AuthPasswordField({
    super.key,
    required this.label,
    required this.controller,
    required this.obscureText,
    required this.onToggleVisibility,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return AuthFieldShell(
      label: label,
      child: Row(
        children: [
          Expanded(
            child: AppTextFields.passwordTextField(
              controller: controller,
              obscureText: obscureText,
              // The shell + this Row own the chrome and the eye.
              showVisibilityIcon: false,
              onToggleVisibility: onToggleVisibility,
              validator: validator,
              placeholder: "Enter your password",
              hintColor: FitFlexTokens.inkSoft,
              style: FitFlexTokens.body,
              border: InputBorder.none,
              boxDecoration: const BoxDecoration(),
            ),
          ),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onToggleVisibility,
            child: Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Icon(
                obscureText
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                color: FitFlexTokens.inkSoft,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
