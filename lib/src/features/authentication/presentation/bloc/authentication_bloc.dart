import 'package:fit_flex_club/src/core/common/theme/app_tokens.dart';
import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fit_flex_club/src/core/common/services/fcm_service.dart';
import 'package:fit_flex_club/src/core/common/services/service_locator.dart';
import 'package:fit_flex_club/src/core/db/fit_flex_local_db.dart';
import 'package:fit_flex_club/src/core/util/error/failures.dart';
import 'package:fit_flex_club/src/core/util/usecase/usecase.dart';
import 'package:fit_flex_club/src/features/authentication/domain/entities/auth_entity.dart';
import 'package:fit_flex_club/src/features/authentication/domain/usecases/authenticate_user_usecase.dart';
import 'package:fit_flex_club/src/features/authentication/domain/usecases/create_account_usecase.dart'
    as signup;
import 'package:fit_flex_club/src/features/authentication/domain/usecases/forgot_password_usecase.dart'
    as forgot;
import 'package:fit_flex_club/src/features/authentication/domain/usecases/listen_to_events_usecase.dart';
import 'package:fit_flex_club/src/features/authentication/domain/usecases/login_usecase.dart'
    as login;
import 'package:fit_flex_club/src/features/authentication/domain/usecases/logout_usecase.dart'
    as logout;
import 'package:fit_flex_club/src/features/syncmanager/domain/repositories/sync_manager_repository.dart';
import 'package:fit_flex_club/src/features/syncmanager/domain/usecases/mark_event_listened_usecase.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:injectable/injectable.dart';

part 'authentication_event.dart';
part 'authentication_state.dart';

