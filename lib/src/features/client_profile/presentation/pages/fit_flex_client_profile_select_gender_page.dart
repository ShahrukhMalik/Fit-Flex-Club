import 'package:fit_flex_club/src/core/common/theme/app_tokens.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_button.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_dialog.dart';
import 'package:fit_flex_club/src/features/authentication/presentation/pages/fit_flex_auth_landing_page.dart';
import 'package:fit_flex_club/src/features/client_profile/presentation/pages/fit_flex_client_profile_select_age_page.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class FitFlexClientProfileSelectGenderPage extends StatefulWidget {
  static const String route = "/select-gender";
  const FitFlexClientProfileSelectGenderPage({super.key});

  @override
  State<FitFlexClientProfileSelectGenderPage> createState() =>
      _FitFlexClientProfileSelectGenderPageState();
}

class _FitFlexClientProfileSelectGenderPageState
    extends State<FitFlexClientProfileSelectGenderPage> {
  final ValueNotifier<String> selectedButton = ValueNotifier("");

  Widget _stepBar(int step, int total) {
    return Row(
      children: List.generate(
        total,
        (i) => Expanded(
          child: Container(
            height: 5,
            margin: EdgeInsets.only(right: i < total - 1 ? 6 : 0),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(3),
              color: i < step
                  ? FitFlexTokens.peach
                  : FitFlexTokens.peachTintBorder,
            ),
          ),
        ),
      ),
    );
  }

  Widget _optionCard(String value, IconData icon) {
    return ValueListenableBuilder(
      valueListenable: selectedButton,
      builder: (context, sel, _) {
        final selected = sel == value;
        return GestureDetector(
          onTap: () => selectedButton.value = value,
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: selected ? FitFlexTokens.ink : FitFlexTokens.card,
              borderRadius: BorderRadius.circular(18),
              border: selected
                  ? null
                  : Border.all(color: FitFlexTokens.cardBorder, width: 1),
            ),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: selected
                        ? FitFlexTokens.peach.withValues(alpha: 0.18)
                        : FitFlexTokens.peachTint,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    icon,
                    color: selected
                        ? FitFlexTokens.peach
                        : FitFlexTokens.peachDeep,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    value,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: selected
                          ? FitFlexTokens.onInk
                          : FitFlexTokens.ink,
                    ),
                  ),
                ),
                selected
                    ? Container(
                        width: 24,
                        height: 24,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: FitFlexTokens.peach,
                        ),
                        child: const Icon(Icons.check,
                            size: 15, color: FitFlexTokens.ink),
                      )
                    : Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: FitFlexTokens.outline, width: 1.5),
                        ),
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
    return PopScope(
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          context.go(FitFlexAuthLandingPage.route);
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      const SizedBox(height: 4),
                      _stepBar(1, 4),
                      const SizedBox(height: 24),
                      const Text(
                        "Step 1 of 4",
                        style: TextStyle(
                          color: FitFlexTokens.peachTextSoft,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        "How do you identify?",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w600,
                          color: FitFlexTokens.ink,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Padding(
                        padding: EdgeInsets.only(bottom: 26),
                        child: Text(
                          "This helps us tailor your plan and targets.",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: FitFlexTokens.inkSoft,
                          ),
                        ),
                      ),
                      _optionCard("Male", Icons.male_rounded),
                      _optionCard("Female", Icons.female_rounded),
                    ],
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    PlatformButton().buildButton(
                      foregroundColor: FitFlexTokens.redDeep,
                      backgroundColor: Colors.transparent,
                      textStyle: TextStyle(
                        color: FitFlexTokens.redDeep,
                        fontWeight: FontWeight.bold,
                      ),
                      context: context,
                      type: ButtonType.iconText,
                      icon: Icons.arrow_back_ios_new,
                      iconAlignment: IconAlignment.start,
                      text: "Previous",
                      onPressed: () => context.pop(),
                    )!,
                    PlatformButton().buildButton(
                      backgroundColor: FitFlexTokens.peach,
                      foregroundColor: FitFlexTokens.ink,
                      context: context,
                      type: ButtonType.iconText,
                      icon: Icons.arrow_forward_ios,
                      text: "Continue",
                      textStyle: TextStyle(
                        color: FitFlexTokens.ink,
                        fontWeight: FontWeight.bold,
                      ),
                      onPressed: () {
                        if (selectedButton.value.isEmpty) {
                          PlatformDialog.showAlertDialog(
                            context: context,
                            title: "Sign Up",
                            message: "Please select Gender before you proceed.",
                          );
                        } else {
                          context.push(
                            '${FitFlexClientProfileSelectGenderPage.route}/${FitFlexClientProfileSelectAgePage.route}',
                            extra: {
                              "gender": selectedButton.value,
                            },
                          );
                        }
                      },
                    )!
                  ],
                )
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AnimatedSwitch extends StatefulWidget {
  final ValueNotifier<bool> isFirstMetricSelected;
  final List<String> metrics;
  const AnimatedSwitch({
    super.key,
    required this.isFirstMetricSelected,
    required this.metrics,
  });

  @override
  // ignore: library_private_types_in_public_api
  _AnimatedSwitchState createState() => _AnimatedSwitchState();
}

class _AnimatedSwitchState extends State<AnimatedSwitch> {
  void toggleWeightUnit() {
    widget.isFirstMetricSelected.value = !widget.isFirstMetricSelected.value;
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
        valueListenable: widget.isFirstMetricSelected,
        builder: (context, isFirstMetricSelected, _) {
          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                GestureDetector(
                  onTap: toggleWeightUnit,
                  child: AnimatedContainer(
                    duration: Duration(milliseconds: 300),
                    width: 72,
                    height: 36,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(5),
                      color: Colors.grey.shade200,
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        AnimatedAlign(
                          duration: Duration(milliseconds: 300),
                          alignment: isFirstMetricSelected
                              ? Alignment.centerLeft
                              : Alignment.centerRight,
                          child: Container(
                            width: 34,
                            height: 34,
                            margin: EdgeInsets.all(1),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(5),
                              color: Colors.white,
                            ),
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8.0),
                              child: Text(
                                widget.metrics[0],
                                style: TextStyle(
                                  color: Colors.black,
                                ),
                              ),
                            ),
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8.0),
                              child: Text(
                                widget.metrics[1],
                                style: TextStyle(
                                  color: Colors.black,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        });
  }
}
