import 'package:fit_flex_club/src/core/common/theme/app_tokens.dart';
// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'dart:ui' show ImageFilter;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:fit_flex_club/src/features/authentication/presentation/widgets/settings_bottomsheet.dart';
import 'package:fit_flex_club/src/features/broadcast/presentation/widgets/announcement_image_widget.dart';
import 'package:fit_flex_club/src/features/client_profile/presentation/widgets/trainer_image_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:fit_flex_club/src/core/common/services/service_locator.dart';
import 'package:fit_flex_club/src/core/common/theme/basic_theme.dart';
import 'package:fit_flex_club/src/core/common/widgets/platfom_loader.dart';
import 'package:fit_flex_club/src/core/common/widgets/fit_flex_skeleton.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_button.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_dialog.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_dropdown.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_textfields.dart';
import 'package:fit_flex_club/src/features/authentication/presentation/bloc/authentication_bloc.dart';
import 'package:fit_flex_club/src/features/client_management/domain/entities/client_weight_entity.dart';
import 'package:fit_flex_club/src/features/client_management/presentation/pages/fit_flex_client_assigned_workout_plan_page.dart';
import 'package:fit_flex_club/src/features/client_profile/data/models/client_model.dart';
import 'package:fit_flex_club/src/features/client_profile/domain/entities/client_entity.dart';
import 'package:fit_flex_club/src/features/client_profile/presentation/bloc/client_profile_bloc.dart';
import 'package:fit_flex_club/src/features/client_profile/presentation/clientweights/clientweights_cubit.dart';
import 'package:fit_flex_club/src/features/client_profile/presentation/getclientweights/getclientweights_cubit.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/workout_plan_model.dart';
import 'package:fit_flex_club/src/features/workout_management/presentation/bloc/workout_management_bloc.dart';

// class FitFlexClientProfilePage extends StatefulWidget {
//   static const String route = "/fit-flex-client-profile";
//   const FitFlexClientProfilePage({super.key});

//   @override
//   State<FitFlexClientProfilePage> createState() =>
//       _FitFlexClientProfilePageState();
// }

// class _FitFlexClientProfilePageState extends State<FitFlexClientProfilePage> {
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       body: Placeholder(),
//     );
//   }
// }

/// A consistent section title for the home page — a small peach accent bar
/// followed by the section label, matching the section rhythm used across the
/// workout screens.
class _HomeSectionHeader extends StatelessWidget {
  final String label;
  const _HomeSectionHeader({required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 18,
            decoration: BoxDecoration(
              color: FitFlexTokens.peach,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),
          Text(label, style: FitFlexTokens.titleSm),
        ],
      ),
    );
  }
}

class WorkoutPlanWidget extends StatefulWidget {
  final WorkoutPlanModel? workoutPlan;
  const WorkoutPlanWidget({super.key, this.workoutPlan});

  @override
  _WorkoutPlanWidgetState createState() => _WorkoutPlanWidgetState();
}

