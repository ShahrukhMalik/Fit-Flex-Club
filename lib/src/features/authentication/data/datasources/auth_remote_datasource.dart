import 'dart:async';
import 'dart:developer' as developer;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fit_flex_club/src/core/common/services/service_locator.dart';
import 'package:fit_flex_club/src/core/db/fit_flex_local_db.dart';
import 'package:fit_flex_club/src/core/util/error/exceptions.dart';
import 'package:fit_flex_club/src/core/util/sharedpref/shared_prefs_util.dart';
import 'package:fit_flex_club/src/features/authentication/domain/entities/auth_entity.dart';
import 'package:fit_flex_club/src/features/syncmanager/domain/repositories/sync_manager_repository.dart';
import 'package:injectable/injectable.dart';

abstract class AuthRemoteDatasource {
  ///Let user login
  Future<void>? logIn({
    required AuthEntity authEntity,
  });

  ///Let user logged in
  Future<bool>? isUserLogged();

  ///Let user active
  Future<bool>? isUserActive();

  ///Let profile created
  Future<bool>? isProfileCreated();

  ///
  Future<AuthEntity>? authenticateUser();

  ///Let user log out
  Future<void>? logOut();

  ///Let user signup
  Future<AuthEntity>? signup({
    required AuthEntity authEntity,
  });

  ///Let user get reset password link
  Future<void>? forgotPassword(AuthEntity authEntity);

  ///Let user reset password
  Future<void>? resetPassword(String newPassword);

  ///Checks whether user is signed in already
  Future<Stream<bool>>? checkWhetherUserIsLoggedIn();

  ///
  Future<Stream<Map<String, dynamic>?>?> listenToEvents();

  Future<void>? deleteAccount({String? password});
}

@Singleton(as: AuthRemoteDatasource)
class AuthRemoteDatasourceImpl implements AuthRemoteDatasource {
  final FirebaseAuth auth;
  final FirebaseFirestore remoteDb;
  final AppDatabase localDb;
  final SharedPrefsUtil prefs;

  AuthRemoteDatasourceImpl(
    this.prefs,
    this.remoteDb,
    this.localDb, {
    required this.auth,
  });
  @override
  Future<void>? deleteAccount({String? password}) async {
    try {
      final user = auth.currentUser;
      if (user == null) {
        throw ServerException(
            errorMessage: "No user currently signed in!",
            errorCode: "no-user-found");
      }

      final uid = user.uid;

      // 1. Fetch User Data from `Users`
      final userDocRef = remoteDb.collection('Users').doc(uid);
      final userSnapshot = await userDocRef.get();

      if (userSnapshot.exists) {
        final userData = userSnapshot.data();

        // 2. Move to `deletedUsers` collection with timestamp
        await remoteDb.collection('deletedUsers').doc(uid).set({
          ...?userData,
          'deletedAt': FieldValue.serverTimestamp(),
        });

        // 3. Delete from `Users`
        await userDocRef.delete();
      }

      // ⚠️ TODO: If you have other collections (workouts, logs, events),
      // consider moving or deleting them too. Otherwise, sensitive data remains.

      // 4. Delete FirebaseAuth account
      try {
        await user.delete();
      } on FirebaseAuthException catch (e) {
        if (e.code == 'requires-recent-login') {
          if (password != null && user.email != null) {
            final credential = EmailAuthProvider.credential(
              email: user.email!,
              password: password,
            );
            await user.reauthenticateWithCredential(credential);
            await user.delete();
          } else {
            throw ServerException(
              errorMessage: "Re-authentication required. Please login again.",
              errorCode: e.code,
            );
          }
        } else {
          throw ServerException(
            errorMessage: e.message ?? "Failed to delete user",
          );
        }
      }

      // 5. Clear local data
      await prefs.clearAuthData();
      await localDb.deleteAllTables();
    } catch (err) {
      throw ServerException(
        errorMessage: err.toString(),
      );
    }
  }

