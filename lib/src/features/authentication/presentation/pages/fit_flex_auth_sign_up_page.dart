import 'package:fit_flex_club/src/core/common/theme/app_tokens.dart';
import 'package:fit_flex_club/src/core/common/validators/textform_field_validators.dart';
import 'package:fit_flex_club/src/core/common/widgets/fit_flex_header.dart';
import 'package:fit_flex_club/src/core/common/widgets/platfom_loader.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_button.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_dialog.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_dropdown.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_phone_field.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_textfields.dart';
import 'package:fit_flex_club/src/features/authentication/presentation/bloc/authentication_bloc.dart';
import 'package:fit_flex_club/src/features/authentication/presentation/bloc/getgyms/getgyms_cubit.dart';
import 'package:fit_flex_club/src/features/authentication/presentation/widgets/auth_field.dart';
import 'package:fit_flex_club/src/features/client_profile/domain/entities/client_entity.dart';
import 'package:fit_flex_club/src/features/client_profile/domain/entities/gym_entity.dart';
import 'package:fit_flex_club/src/features/client_profile/domain/entities/trainer_entity.dart';
import 'package:fit_flex_club/src/features/client_profile/presentation/bloc/client_profile_bloc.dart';
import 'package:fit_flex_club/src/features/client_profile/presentation/pages/fit_flex_client_profile_select_gender_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class FitFlexAuthSignUpPage extends StatefulWidget {
  static const String route = 'sign_up_page';
  const FitFlexAuthSignUpPage({super.key});

  @override
  State<FitFlexAuthSignUpPage> createState() => _FitFlexAuthSignUpPageState();
}

class _FitFlexAuthSignUpPageState extends State<FitFlexAuthSignUpPage> {
  final GlobalKey<FormState> formStateKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _codeController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _phoneController = TextEditingController();

  final ValueNotifier<List<Gym>> originalGyms = ValueNotifier([]);
  final ValueNotifier<Gym?> selectedGym = ValueNotifier(null);
  final ValueNotifier<Trainer?> selectedTrainer = ValueNotifier(null);
  final ValueNotifier<List<Trainer>> filteredTrainers = ValueNotifier([]);
  final ValueNotifier<bool> passwordVisible = ValueNotifier<bool>(true);
  final ValueNotifier<bool> confirmPasswordVisible = ValueNotifier<bool>(true);

  List<Map<String, String>> getGymOptions(List<Gym> gyms) {
    return gyms
        .map((gym) => {
              'name': gym.gymName,
              'id': gym.gymId,
            })
        .toList();
  }

  @override
  void initState() {
    super.initState();
    context.read<GetGymsCubit>().getGyms();
  }