class _WorkoutPlanWidgetState extends State<WorkoutPlanWidget> {
  final bool _isDetailsVisible = false; // To toggle dropdown visibility

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: BlocBuilder<ClientProfileBloc, ClientProfileState>(
        builder: (context, state) {
          if (state is ClientProfileLoading) {
            return const _ProgramCardSkeleton();
          }
          if (state is GetProfileComplete) {
            final client = state.entity;
            final hasPlan = client.currentWorkoutPlanName != null;
            if (!hasPlan) {
              return Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: FitFlexTokens.card,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: FitFlexTokens.cardBorder),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: FitFlexTokens.neutralSurface,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.fitness_center_rounded,
                        color: FitFlexTokens.inkSoft,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text('No program yet', style: FitFlexTokens.titleSm),
                          SizedBox(height: 4),
                          Text(
                            'Your trainer will assign one soon',
                            style: FitFlexTokens.caption,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }
            return GestureDetector(
              onTap: () {
                context.push(
                  '${FitFlexClientProfilePage.route}/${FitFlexClientAssignedWorkoutPlanPage.route}',
                  extra: {'workoutPlan': widget.workoutPlan},
                );
              },
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: FitFlexTokens.ink,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: FitFlexTokens.softShadow,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        color: FitFlexTokens.peach.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.fitness_center_rounded,
                        color: FitFlexTokens.peach,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'CURRENT PROGRAM',
                            style: FitFlexTokens.overline
                                .copyWith(color: FitFlexTokens.peach),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            client.currentWorkoutPlanName!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: FitFlexTokens.titleSm
                                .copyWith(color: FitFlexTokens.onInk),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: const [
                              Icon(Icons.bolt_rounded,
                                  size: 14, color: FitFlexTokens.peach),
                              SizedBox(width: 4),
                              Text(
                                'Tap to open your plan',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: FitFlexTokens.onInkMuted,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      width: 46,
                      height: 46,
                      decoration: const BoxDecoration(
                        color: FitFlexTokens.peach,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.play_arrow_rounded,
                        color: FitFlexTokens.ink,
                        size: 26,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }
          return const _ProgramCardSkeleton();
        },
      ),
    );
  }

  // Helper method to build workout details
  Widget _buildWorkoutDetail({
    required IconData icon,
    required String title,
    required String value,
    required Color color,
  }) {
    return Column(
      children: [
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(25),
          ),
          child: Icon(
            icon,
            color: color,
            size: 28,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          title,
          style: TextStyle(
            fontSize: 14,
            color: FitFlexTokens.ink,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            color: FitFlexTokens.ink.withValues(alpha: 0.8),
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

// const Color primaryColor = Color(0xFFFFCD7C); // Light Amber
// const Color coolTeal = Color(0xFF00B3B8); // Secondary
// const Color softBlue = Color(0xFF8BB7D9); // Tertiary
// const Color warmBeige = Color(0xFFF1E6D4); // Background
// const Color offWhite = Color(0xFFF4F4F4); // Surface
// const Color vibrantCoral = Color(0xFFFF6F61); // Error
// const Color goldenYellow = Color(0xFFFFBC00); // Outline
// const Color deepNavyBlue = Color(0xFF1A2A3D);

class WeightGraphPainter extends CustomPainter {
  final Color lineColor;
  final Color pointColor;
  final List<ClientWeightEntity> entries;

  WeightGraphPainter({
    required this.lineColor,
    required this.pointColor,
    required this.entries,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (entries.isEmpty) return;

    const topInset = 34.0;
    const bottomInset = 16.0;
    const sideInset = 10.0;
    final chartH = size.height - topInset - bottomInset;
    final chartW = size.width - sideInset * 2;
    final n = entries.length;

    double minWeight =
        entries.map((e) => e.weightInKg).reduce((a, b) => math.min(a, b));
    double maxWeight =
        entries.map((e) => e.weightInKg).reduce((a, b) => math.max(a, b));
    if (maxWeight == minWeight) {
      minWeight -= 1.0;
      maxWeight += 1.0;
    }
    final pad = (maxWeight - minWeight) * 0.15;
    minWeight -= pad;
    maxWeight += pad;

    Offset pointAt(int i) {
      final x = sideInset + (n == 1 ? chartW / 2 : i * chartW / (n - 1));
      final t = (entries[i].weightInKg - minWeight) / (maxWeight - minWeight);
      final y = topInset + (1 - t) * chartH;
      return Offset(x, y);
    }

    // Smooth curve through the points.
    final path = Path();
    for (int i = 0; i < n; i++) {
      final p = pointAt(i);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        final prev = pointAt(i - 1);
        final cx1 = prev.dx + (p.dx - prev.dx) / 2;
        final cx2 = p.dx - (p.dx - prev.dx) / 2;
        path.cubicTo(cx1, prev.dy, cx2, p.dy, p.dx, p.dy);
      }
    }

    // Warm area fill under the curve.
    final fillPath = Path.from(path)
      ..lineTo(pointAt(n - 1).dx, size.height)
      ..lineTo(pointAt(0).dx, size.height)
      ..close();
    final fillPaint = Paint()
      ..style = PaintingStyle.fill
      ..shader = ui.Gradient.linear(
        Offset(0, topInset),
        Offset(0, size.height),
        [
          FitFlexTokens.peach.withValues(alpha: 0.30),
          FitFlexTokens.peach.withValues(alpha: 0.02),
        ],
      );
    canvas.drawPath(fillPath, fillPaint);

    // The line.
    final linePaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, linePaint);

    // Faint markers on every point.
    final dotFaint = Paint()..color = lineColor.withValues(alpha: 0.25);
    for (int i = 0; i < n - 1; i++) {
      canvas.drawCircle(pointAt(i), 2.5, dotFaint);
    }

    // Highlight the latest point with a haloed dot.
    final last = pointAt(n - 1);
    canvas.drawCircle(last, 7, Paint()..color = FitFlexTokens.surface);
    canvas.drawCircle(last, 4.5, Paint()..color = pointColor);

    // Value pill above the latest point.
    final tp = TextPainter(
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
      text: TextSpan(
        text: '${entries[n - 1].weightInKg.toStringAsFixed(1)} kg',
        style: const TextStyle(
          color: FitFlexTokens.onInk,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    )..layout();
    final pillW = tp.width + 18;
    final pillH = tp.height + 10;
    double pillX = (last.dx - pillW / 2).clamp(0.0, size.width - pillW);
    final pillTop = (last.dy - 14 - pillH).clamp(0.0, size.height);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(pillX, pillTop, pillW, pillH),
        const Radius.circular(9),
      ),
      Paint()..color = FitFlexTokens.ink,
    );
    tp.paint(canvas, Offset(pillX + 9, pillTop + 5));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// Don't forget to add the ClientWeightEntity class if you haven't already:

class WeightTrackerScreen extends StatefulWidget {
  final String initialClientWeight;
  final bool showAddButton;
  final String clientId;
  final String clientName;
  const WeightTrackerScreen({
    super.key,
    required this.initialClientWeight,
    this.showAddButton = true,
    required this.clientId,
    required this.clientName,
  });

  @override
  State<WeightTrackerScreen> createState() => _WeightTrackerScreenState();
}

class _WeightTrackerScreenState extends State<WeightTrackerScreen> {
  final TextEditingController weightController = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final ValueNotifier<Map<String, dynamic>> weightDifferenceInfo =
      ValueNotifier({});
  final ValueNotifier<bool> isWeightConfirmed = ValueNotifier(false);
  ValueNotifier<List<ClientWeightEntity>?> weights = ValueNotifier(null);

  /// Validates a body-weight entry (in kg). Rejects empty, non-numeric,
  /// zero/negative, and physiologically implausible (extreme) values.
  static String? _validateWeightKg(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'Please enter your weight';
    }
    final weight = double.tryParse(text);
    if (weight == null) {
      return 'Enter a valid number';
    }
    if (weight <= 0) {
      return 'Weight must be greater than 0';
    }
    if (weight > 500) {
      return 'Enter a weight below 500 kg';
    }
    return null;
  }

  bool _allowToAddWeight() {
    if ((weights.value?.isEmpty ?? true)) return true;
    final weightWithTodaysDate = weights.value?.any(
      (element) {
        final todaysDate = DateTime.now();
        final weightDate =
            DateTime.fromMillisecondsSinceEpoch(element.timeStamp);
        return (weightDate.year == todaysDate.year &&
            weightDate.month == todaysDate.month &&
            weightDate.day == todaysDate.day);
      },
    );
    return !(weightWithTodaysDate ?? false);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      margin: !widget.showAddButton
          ? const EdgeInsets.only(left: 10, right: 10)
          : const EdgeInsets.only(left: 16, right: 16),
      decoration: BoxDecoration(
        color: FitFlexTokens.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: FitFlexTokens.cardBorder, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Section
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Current weight',
                      style: TextStyle(
                        fontSize: 13,
                        color: FitFlexTokens.inkSoft,
                      ),
                    ),
                    const SizedBox(height: 2),
                    ValueListenableBuilder(
                        valueListenable: weightDifferenceInfo,
                        builder: (context, weight, _) {
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Text(
                                weight['currentWeight'] ??
                                    widget.initialClientWeight,
                                style: const TextStyle(
                                  color: FitFlexTokens.ink,
                                  fontSize: 30,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Text(
                                'kg',
                                style: TextStyle(
                                  color: FitFlexTokens.peachTextDeep,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (weight['difference'] != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: FitFlexTokens.coralTint,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (weight['icon'] != null)
                                        Icon(
                                          weight['icon'] ?? Icons.add,
                                          color: FitFlexTokens.coralTextDeep,
                                          size: 14,
                                        ),
                                      const SizedBox(width: 2),
                                      Text(
                                        '${weight['difference'] ?? ''} (${weight['percentage'] ?? ''}%)',
                                        style: const TextStyle(
                                          color: FitFlexTokens.coralTextDeep,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          );
                        }),
                  ],
                ),
              ),
              if (widget.showAddButton)
                GestureDetector(
                  onTap: () => _allowToAddWeight()
                      ? PlatformDialog.showCustomDialog(
                          barrierDismissible: false,
                          context: context,
                          title: "Log your weight",
                          actions: [
                            PlatformButton().buildButton(
                              context: context,
                              onPressed: () => context.pop(),
                              text: "Close",
                              type: ButtonType.text,
                              backgroundColor: FitFlexTokens.peach,
                              textStyle: TextStyle(
                                color: FitFlexTokens.ink,
                                fontWeight: FontWeight.bold,
                              ),
                            )!,
                            ValueListenableBuilder(
                              valueListenable: isWeightConfirmed,
                              builder: (context, weightConfirmed, _) {
                                return BlocProvider(
                                  create: (context) =>
                                      getIt<ClientweightsCubit>(),
                                  child: BlocConsumer<ClientweightsCubit,
                                      ClientweightsState>(
                                    builder: (context, state) {
                                      if (state is ClientweightsLoading) {
                                        return Center(
                                          child: Padding(
                                            padding: const EdgeInsets.all(8.0),
                                            child: PlatformLoader().buildLoader(
                                              type: LoaderType.circular,
                                              size: 20,
                                            ),
                                          ),
                                        );
                                      }
                                      return PlatformButton().buildButton(
                                        context: context,
                                        type: ButtonType.primary,
                                        backgroundColor:
                                            FitFlexTokens.peach,
                                        textStyle: TextStyle(
                                          color: FitFlexTokens.ink,
                                          fontWeight: FontWeight.bold,
                                        ),
                                        text: 'Submit',
                                        onPressed: !weightConfirmed
                                            ? null
                                            : () {
                                                if (!(_formKey.currentState
                                                        ?.validate() ??
                                                    false)) {
                                                  return;
                                                }
                                                final weightInKg =
                                                    double.tryParse(
                                                        weightController.text
                                                            .trim());
                                                if (weightInKg == null) {
                                                  return;
                                                }
                                                context
                                                    .read<ClientweightsCubit>()
                                                    .addClientWeight(
                                                      ClientWeightEntity(
                                                        clientId:
                                                            getIt<FirebaseAuth>()
                                                                .currentUser!
                                                                .uid,
                                                        timeStamp: DateTime.now()
                                                            .millisecondsSinceEpoch,
                                                        weightInKg: weightInKg,
                                                        weightInLb:
                                                            convertKgToLbDouble(
                                                                weightInKg),
                                                      ),
                                                    );
                                              },
                                      )!;
                                    },
                                    listener: (context, state) {
                                      if (state is ClientweightsComplete) {
                                        context
                                            .read<GetclientweightsCubit>()
                                            .getClientWeights(widget.clientId);
                                        context.pop();
                                        weightController.clear();
                                      }
                                    },
                                  ),
                                );
                              },
                            ),
                          ],
                          content: SingleChildScrollView(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Enter today's weight to keep your "
                                  "progress up to date.",
                                  style: FitFlexTokens.caption,
                                ),
                                const SizedBox(height: 16),
                                Form(
                                  key: _formKey,
                                  child: AppTextFields.prefixSuffixTextField(
                                    controller: weightController,
                                    labelText: 'Weight',
                                    filledColor: FitFlexTokens.peachTint,
                                    keyboardType:
                                        TextInputType.numberWithOptions(
                                            decimal: true),
                                    validator: _validateWeightKg,
                                    style: const TextStyle(
                                      color: FitFlexTokens.ink,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    suffix: const Padding(
                                      padding: EdgeInsets.only(right: 14),
                                      child: Text(
                                        'kg',
                                        style: TextStyle(
                                          color: FitFlexTokens.peachTextDeep,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                ValueListenableBuilder(
                                    valueListenable: isWeightConfirmed,
                                    builder: (context, weightConfirmed, _) {
                                      return GestureDetector(
                                        onTap: () => isWeightConfirmed.value =
                                            !isWeightConfirmed.value,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 12, vertical: 10),
                                          decoration: BoxDecoration(
                                            color: weightConfirmed
                                                ? FitFlexTokens.peachTint
                                                : FitFlexTokens.card,
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            border: Border.all(
                                              color: weightConfirmed
                                                  ? FitFlexTokens.peachTintBorder
                                                  : FitFlexTokens.cardBorder,
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              Container(
                                                height: 22,
                                                width: 22,
                                                alignment: Alignment.center,
                                                decoration: BoxDecoration(
                                                  borderRadius:
                                                      BorderRadius.circular(7),
                                                  color: weightConfirmed
                                                      ? FitFlexTokens.peach
                                                      : Colors.transparent,
                                                  border: Border.all(
                                                    color: weightConfirmed
                                                        ? FitFlexTokens.peach
                                                        : FitFlexTokens.outline,
                                                    width: 1.5,
                                                  ),
                                                ),
                                                child: weightConfirmed
                                                    ? const Icon(
                                                        Icons.check_rounded,
                                                        size: 15,
                                                        color:
                                                            FitFlexTokens.ink,
                                                      )
                                                    : null,
                                              ),
                                              const SizedBox(width: 10),
                                              const Expanded(
                                                child: Text(
                                                  'Confirm the weight to submit.',
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    color: FitFlexTokens.ink,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                          )
                      : PlatformDialog.showAlertDialog(
                          context: context,
                          title: "Weight Tracker",
                          message: "You've already added for today.",
                        ),
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: FitFlexTokens.peach,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: FitFlexTokens.peach.withValues(alpha: 0.40),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.add_rounded,
                      color: FitFlexTokens.ink,
                      size: 24,
                    ),
                  ),
                ),
            ],
          ),
          WeightTrackerGraph(
            weightDifferenceInfo: weightDifferenceInfo,
            weights: weights,
            clientId: widget.clientId,
          )
        ],
      ),
    );
  }
}

// ClientWeightEntity class
Widget _buildStatItem(String label, String value, String unit) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: TextStyle(
          color: FitFlexTokens.ink,
          fontSize: 14,
        ),
      ),
      const SizedBox(height: 4),
      Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(
            value,
            style: TextStyle(
              color: FitFlexTokens.red,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            unit,
            style: TextStyle(
              color: FitFlexTokens.coral,
              fontSize: 12,
            ),
          ),
        ],
      ),
    ],
  );
}

// WeightTrackerGraph Widget
class WeightTrackerGraph extends StatefulWidget {
  final ValueNotifier<Map<String, dynamic>> weightDifferenceInfo;
  final ValueNotifier<List<ClientWeightEntity>?> weights;
  final String clientId;

  const WeightTrackerGraph({
    super.key,
    required this.weightDifferenceInfo,
    required this.weights,
    required this.clientId,
  });

  @override
  State<WeightTrackerGraph> createState() => _WeightTrackerGraphState();
}

class _WeightTrackerGraphState extends State<WeightTrackerGraph> {
  final ValueNotifier<List<ClientWeightEntity>?> currentWeights =
      ValueNotifier(null);
  List<ClientWeightEntity>? _originalWeights;
  late final List<Map<String, String>> _lastFourMonths;
  late Map<String, String> _selectedMonth;

  // Map<String, dynamic> weightDifferenceInfo = {};

  void calculateWeightDifference() {
    if (currentWeights.value != null &&
        ((currentWeights.value?.length ?? 0) >= 2)) {
      // Get the last two weights
      final lastWeight = currentWeights.value!.last.weightInKg;
      final secondLastWeight =
          currentWeights.value![currentWeights.value!.length - 2].weightInKg;

      // Calculate the difference
      final difference = lastWeight - secondLastWeight;

      // Calculate percentage change
      final percentageChange = (difference / secondLastWeight) * 100;

      // Determine the icon
      final icon = difference >= 0 ? Icons.arrow_upward : Icons.arrow_downward;

      // Update the map
      widget.weightDifferenceInfo.value = {
        'currentWeight': lastWeight.toStringAsFixed(2),
        'icon': icon,
        'difference': difference
            .abs()
            .toStringAsFixed(2), // Show absolute value for difference
        'percentage': percentageChange
            .abs()
            .toStringAsFixed(2), // Show absolute value for percentage
      };
    } else {
      // If there are not enough weights, reset the map
      widget.weightDifferenceInfo.value = {};
    }
  }

  @override
  void initState() {
    super.initState();
    context.read<GetclientweightsCubit>().getClientWeights(widget.clientId);

// Example: Adding a listener to recalculate when weights change
    currentWeights.addListener(() {
      calculateWeightDifference();
    });

    final now = DateTime.now();

    final List<Map<String, String>> lastFourMonths = List.generate(
      4,
      (index) {
        final date = DateTime(now.year, now.month - index, 1);
        final key = "${date.month.toString().padLeft(2, '0')}-${date.year}";
        final value =
            "${_monthAbbreviation(date.month)}-${date.year.toString().substring(2)}";
        return {key: value};
      },
    );

    // Set default selection and filter weights
    _lastFourMonths = lastFourMonths;
    _selectedMonth = lastFourMonths.first;
    _filterWeights(_selectedMonth);
  }

  String _monthAbbreviation(int month) {
    const monthNames = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return monthNames[month - 1];
  }

  void _filterWeights(Map<String, String> monthYear) {
    final monthYearParts = monthYear.keys.first.split('-');
    final selectedMonth = int.parse(monthYearParts[0]);
    final selectedYear = int.parse(monthYearParts[1]);

    final filteredWeights = _originalWeights?.where((entry) {
      final entryDate = DateTime.fromMillisecondsSinceEpoch(entry.timeStamp);
      return entryDate.month == selectedMonth && entryDate.year == selectedYear;
    }).toList();

    currentWeights.value = filteredWeights;
  }

  ValueNotifier<bool> isLoading = ValueNotifier(false);

  @override
  Widget build(BuildContext context) {
    return BlocListener<GetclientweightsCubit, GetclientweightsState>(
      listener: (context, state) {
        if (state is GetclientweightsLoading) {
          isLoading.value = true;
          currentWeights.value = null;
          _originalWeights = null;
        }
        if (state is GetclientweightsComplete) {
          print('State emitted at UI : '
              "${DateTime.now().millisecondsSinceEpoch}");
          currentWeights.value = state.weights;
          widget.weights.value = state.weights;
          isLoading.value = false;
          Future.delayed(
            Durations.short1,
            () {
              _originalWeights = state.weights;
            },
          );
          setState(() {});
        }
      },
      child: ValueListenableBuilder(
        valueListenable: currentWeights,
        builder: (context, value, child) {
          if (value == null) {
            return ValueListenableBuilder(
              valueListenable: isLoading,
              builder: (context, ifLoading, child) {
                if (ifLoading) {
                  print('UI Loading: '
                      "${DateTime.now().millisecondsSinceEpoch}");
                  return SizedBox(
                    width: double.maxFinite,
                    height: 200,
                    child: Center(
                      child: CircularProgressIndicator(
                        color: FitFlexTokens.peachDeep,
                      ),
                    ),
                  );
                } else {
                  print('UI Loading stopped: '
                      "${DateTime.now().millisecondsSinceEpoch}");
                  return SizedBox(
                    width: double.maxFinite,
                    height: 200,
                    child: WeightLoaderAnimation(),
                  );
                }
              },
            );
          } else {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 16),
                Text(
                  'Weight tracker for the last 4 months.',
                  style: FitFlexTokens.caption,
                ),
                const SizedBox(height: 8),
                PlatformSpecificDropdown(
                  borderColor: FitFlexTokens.cardBorder,
                  downArrowColor: FitFlexTokens.ink,
                  selectedOptionColor: FitFlexTokens.ink,
                  leadingIcon: Icons.calendar_month_rounded,
                  pickerTitle: "Month",
                  onTap: (value) {
                    context.pop();
                  },
                  initialValue: _selectedMonth,
                  options: _lastFourMonths,
                  onChanged: (selected) {
                    setState(() {
                      _selectedMonth = selected;
                      _filterWeights(_selectedMonth);
                    });
                  },
                ),
                if (value.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 28),
                    child: Center(
                      child: Text(
                        'No weight tracking available for this month.',
                        style: FitFlexTokens.caption,
                      ),
                    ),
                  )
                else if ((value.length == 1))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 28),
                    child: Center(
                      child: Text(
                        'Update your weight weekly to track the progress.',
                        style: FitFlexTokens.caption,
                      ),
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(4, 8, 4, 4),
                      decoration: BoxDecoration(
                        color: FitFlexTokens.canvas,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: FitFlexTokens.cardBorder),
                      ),
                      child: SizedBox(
                        height: 200,
                        child: CustomPaint(
                          painter: WeightGraphPainter(
                            entries: value,
                            lineColor: FitFlexTokens.ink,
                            pointColor: FitFlexTokens.peachDeep,
                          ),
                          size: Size.infinite,
                        ),
                      ),
                    ),
                  ),
              ],
            );
          }
        },
      ),
    );
  }
}

class WorkoutActionButton extends StatefulWidget {
  final VoidCallback onTap;

  const WorkoutActionButton({
    super.key,
    required this.onTap,
  });

  @override
  State<WorkoutActionButton> createState() => _WorkoutActionButtonState();
}

class _WorkoutActionButtonState extends State<WorkoutActionButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat(reverse: true);

    _glowAnimation = Tween<double>(
      begin: 0.5,
      end: 1.5,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: SizedBox(
        width: 84,
        height: 84,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Soft breathing pulse ring (the "flash" animation, refined).
            AnimatedBuilder(
              animation: _glowAnimation,
              builder: (context, child) {
                final t = (_glowAnimation.value - 0.5).clamp(0.0, 1.0);
                return Container(
                  width: 60 + t * 24,
                  height: 60 + t * 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: FitFlexTokens.peach.withValues(alpha: 0.28 * (1 - t)),
                  ),
                );
              },
            ),
            // The start button itself.
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: FitFlexTokens.peach,
                border: Border.all(color: FitFlexTokens.surface, width: 3),
                boxShadow: [
                  BoxShadow(
                    color: FitFlexTokens.peach.withValues(alpha: 0.45),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: const Icon(
                Icons.bolt,
                color: FitFlexTokens.ink,
                size: 28,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FitFlexClientProfilePage extends StatefulWidget {
  static const String route = "/fit-flex-client-profile";

  const FitFlexClientProfilePage({super.key});

  @override
  State<FitFlexClientProfilePage> createState() =>
      _FitFlexClientProfilePageState();
}

class _FitFlexClientProfilePageState extends State<FitFlexClientProfilePage> {
  ValueNotifier<WorkoutPlanModel?> workoutPlanModel = ValueNotifier(null);
  ValueNotifier<ClientEntity?> clientValue = ValueNotifier(null);
  @override
  void initState() {
    super.initState();
    // context.read<GetexercisesCubit>().getExercises();
    context.read<ClientProfileBloc>().add(GetClientByIdEvent(clientId: null));
    // context.read<GetclientweightsCubit>().getClientWeights();
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning,';
    if (hour < 17) return 'Good afternoon,';
    return 'Good evening,';
  }

  @override
  Widget build(BuildContext context) {
    final double height = MediaQuery.of(context).size.height;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light, // Android: white icons
        statusBarBrightness: Brightness.dark, // iOS: white icons
      ),
      child: Scaffold(
      backgroundColor: FitFlexTokens.surface,
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Header Section
            Stack(
              clipBehavior: Clip.none,
              children: [
                // Coach photo fills the header (the main component).
                SizedBox(
                  height: height * 0.3,
                  width: double.infinity,
                  child: ClipRRect(
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(32),
                      bottomRight: Radius.circular(32),
                    ),
                    child: BlocBuilder<ClientProfileBloc, ClientProfileState>(
                      builder: (context, state) {
                        if (state is GetProfileComplete) {
                          return TrainerImageWidget(
                            mediaUrl: state.entity.trainerImageUrl,
                            fit: BoxFit.cover,
                          );
                        }
                        return Image.asset(
                          'assets/images/fit_flex_logo.png',
                          fit: BoxFit.cover,
                        );
                      },
                    ),
                  ),
                ),
                // Legibility scrim over the photo.
                Container(
                  height: height * 0.3,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.0, 0.28, 0.5, 1.0],
                      colors: [
                        FitFlexTokens.ink.withValues(alpha: 0.55),
                        Colors.transparent,
                        Colors.transparent,
                        FitFlexTokens.ink.withValues(alpha: 0.92),
                      ],
                    ),
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(32),
                      bottomRight: Radius.circular(32),
                    ),
                  ),
                ),
                // Content layered over the photo.
                SizedBox(
                  height: height * 0.3,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 16, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(height: height * .045),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                color: FitFlexTokens.ink.withValues(alpha: 0.45),
                                shape: BoxShape.circle,
                              ),
                              child: PlatformButton().buildButton(
                                context: context,
                                type: ButtonType.icon,
                                icon: Icons.settings,
                                foregroundColor: FitFlexTokens.peachSoft,
                                text: "",
                                onPressed: () =>
                                    showAccountOptionsBottomSheet(context),
                              )!,
                            ),
                          ],
                        ),
                        const Spacer(),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 20),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth:
                                  MediaQuery.of(context).size.width * 0.72,
                            ),
                            child: ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                              child: Container(
                                padding: const EdgeInsets.fromLTRB(
                                    14, 10, 16, 12),
                                decoration: BoxDecoration(
                                  color: FitFlexTokens.ink
                                      .withValues(alpha: 0.42),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: FitFlexTokens.onInk
                                        .withValues(alpha: 0.12),
                                  ),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _greeting(),
                                      style: const TextStyle(
                                        color: FitFlexTokens.peach,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    BlocConsumer<ClientProfileBloc,
                                        ClientProfileState>(
                                      listener: (context, state) {
                                        if (state is GetProfileComplete) {
                                          clientValue.value = state.entity;
                                          context
                                              .read<GetclientweightsCubit>()
                                              .getClientWeights(
                                                  getIt<FirebaseAuth>()
                                                      .currentUser
                                                      ?.uid);
                                        }
                                      },
                                      builder: (context, state) {
                                        if (state is GetProfileComplete) {
                                          return Text(
                                            state.entity.username ?? "User",
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: FitFlexTokens.onInk,
                                              fontSize: 26,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          );
                                        }
                                        return const SizedBox(height: 32);
                                      },
                                    ),
                                    const SizedBox(height: 14),
                                    // Coach identity — a peach accent bar leads
                                    // the eye down from the greeting to who is
                                    // pictured in the hero.
                                    BlocBuilder<ClientProfileBloc,
                                        ClientProfileState>(
                                      builder: (context, state) {
                                        final coachName =
                                            state is GetProfileComplete
                                                ? state.entity.trainerName
                                                : null;
                                        return Row(
                                          mainAxisSize: MainAxisSize.min,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.center,
                                          children: [
                                            Container(
                                              width: 3,
                                              height: 34,
                                              decoration: BoxDecoration(
                                                color: FitFlexTokens.peach,
                                                borderRadius:
                                                    BorderRadius.circular(2),
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Flexible(
                                              child: Column(
                                                mainAxisSize: MainAxisSize.min,
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  const Text(
                                                    'YOUR COACH',
                                                    style: TextStyle(
                                                      color: FitFlexTokens.peach,
                                                      fontSize: 10,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      letterSpacing: 1.2,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    (coachName != null &&
                                                            coachName.isNotEmpty)
                                                        ? coachName
                                                        : 'Getting assigned…',
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      color: FitFlexTokens.onInk,
                                                      fontSize: 15,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const _HomeSectionHeader(label: 'Your program'),
            // Workout Plan Tile

            BlocListener<WorkoutManagementBloc, WorkoutManagementState>(
              listener: (context, state) {
                if (state is GetWorkoutPlansForClientLoading) {
                  // PlatformDialog.showLoadingDialog(
                  //   context: context,
                  //   message: "Fetching workout plan details for you...",
                  // );
                }

                if (state is GetWorkoutPlansForClientComplete) {
                  // workoutPlanModel.value = state.workoutPlan;
                  // context.pop();
                }
              },
              child: ValueListenableBuilder(
                valueListenable: workoutPlanModel,
                builder: (context, workoutPlan, _) {
                  return WorkoutPlanWidget(
                    workoutPlan: workoutPlan,
                  );
                },
              ),
            ),
            const SizedBox(height: 28),
            const _HomeSectionHeader(label: 'Your progress'),
            ValueListenableBuilder(
              valueListenable: clientValue,
              builder: (context, client, _) {
                if (client != null) {
                  return WeightTrackerScreen(
                    initialClientWeight: client.weightInKg.toString(),
                    clientId: getIt<FirebaseAuth>().currentUser!.uid,
                    clientName: '',
                  );
                } else {
                  return const _WeightCardSkeleton();
                }
              },
            ),
            SizedBox(
              height: 120,
            )
          ],
        ),
      ),
      ),
    );
  }
}

// Custom Painter for Graph
// class WeightGraphPainter extends CustomPainter {
//   final List<double> points;
//   final Color lineColor;
//   final Color pointColor;

//   WeightGraphPainter({
//     required this.points,
//     required this.lineColor,
//     required this.pointColor,
//   });

//   @override
//   void paint(Canvas canvas, Size size) {
//     final paint = Paint()
//       ..color = lineColor
//       ..strokeWidth = 4
//       ..style = PaintingStyle.stroke;

//     final pointPaint = Paint()..color = pointColor;

//     final path = Path();
//     final step = size.width / (points.length - 1);

//     for (int i = 0; i < points.length; i++) {
//       final x = i * step;
//       final y = size.height - (points[i] / 100 * size.height);
//       if (i == 0) {
//         path.moveTo(x, y);
//       } else {
//         path.lineTo(x, y);
//       }
//       canvas.drawCircle(Offset(x, y), 6, pointPaint);
//     }

//     canvas.drawPath(path, paint);
//   }

//   @override
//   bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
// }

class WeightLoaderAnimation extends StatefulWidget {
  const WeightLoaderAnimation({super.key});

  @override
  _WeightLoaderAnimationState createState() => _WeightLoaderAnimationState();
}

class _WeightLoaderAnimationState extends State<WeightLoaderAnimation>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: LoaderPainter(
        animation: _controller,
        colorScheme: globalColorScheme,
      ),
      child: const SizedBox.expand(),
    );
  }
}

class LoaderPainter extends CustomPainter {
  final Animation<double> animation;
  final ColorScheme colorScheme;

  LoaderPainter({required this.animation, required this.colorScheme})
      : super(repaint: animation);

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..shader = LinearGradient(
        colors: [
          colorScheme.primary,
          colorScheme.secondary,
          colorScheme.tertiary,
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    final double radius = size.shortestSide * 0.15;
    final double progress = animation.value * 2 * 3.14159;
    final Offset center = Offset(size.width / 2, size.height / 2);

    // Draw spinning circle
    final Offset circleOffset = Offset(
      center.dx + radius * 2 * animation.value * math.cos(progress),
      center.dy + radius * 2 * animation.value * math.sin(progress),
    );

    canvas.drawCircle(center, radius, paint);
    canvas.drawCircle(circleOffset, radius * 0.3, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// void main() => runApp(const MaterialApp(home: Scaffold(body: WeightLoaderAnimation())));

/// Loading placeholder shaped like the "current program" card.
class _ProgramCardSkeleton extends StatelessWidget {
  const _ProgramCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return FitFlexSkeleton(
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: FitFlexTokens.card,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: FitFlexTokens.cardBorder),
        ),
        child: Row(
          children: [
            const SkeletonBox(width: 54, height: 54, radius: 16),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  SkeletonLine(width: 90, height: 10),
                  SizedBox(height: 8),
                  SkeletonLine(width: 160, height: 14),
                ],
              ),
            ),
            const SizedBox(width: 12),
            const SkeletonCircle(size: 46),
          ],
        ),
      ),
    );
  }
}

/// Loading placeholder shaped like the weight-tracker card (current weight +
/// add button, month selector, and the graph well).
class _WeightCardSkeleton extends StatelessWidget {
  const _WeightCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return FitFlexSkeleton(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
        decoration: BoxDecoration(
          color: FitFlexTokens.card,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: FitFlexTokens.cardBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      SkeletonLine(width: 90, height: 11),
                      SizedBox(height: 10),
                      SkeletonBox(width: 120, height: 26, radius: 8),
                    ],
                  ),
                ),
                const SkeletonBox(width: 42, height: 42, radius: 14),
              ],
            ),
            const SizedBox(height: 16),
            const SkeletonLine(width: 180, height: 11),
            const SizedBox(height: 10),
            const SkeletonBox(width: 110, height: 34, radius: 12),
            const SizedBox(height: 16),
            const SkeletonBox(
                width: double.infinity, height: 200, radius: 16),
          ],
        ),
      ),
    );
  }
}