  @override
  Future<Stream<bool>>? checkWhetherUserIsLoggedIn() async => auth
      .authStateChanges()
      .asBroadcastStream()
      .map(
        (user) => user != null,
      )
      .handleError((error) => ServerException(errorMessage: error));
  @override
  Future<void>? forgotPassword(AuthEntity authEntity) async {
    const tag = 'FORGOT_PASSWORD';
    final email = authEntity.email?.trim();
    developer.log(
      'Requesting reset for: "$email" | '
      'firebaseUser=${auth.currentUser?.email ?? "none"} | '
      'authDomain=${auth.app.options.projectId}',
      name: tag,
    );
    try {
      if (email == null || email.isEmpty) {
        throw ServerException(
          errorMessage: "Invalid email or password!, cannot be null or empty",
        );
      }

      await auth.sendPasswordResetEmail(email: email);
      developer.log(
        'sendPasswordResetEmail returned OK for "$email"',
        name: tag,
      );
    } on FirebaseAuthException catch (err, st) {
      developer.log(
        'FirebaseAuthException code=${err.code} message=${err.message}',
        name: tag,
        error: err,
        stackTrace: st,
      );
      throw ServerException(
        errorMessage: err.message ?? "Something Went Wrong!",
      );
    } catch (err, st) {
      // Anything non-Firebase (reCAPTCHA/App Check/network) was previously
      // swallowed and reported as success. Surface it.
      developer.log(
        'Non-Firebase error: ${err.runtimeType} -> $err',
        name: tag,
        error: err,
        stackTrace: st,
      );
      throw ServerException(errorMessage: err.toString());
    }
  }

  @override
  Future<void>? logIn({required AuthEntity authEntity}) async {
    try {
      final String? email = authEntity.email;
      final String? password = authEntity.password;
      if (email == null || password == null) {
        throw ServerException(
          errorMessage: "Invalid email or password!, cannot be null or empty",
        );
      } else {
        await auth.signInWithEmailAndPassword(
          email: email,
          password: password,
        );

        final uid = auth.currentUser?.uid;

        final userDoc = await remoteDb.collection('Users').doc(uid).get();

        if (!userDoc.exists) {
          throw ServerException(
            errorMessage: "User not found!",
          );
        } else {
          final isUserActive = userDoc.data()?['isUserActive'];
          final isTrainer = userDoc.data()?['isTrainer'];
          final gymName = userDoc.data()?['gymName'];
          final gymId = userDoc.data()?['gymId'];
          final trainerId = userDoc.data()?['trainerId'];
          if (isTrainer == true) {
            await prefs.setAuthRole('trainer');
          } else {
            await prefs.setAuthRole('client');
          }
          if (gymName != null) await prefs.setGymName(gymName);
          if (gymId != null) await prefs.setGymId(gymId);
          if (trainerId != null) await prefs.setTrainerId(trainerId);

          if (isUserActive != true) {
            throw ServerException(
              errorMessage: "User is not active, kindly contact trainer!.",
            );
          }
        }

        if (uid != null) {
          prefs.setAuthUid(uid);
        }
      }
    } on FirebaseAuthException catch (err) {
      String errorMessage;
      final code = err.code.toLowerCase();
      switch (code) {
        case 'user-not-found':
          errorMessage = 'No user found for that email.';
          break;
        case 'wrong-password':
          errorMessage = 'Incorrect password.';
          break;
        case 'invalid-email':
          errorMessage = 'The email address is badly formatted.';
          break;
        case 'user-disabled':
          errorMessage = 'This user account has been disabled.';
          break;
        case 'invalid-credential':
        case 'invalid-login-credentials':
          try {
            final userQuery = await remoteDb
                .collection('Users')
                .where('email', isEqualTo: authEntity.email)
                .limit(1)
                .get();
            if (userQuery.docs.isEmpty) {
              errorMessage = 'No user found for that email.';
            } else {
              errorMessage = 'Incorrect password.';
            }
          } catch (_) {
            errorMessage = 'Incorrect email or password.';
          }
          break;
        default:
          errorMessage = err.message ?? "Something Went Wrong!";
      }

      throw ServerException(
        errorMessage: errorMessage,
        errorCode: err.code,
      );
    }
  }

  @override
  Future<void>? logOut() async => await auth.signOut().then(
        (value) async {
          await prefs.clearAuthData();
          await localDb.deleteAllTables();
        },
      ).catchError(
        (error) => throw (
          ServerException(
            errorMessage: error.message ?? "Something Went Wrong!",
          ),
        ),
      );

  @override
  Future<void>? resetPassword(String newPassword) {
    // TODO: implement resetPassword
    throw UnimplementedError();
  }