  @override
  Widget build(BuildContext context) {
    final double width = MediaQuery.of(context).size.width;
    final double height = MediaQuery.of(context).size.height;
    return BlocListener<GetGymsCubit, GetGymsState>(
      listenWhen: (prev, current) => prev != current,
      listener: (context, state) {
        if (state is GetGymsInitial) {
          PlatformDialog.showLoadingDialog(context: context);
        }
        if (state is GetGymsComplete) {
          originalGyms.value = state.gyms;
        }
        if (state is GetGymsError) {
          Navigator.of(context, rootNavigator: true)
              .pop(); // Close loader first
          PlatformDialog.showAlertDialog(
            context: context,
            title: 'Sign Up',
            message: state.failure.message ?? "Something went wrong",
          );
        }
      },
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) {
            PlatformDialog.showAlertDialog(
              context: context,
              title: "Workout Tracker",
              message:
                  "Progress is not saved, if you continue your progress will be lost.",
              cancelText: 'Cancel',
              confirmText: 'Continue',
              onConfirm: () => context.pop(),
            );
          }
        },
        child: Scaffold(
          backgroundColor: FitFlexTokens.canvas,
          body: Stack(
            children: [
              BlocBuilder<GetGymsCubit, GetGymsState>(
                builder: (context, state) {
                  if (state is GetGymsLoading) {
                    return const Center(
                      child: CupertinoActivityIndicator(
                        color: FitFlexTokens.peachDeep,
                      ),
                    );
                  }
                  return Column(
                    children: [
                      FitFlexHeader(
                        title: "Create Account",
                        subtitle: "Let's set up your profile",
                        showBack: true,
                        onBack: () => Navigator.of(context).maybePop(),
                      ),
                      Expanded(
                        child: Form(
                          key: formStateKey,
                          child: SingleChildScrollView(
                            padding:
                                const EdgeInsets.all(FitFlexTokens.space20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                AuthField(
                                  label: "Full Name",
                                  hintText: "Enter your name",
                                  controller: _nameController,
                                  fieldType: TextFieldType.name,
                                ),
                                const SizedBox(height: FitFlexTokens.space20),
                                AuthField(
                                  label: "Email",
                                  hintText: "Enter your email",
                                  controller: _emailController,
                                  fieldType: TextFieldType.email,
                                ),
                                const SizedBox(height: FitFlexTokens.space20),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const AuthLabel("Gym"),
                                    ValueListenableBuilder<List<Gym>>(
                                      valueListenable: originalGyms,
                                      builder: (context, gyms, _) {
                                        return ValueListenableBuilder<Gym?>(
                                          valueListenable: selectedGym,
                                          builder: (context, gym, _) {
                                            return PlatformSpecificDropdown(
                                              borderColor:
                                                  FitFlexTokens.cardBorder,
                                              downArrowColor:
                                                  FitFlexTokens.inkSoft,
                                              selectedOptionColor:
                                                  FitFlexTokens.peachDeep,
                                              pickerTitle: "Gym",
                                              options: getGymOptions(gyms),
                                              initialValue: gym != null
                                                  ? {
                                                      'name': gym.gymName,
                                                      'id': gym.gymId,
                                                    }
                                                  : {
                                                      'name': 'Select Gym',
                                                      'id': '',
                                                    },
                                              onChanged: (selected) {
                                                final selectedGymOption =
                                                    gyms.firstWhere((gym) =>
                                                        gym.gymId ==
                                                        selected['id']);
                                                selectedGym.value =
                                                    selectedGymOption;
                                                selectedTrainer.value = null;
                                                filteredTrainers.value =
                                                    selectedGymOption.trainers;
                                              },
                                              onTap: (val) {},
                                            );
                                          },
                                        );
                                      },
                                    ),
                                  ],
                                ),
                                const SizedBox(height: FitFlexTokens.space20),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const AuthLabel("Trainer"),
                                    ValueListenableBuilder<List<Trainer>>(
                                      valueListenable: filteredTrainers,
                                      builder: (context, trainers, _) {
                                        return ValueListenableBuilder<Trainer?>(
                                          valueListenable: selectedTrainer,
                                          builder: (context, trainer, _) {
                                            return PlatformSpecificDropdown(
                                              borderColor:
                                                  FitFlexTokens.cardBorder,
                                              downArrowColor:
                                                  FitFlexTokens.inkSoft,
                                              selectedOptionColor:
                                                  FitFlexTokens.peachDeep,
                                              pickerTitle: "Trainer",
                                              emptyMessage:
                                                  "Select a gym first to see its trainers.",
                                              options: trainers
                                                  .map((trainer) => {
                                                        'name':
                                                            trainer.trainerName,
                                                        'id': trainer.trainerId,
                                                      })
                                                  .toList(),
                                              initialValue: trainer != null
                                                  ? {
                                                      'name':
                                                          trainer.trainerName,
                                                      'id': trainer.trainerId,
                                                    }
                                                  : {
                                                      'name': 'Select Trainer',
                                                      'id': '',
                                                    },
                                              onChanged: (selected) {
                                                selectedTrainer.value = trainers
                                                    .firstWhere((trainer) =>
                                                        trainer.trainerId ==
                                                        selected['id']);
                                              },
                                              onTap: (val) {},
                                            );
                                          },
                                        );
                                      },
                                    ),
                                  ],
                                ),
                                const SizedBox(height: FitFlexTokens.space20),
                                AuthFieldShell(
                                  label: "Phone",
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: FitFlexTokens.space8,
                                    vertical: 2,
                                  ),
                                  child: CustomPhoneField(
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                            signed: true, decimal: true),
                                    onCountrySelect: (p0) {
                                      _codeController.text = p0.toString();
                                      return null;
                                    },
                                    controller: _phoneController,
                                    style: FitFlexTokens.body,
                                    border: InputBorder.none,
                                    boxDecoration: const BoxDecoration(),
                                  ),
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
                                const SizedBox(height: FitFlexTokens.space20),
                                ValueListenableBuilder(
                                  valueListenable: confirmPasswordVisible,
                                  builder: (context, visible, _) {
                                    return AuthPasswordField(
                                      label: "Confirm Password",
                                      controller: _confirmPasswordController,
                                      validator: (text) {
                                        return confirmPasswordValidator(
                                          _passwordController.text,
                                          text,
                                        );
                                      },
                                      obscureText: visible,
                                      onToggleVisibility: () =>
                                          confirmPasswordVisible.value =
                                              !visible,
                                    );
                                  },
                                ),
                                const SizedBox(height: FitFlexTokens.space24),
                                BlocConsumer<AuthenticationBloc,
                                    AuthenticationState>(
                                  listener: (context, state) {
                                    if (state is AuthenticationComplete) {
                                      context.read<ClientProfileBloc>().add(
                                            AddUserClientProfileEvent(
                                              gym: selectedGym.value!,
                                              trainer: selectedTrainer.value!,
                                              clientEntity: ClientEntity(
                                                phone: {
                                                  "countryCode": _codeController
                                                          .text.isEmpty
                                                      ? "+92"
                                                      : _codeController.text,
                                                  "phoneNumber":
                                                      _phoneController.text,
                                                },
                                                username:
                                                    _nameController.text.trim(),
                                                email: _emailController.text,
                                                isUserActive: true,
                                              ),
                                            ),
                                          );
                                    }
                                    if (state is AuthenticationError) {
                                      PlatformDialog.showAlertDialog(
                                        context: context,
                                        title: "Create Account",
                                        message: state.failures.message ??
                                            "Something went wrong!",
                                      );
                                    }
                                  },
                                  builder: (context, state) {
                                    return PlatformButton().buildButton(
                                      backgroundColor: FitFlexTokens.peach,
                                      foregroundColor: FitFlexTokens.ink,
                                      borderRadius: FitFlexTokens.radiusPill,
                                      context: context,
                                      isLoading: state is AuthenticationLoading,
                                      type: ButtonType.primary,
                                      textStyle: const TextStyle(
                                        color: FitFlexTokens.ink,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 18,
                                      ),
                                      text: "Sign Up",
                                      onPressed: () {
                                        if (formStateKey.currentState!
                                            .validate()) {
                                          context
                                              .read<AuthenticationBloc>()
                                              .add(
                                                CreateAccountAuthenticationEvent(
                                                  email: _emailController.text,
                                                  password:
                                                      _passwordController.text,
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
                  );
                },
              ),
              BlocConsumer<ClientProfileBloc, ClientProfileState>(
                builder: (context, state) {
                  if (state is ClientProfileLoading) {
                    return FitFlexLoaderWidget(
                      height: height,
                      width: width,
                    );
                  }
                  return const SizedBox();
                },
                listener: (context, state) {
                  if (state is ClientProfileComplete) {
                    context.pushReplacement(
                      FitFlexClientProfileSelectGenderPage.route,
                    );
                  }
                  if (state is ClientProfileError) {
                    PlatformDialog.showAlertDialog(
                      context: context,
                      title: "Create Account",
                      message:
                          state.failures.message ?? "Something went wrong!",
                    );
                  }
                },
              )
            ],
          ),
        ),
      ),
    );
  }
}

class FitFlexLoaderWidget extends StatelessWidget {
  const FitFlexLoaderWidget({
    super.key,
    required this.height,
    required this.width,
  });

  final double height;
  final double width;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: width,
      color: FitFlexTokens.ink.withValues(alpha: 0.56),
      child: PlatformLoader().buildLoader(
        type: LoaderType.circular,
        size: 40,
        color: FitFlexTokens.peach,
      ),
    );
  }
}