@injectable
class AuthenticationBloc
    extends Bloc<AuthenticationEvent, AuthenticationState> {
  final signup.CreateAccountUsecase createAccountUsecase;
  final login.LogInUsecase logInUsecase;
  final logout.LogOutUsecase logOutUsecase;
  final AuthenticateUserUsecase authenticateUserUsecase;
  final ListenToEventsUsecase listenToEventsUsecase;
  // final client.IsClientProfileCreatedActiveUsecase
  //     isClientProfileCreatedActiveUsecase;
  // final userActive.IsUserActiveUsecase isUserActiveUsecase;
  final forgot.ForgotPasswordUsecase forgotPasswordUsecase;
  AuthenticationBloc({
    // required this.isClientProfileCreatedActiveUsecase,
    // required this.isUserActiveUsecase,
    required this.authenticateUserUsecase,
    required this.createAccountUsecase,
    required this.logInUsecase,
    required this.logOutUsecase,
    required this.forgotPasswordUsecase,
    required this.listenToEventsUsecase,
  }) : super(AuthenticationInitial(false)) {
    on<AuthenticationEvent>((event, emit) async {
      if (event is CreateAccountAuthenticationEvent) {
        await _createAccount(event: event, emit: emit);
      }
      if (event is LogInAuthenticationEvent) {
        await _logIn(event: event, emit: emit);
      }
      if (event is LogOutAuthenticationEvent) {
        await _logOut(event: event, emit: emit);
      }

      if (event is AuthenticateUserEvent) {
        await _authenticateUser(event: event, emit: emit);
      }

      if (event is ForgotPasswordAuthenticationEvent) {
        await _forgotPassword(event: event, emit: emit);
      }
      if (event is ListenToEvents) {
        if (getIt<FirebaseAuth>().currentUser != null) {
          await _listenToEvents(event: event, emit: emit);
        } else {
          add(AuthenticateUserEvent());
        }
      }
      if (event is UpdateUserEvent) {
        await _updateUser(event: event, emit: emit);
      }
    });
  }

  /// Clears only the local cache a sync event actually invalidates, leaving the
  /// sync queue and unrelated features intact. Auth-scope events (addUser /
  /// deactivateUser) touch no cache — the following re-auth reflects them.
  Future<void> _invalidateCacheFor(ListenerEvents? event) async {
    final db = getIt<AppDatabase>();
    switch (event) {
      case ListenerEvents.assignWorkoutPlan:
      case ListenerEvents.updateAssignedWorkoutPlan:
      case ListenerEvents.deleteAssignedWorkoutPlan:
      case ListenerEvents.createWorkoutPlan:
      case ListenerEvents.updateWorkoutPlan:
      case ListenerEvents.deleteWorkoutPlan:
        await db.clearWorkoutPlanCache();
        break;
      case ListenerEvents.logWorkoutProgress:
        await db.clearWorkoutHistoryCache();
        break;
      case ListenerEvents.addClientWeight:
        await db.clearClientWeightCache();
        break;
      default:
        break;
    }
  }

  Future<void> _forgotPassword({
    required ForgotPasswordAuthenticationEvent event,
    required Emitter<AuthenticationState> emit,
  }) async {
    emit(AuthenticationLoading(false));
    final result =
        await forgotPasswordUsecase(forgot.Params(email: event.email));
    if (result == null) {
      emit(
        AuthenticationError(
          true,
          ServerFailure(
            message: "Something went wrong!",
          ),
        ),
      );
    } else {
      result.fold(
        (l) => emit(AuthenticationError(false, l)),
        (r) => emit(AuthenticationComplete(false, AuthEntity(mailSent: true))),
      );
    }
  }

  Future<void> _authenticateUser({
    required AuthenticateUserEvent event,
    required Emitter<AuthenticationState> emit,
  }) async {
    emit(AuthenticationLoading(false));
    final result = await authenticateUserUsecase(NoParams());
    if (result == null) {
      emit(
        AuthenticationError(
          true,
          ServerFailure(
            message: "Something went wrong!",
          ),
        ),
      );
    } else {
      result.fold(
        (l) => emit(AuthenticationError(false, l)),
        (r) async {
          FCMService.getToken().then((token) {
            FCMService.updateToken(token);
          });
          emit(AuthenticationComplete(true, r));
        },
      );
    }
  }

  // Future<void> _userActive(
  //   CheckIfUserActive event,
  //   Emitter<AuthenticationState> emit,
  // ) async {
  //   emit(AuthenticationLoading());
  //   final result = await isUserActiveUsecase(NoParams());
  //   if (result == null) {
  //     emit(
  //       AuthenticationError(
  //         failures: ServerFailure(
  //           message: "Something went wrong!",
  //         ),
  //       ),
  //     );
  //   } else {
  //     result.fold(
  //       (l) => emit(AuthenticationError(failures: l)),
  //       (r) async {
  //         if (r == null) {
  //         } else {
  //           emit(
  //             AuthenticationComplete(
  //                 // isUserActive: r,
  //                 ),
  //           );
  //         }
  //       },
  //     );
  //   }
  // }

  Future<void> _createAccount({
    required CreateAccountAuthenticationEvent event,
    required Emitter<AuthenticationState> emit,
  }) async {
    emit(AuthenticationLoading(false));
    final result = await createAccountUsecase(
      signup.Params(
        email: event.email,
        password: event.password,
      ),
    );

    if (result == null) {
      emit(
        AuthenticationError(
          false,
          ServerFailure(
            message: "Something went wrong!",
          ),
        ),
      );
    } else {
      result.fold(
        (l) => emit(AuthenticationError(false, l)),
        (r) {
          if (r == null) {
            emit(
              AuthenticationError(
                false,
                ServerFailure(
                  message: "No UID found",
                ),
              ),
            );
          } else {
            emit(
              AuthenticationComplete(false, AuthEntity(isSignedUp: true)),
            );
          }
        },
      );
    }
  }

  Future<void> _logIn({
    required LogInAuthenticationEvent event,
    required Emitter<AuthenticationState> emit,
  }) async {
    emit(AuthenticationLoading(false));
    final result = await logInUsecase(
      login.Params(
        email: event.email,
        password: event.password,
      ),
    );

    if (result == null) {
      emit(
        AuthenticationError(
          false,
          ServerFailure(
            message: "Something went wrong!",
          ),
        ),
      );
    } else {
      result.fold(
        (l) => emit(AuthenticationError(false, l)),
        (r) async {
          FCMService.getToken().then((token) {
            FCMService.updateToken(token);
          });
          emit(
            AuthenticationComplete(
              false,
              AuthEntity(isLoggedIn: true),
            ),
          );
        },
      );
    }
  }

  Future<void> _logOut({
    required LogOutAuthenticationEvent event,
    required Emitter<AuthenticationState> emit,
  }) async {
    emit(AuthenticationLoading(true));
    final result = await logOutUsecase(NoParams());

    if (result == null) {
      emit(
        AuthenticationError(
          true,
          ServerFailure(
            message: "Something went wrong!",
          ),
        ),
      );
    } else {
      result.fold(
        (l) => emit(AuthenticationError(true, l)),
        (r) {
          emit(
            AuthenticationComplete(
              true,
              AuthEntity(isLoggedIn: false),
            ),
          );
        },
      );
    }
  }

  Future<void> _listenToEvents({
    required ListenToEvents event,
    required Emitter<AuthenticationState> emit,
  }) async {
    add(AuthenticateUserEvent());
    final result = await listenToEventsUsecase(NoParams());

    if (result == null) {
      add(AuthenticateUserEvent());
    } else {
      result.fold(
        (l) => emit(AuthenticationError(true, l)),
        (r) async {
          if (r == null) {
            add(AuthenticateUserEvent());
          } else {
            try {
              await for (final syncResult in r) {
              if (syncResult != null) {
                final docId = syncResult['docId'];
                final event = syncResult['eventType'];
                if (event != null) {
                  if (event == ListenerEvents.updateAssignedWorkoutPlan) {
                    _showToast(
                        'The assigned workout plan has been successfully updated.');
                  } else if (event ==
                      ListenerEvents.deleteAssignedWorkoutPlan) {
                    _showToast('The assigned workout plan has been deleted.');
                  } else if (event == ListenerEvents.assignWorkoutPlan) {
                    _showToast('A new workout plan has been assigned.');
                  } else if (event == ListenerEvents.addUser) {
                    _showToast('A new user has been added.');
                  } else if (event == ListenerEvents.addClientWeight) {
                    _showToast('Client weight details have been added.');
                  } else if (event == ListenerEvents.deactivateUser) {
                    _showToast('The user has been deactivated.');
                  } else if (event == ListenerEvents.logWorkoutProgress) {
                    _showToast('Workout progress has been logged.');
                  } else if (event == ListenerEvents.createWorkoutPlan) {
                    _showToast('A new workout plan has been created.');
                  } else if (event == ListenerEvents.updateWorkoutPlan) {
                    _showToast(
                        'The workout plan has been successfully updated.');
                  } else if (event == ListenerEvents.deleteWorkoutPlan) {
                    _showToast('The workout plan has been deleted.');
                  }
                }

                if (docId != null && docId.isNotEmpty) {
                  final result = await getIt<MarkEventListenedUsecase>()(
                    Params(
                      docId: docId,
                    ),
                  );

                  result?.fold(
                    (l) {},
                    (r) async {
                      await _invalidateCacheFor(event);
                      add(UpdateUserEvent(event: event));
                      add(AuthenticateUserEvent());
                    },
                  );
                } else {
                  await _invalidateCacheFor(event);
                  add(UpdateUserEvent(event: event));
                  add(AuthenticateUserEvent());
                }
              } else {
                add(AuthenticateUserEvent());
              }
              }
            } catch (_) {
              // A malformed event or a Firestore stream error (e.g. a missing
              // composite index) must not kill the listener silently. Fall back
              // to a re-auth so the app still reaches a usable state.
              add(AuthenticateUserEvent());
            }
          }
        },
      );
    }
  }

  /// Emits a rebuild-false signal that pages listen for to refetch in place.
  /// Rebuild-false keeps the router intact, so no screen is torn down.
  Future<void> _updateUser({
    required UpdateUserEvent event,
    required Emitter<AuthenticationState> emit,
  }) async {
    emit(ListenEventComplete(event.event, false));
  }
}

void _showToast(String message) {
  Fluttertoast.showToast(
    msg: message,
    backgroundColor: FitFlexTokens.peachSoft,
    textColor: FitFlexTokens.coralDeep,
    fontSize: 18,
    gravity: ToastGravity.TOP,
  );
}