  @override
  Future<AuthEntity>? signup({
    required AuthEntity authEntity,
  }) async {
    try {
      final String? email = authEntity.email;
      final String? password = authEntity.password;
      if (email == null || password == null) {
        throw ServerException(
          errorMessage: "Invalid email or password!, cannot be null or empty",
        );
      } else {
        await auth.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );

        final uid = auth.currentUser?.uid;
        if (uid != null) {
          prefs.setAuthUid(uid);
        }

        return AuthEntity(
          uid: auth.currentUser?.uid,
          email: email,
          password: password,
        );
      }
    } on FirebaseAuthException catch (err) {
      throw ServerException(
        errorMessage: err.message ?? "Something Went Wrong!",
      );
    }
  }

  @override
  Future<bool>? isUserActive() async {
    try {
      final CollectionReference ref = remoteDb.collection('Users');
      final DocumentSnapshot<Object?> snapshot =
          await ref.doc(auth.currentUser?.uid).get();

      final data = snapshot.data();

      return data == null
          ? false
          : (data as Map<String, dynamic>)['isUserActive'] == true;
    } on FirebaseException catch (err) {
      throw ServerException(
        errorMessage: err.message ?? "Something went wrong!",
        errorCode: err.code,
      );
    }
  }

  @override
  Future<bool>? isUserLogged() async {
    return Future.value(
      auth.currentUser != null,
    );
  }

  @override
  Future<bool>? isProfileCreated() async {
    final docRef = remoteDb.collection('User').doc(auth.currentUser?.uid);

    try {
      final docSnapshot = await docRef.get();

      if (!docSnapshot.exists) {
        return false;
      }

      final data = docSnapshot.data();

      if (data != null) {
        for (var field in [
          'age',
          'gender',
          'weightInKg',
          'weightInLb',
          'heightInCm',
          'heightInFt',
        ]) {
          if (data[field] == null) {
            return false;
          }
        }
      } else {
        return false;
      }
    } on FirebaseException catch (err) {
      throw ServerException(
        errorMessage: err.message ?? "Something went wrong!",
        errorCode: err.code,
      );
    }
    return false;
  }

  @override
  Future<AuthEntity>? authenticateUser() async {
    try {
      // Fresh install / signed-out state: with no authenticated user there is
      // no account to evaluate. Return a plain logged-out entity so the router
      // sends the user to the landing/login page. Without this early return the
      // doc(auth.currentUser?.uid) lookup below reads doc(null) — a random,
      // non-existent doc — which drives isUserActive to false and makes the
      // router's deactivation guard misread a logged-out user as a deactivated
      // account, ejecting them to the "account inactive" screen.
      if (auth.currentUser == null) {
        return AuthEntity(
          isLoggedIn: false,
          isProfileCreated: false,
          isUserActive: true,
          isTrainer: false,
          timeStamp: DateTime.now(),
        );
      }

      bool isUserLoggedIn = auth.currentUser != null;
      bool isUserActive = true;
      bool? isProfileCreated = false;
      bool? isTrainer;

      final AuthEntity? authEntity = prefs.getAuthEntity();
      final getUid = prefs.getAuthUid();
      // if (authEntity == null || true) {
      final CollectionReference ref = remoteDb.collection('Users');
      final DocumentSnapshot<Object?> snapshot =
          await ref.doc(auth.currentUser?.uid).get();

      if (!snapshot.exists) {
        isUserActive = false;
        isProfileCreated = false;
      }
      final data = snapshot.data() as Map<String, dynamic>?;

      final gymId = (data)?['gymId'];
      final userName = (data)?['username'];

      // In authenticateUser() after line 364:
      final trainerId = (data)?['trainerId'];
      if (trainerId != null) {
        await prefs.setTrainerId(trainerId);
      }

      if (gymId != null) {
        await prefs.setGymId(gymId);
      }
      if (userName != null) {
        await prefs.setUserName(userName);
      }

      isUserActive = data == null ? false : (data)['isUserActive'] ?? false;
      if (!isUserActive) {
        await auth.signOut();
        await prefs.clearAuthData();
        isUserLoggedIn = false;
      }
      isTrainer = data == null || (data)['isTrainer'] == null
          ? false
          : (data)['isTrainer'];

      if (isTrainer == null) {
        throw ServerException(
          errorMessage:
              "Your role is not defined, kindly reach out to us for help!",
        );
      }

      // Set auth role BEFORE any early returns
      if (isTrainer) {
        await prefs.setAuthRole('trainer');
      } else {
        await prefs.setAuthRole('client');
      }

      if (isTrainer) {
        final AuthEntity toStoreEntity = AuthEntity(
          uid: auth.currentUser?.uid,
          isLoggedIn: isUserLoggedIn,
          isProfileCreated: true,
          isUserActive: isUserActive,
          isTrainer: isTrainer,
          timeStamp: DateTime.now(),
        );
        await prefs.setAuthEntity(toStoreEntity);
        return Future.value(
          toStoreEntity,
        );
      }

      if (data != null) {
        for (var field in [
          'age',
          'gender',
          'weightInKg',
          'weightInLb',
          'heightInCm',
          'heightInFt',
        ]) {
          if (data[field] == null) {
            isProfileCreated = false;
          } else {
            isProfileCreated = true;
          }
          print(isProfileCreated);
        }
      } else {
        isProfileCreated = false;
      }
      print(isProfileCreated);
      final AuthEntity toStoreEntity = AuthEntity(
        uid: auth.currentUser?.uid,
        isLoggedIn: isUserLoggedIn,
        isProfileCreated: isProfileCreated,
        isUserActive: isUserActive,
        isTrainer: isTrainer,
        timeStamp: DateTime.now(),
      );
      await prefs.setAuthEntity(toStoreEntity);
      return Future.value(
        toStoreEntity,
      );
      // } else {
      //   return Future.value(authEntity);
      // }
    } on FirebaseException catch (err) {
      throw ServerException(
        errorMessage: err.message ?? "Something went wrong!",
        errorCode: err.code,
      );
    }
  }

  @override
  Future<Stream<Map<String, dynamic>?>?> listenToEvents() async {
    try {
      final clientId = getIt<FirebaseAuth>().currentUser?.uid;
      if (clientId == null) return null;

      final controller = StreamController<Map<String, dynamic>?>();

      final listenerRef = remoteDb
          .collection('ListenerEvents')
          .where('clientId', isEqualTo: clientId)
          .where('isListendAlready', isEqualTo: false)
          .orderBy('timestamp', descending: true);

      final sub1 = listenerRef.snapshots().listen((snapshot) {
        for (var doc in snapshot.docs) {
          if (doc.exists) {
            final data = doc.data();
            final eventType = data['eventType'] as String?;
            if (eventType == null) continue;

            ListenerEvents? event;
            switch (eventType) {
              case 'updateAssignedWorkoutPlan':
                event = ListenerEvents.updateAssignedWorkoutPlan;
                break;
              case 'deleteAssignedWorkoutPlan':
                event = ListenerEvents.deleteAssignedWorkoutPlan;
                break;
              case 'assignWorkoutPlan':
                event = ListenerEvents.assignWorkoutPlan;
                break;
              case 'addUser':
                event = ListenerEvents.addUser;
                break;
              case 'addClientWeight':
                event = ListenerEvents.addClientWeight;
                break;
              case 'deactivateUser':
                event = ListenerEvents.deactivateUser;
                break;
              case 'logWorkoutProgress':
                event = ListenerEvents.logWorkoutProgress;
                break;
              case 'createWorkoutPlan':
                event = ListenerEvents.createWorkoutPlan;
                break;
              case 'updateWorkoutPlan':
                event = ListenerEvents.updateWorkoutPlan;
                break;
              case 'deleteWorkoutPlan':
                event = ListenerEvents.deleteWorkoutPlan;
                break;
              default:
                break;
            }

            if (event != null) {
              controller.add({'eventType': event, 'docId': doc.id});
            }
          }
        }
      }, onError: controller.addError);

      final userDocRef = remoteDb.collection('Users').doc(clientId);
      bool? lastActiveState;
      final sub2 = userDocRef.snapshots().listen((doc) {
        if (doc.exists) {
          final data = doc.data();
          final isUserActive = data?['isUserActive'] == true;
          if (lastActiveState != null && lastActiveState != isUserActive) {
            if (!isUserActive) {
              controller.add({
                'eventType': ListenerEvents.deactivateUser,
                'docId': '',
              });
            } else {
              controller.add({
                'eventType': ListenerEvents.addUser,
                'docId': '',
              });
            }
          } else if (!isUserActive) {
            controller.add({
              'eventType': ListenerEvents.deactivateUser,
              'docId': '',
            });
          }
          lastActiveState = isUserActive;
        }
      }, onError: controller.addError);

      controller.onCancel = () {
        sub1.cancel();
        sub2.cancel();
      };

      return controller.stream.asBroadcastStream();
    } on FirebaseException catch (err) {
      throw ServerException(
        errorMessage: err.message ?? "Something went wrong!",
        errorCode: err.code,
      );
    }
  }
}
