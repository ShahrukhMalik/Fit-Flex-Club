import 'package:fit_flex_club/src/core/common/theme/app_tokens.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_button.dart';
import 'package:fit_flex_club/src/features/client_profile/presentation/pages/fit_flex_client_profile_select_gender_page.dart';
import 'package:fit_flex_club/src/features/client_profile/presentation/pages/fit_flex_client_profile_select_weight_page.dart';
import 'package:fit_flex_club/src/features/client_profile/presentation/widgets/fit_flex_single_wheel_scroll_widget.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_dialog.dart';

class FitFlexClientProfileSelectAgePage extends StatefulWidget {
  final String gender;
  static const String route = "select-age";
  const FitFlexClientProfileSelectAgePage({
    super.key,
    required this.gender,
  });

  @override
  State<FitFlexClientProfileSelectAgePage> createState() =>
      _FitFlexClientProfileSelectAgePageState();
}

class _FitFlexClientProfileSelectAgePageState
    extends State<FitFlexClientProfileSelectAgePage> {
  final ValueNotifier<String> ageSelected = ValueNotifier<String>("--");
  final FixedExtentScrollController fixedExtentScrollController =
      FixedExtentScrollController(initialItem: 0);
  @override
  Widget build(BuildContext context) {
    final double height = MediaQuery.of(context).size.height;
    return PopScope(
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          context.go(FitFlexClientProfileSelectGenderPage.route);
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      const SizedBox(height: 4),
                      Row(
                        children: List.generate(
                          4,
                          (i) => Expanded(
                            child: Container(
                              height: 5,
                              margin: EdgeInsets.only(right: i < 3 ? 6 : 0),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(3),
                                color: i < 2
                                    ? FitFlexTokens.peach
                                    : FitFlexTokens.peachTintBorder,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        "Step 2 of 4",
                        style: TextStyle(
                          color: FitFlexTokens.peachTextDeep,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        "What is your age?",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w600,
                          color: FitFlexTokens.ink,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Padding(
                        padding: EdgeInsets.only(bottom: 20),
                        child: Text(
                          "This is used in getting personlized results and plans",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: FitFlexTokens.inkSoft,
                          ),
                        ),
                      ),
                      ValueListenableBuilder(
                        valueListenable: ageSelected,
                        builder: (context, age, _) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 25),
                            child: Text(
                              age == '--' ? "--" : "$age yrs",
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          );
                        },
                      ),
                      SizedBox(
                        height: height * 0.4,
                        child: FitFlexSingleWheelScrollWidget(
                          controller: fixedExtentScrollController,
                          selectedValue: ageSelected,
                          maxCount: 149,
                        ),
                      ),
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
                      textStyle: TextStyle(
                        color: FitFlexTokens.ink,
                        fontWeight: FontWeight.bold,
                      ),
                      text: "Continue",
                      onPressed: () {
                        if (ageSelected.value == '--') {
                          PlatformDialog.showAlertDialog(
                            context: context,
                            title: "Select Age",
                            message: "Please select your age to continue.",
                          );
                          return;
                        }
                        context.push(
                          '${FitFlexClientProfileSelectGenderPage.route}/${FitFlexClientProfileSelectAgePage.route}/${FitFlexClientProfileSelectWeightPage.route}',
                          extra: {
                            "gender": widget.gender,
                            "age": ageSelected.value,
                          },
                        );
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
