// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:cloud_firestore/cloud_firestore.dart' as _i974;
import 'package:connectivity_plus/connectivity_plus.dart' as _i895;
import 'package:firebase_auth/firebase_auth.dart' as _i59;
import 'package:get_it/get_it.dart' as _i174;
import 'package:injectable/injectable.dart' as _i526;
import 'package:shared_preferences/shared_preferences.dart' as _i460;

import '../../../features/authentication/data/datasources/auth_remote_datasource.dart'
    as _i40;
import '../../../features/authentication/data/repositories/auth_repository_impl.dart'
    as _i441;
import '../../../features/authentication/domain/repositories/auth_repository.dart'
    as _i20;
import '../../../features/authentication/domain/usecases/authenticate_user_usecase.dart'
    as _i949;
import '../../../features/authentication/domain/usecases/create_account_usecase.dart'
    as _i955;
import '../../../features/authentication/domain/usecases/delete_account_usecase.dart'
    as _i189;
import '../../../features/authentication/domain/usecases/forgot_password_usecase.dart'
    as _i988;
import '../../../features/authentication/domain/usecases/get_gyms_usecase.dart'
    as _i1026;
import '../../../features/authentication/domain/usecases/is_client_profile_created_usecase.dart'
    as _i98;
import '../../../features/authentication/domain/usecases/is_user_active_usecase.dart'
    as _i374;
import '../../../features/authentication/domain/usecases/listen_to_events_usecase.dart'
    as _i645;
import '../../../features/authentication/domain/usecases/login_usecase.dart'
    as _i831;
import '../../../features/authentication/domain/usecases/logout_usecase.dart'
    as _i447;
import '../../../features/authentication/presentation/bloc/authentication_bloc.dart'
    as _i70;
import '../../../features/authentication/presentation/bloc/deleteaccount/deleteaccount_cubit.dart'
    as _i764;
import '../../../features/authentication/presentation/bloc/getgyms/getgyms_cubit.dart'
    as _i695;
import '../../../features/broadcast/data/datasources/broadcast_remote_datasource.dart'
    as _i932;
import '../../../features/broadcast/data/datasources/local/broadcast_local_datasource.dart'
    as _i972;
import '../../../features/broadcast/data/datasources/local/daos/broadcast_dao.dart'
    as _i595;
import '../../../features/broadcast/data/repositories/broadcast_repository_impl.dart'
    as _i375;
import '../../../features/broadcast/domain/repositories/broadcast_repository.dart'
    as _i196;
import '../../../features/broadcast/domain/usecases/add_comment_usecase.dart'
    as _i953;
import '../../../features/broadcast/domain/usecases/add_reaction_usecase.dart'
    as _i580;
import '../../../features/broadcast/domain/usecases/fetch_announcements_paginated_usecase.dart'
    as _i995;
import '../../../features/broadcast/domain/usecases/get_emojis_usecase.dart'
    as _i1069;
import '../../../features/broadcast/domain/usecases/post_announcement_usecase.dart'
    as _i671;
import '../../../features/broadcast/domain/usecases/send_notification_usecase.dart'
    as _i92;
import '../../../features/broadcast/domain/usecases/watch_announcement_usecase.dart'
    as _i17;
import '../../../features/broadcast/domain/usecases/watch_comments_by_announcement_id_usecase.dart'
    as _i732;
import '../../../features/broadcast/domain/usecases/watch_new_announcements_usecase.dart'
    as _i27;
import '../../../features/broadcast/domain/usecases/watch_reactions_by_announcment_id_usecase.dart'
    as _i940;
import '../../../features/broadcast/presentation/cubit/addcomment/addcomment_cubit.dart'
    as _i1002;
import '../../../features/broadcast/presentation/cubit/addreaction/addreaction_cubit.dart'
    as _i797;
import '../../../features/broadcast/presentation/cubit/getemojis/getemojis_cubit.dart'
    as _i1059;
import '../../../features/broadcast/presentation/cubit/postannouncement/postannouncement_cubit.dart'
    as _i1009;
import '../../../features/broadcast/presentation/cubit/sendnotification/sendnotification_cubit.dart'
    as _i1041;
import '../../../features/broadcast/presentation/cubit/watchannouncement/watchannouncement_cubit.dart'
    as _i843;
import '../../../features/broadcast/presentation/cubit/watchcommentsbyannouncmentid/watchcommentsbyannouncmentid_cubit.dart'
    as _i108;
import '../../../features/broadcast/presentation/cubit/watchreactionsbyannouncmentid/watchreactionsbyannouncmentid_cubit.dart'
    as _i90;
import '../../../features/chat/data/datasources/local/chat_local_datasource.dart'
    as _i392;
import '../../../features/chat/data/datasources/local/dao/chat_dao.dart'
    as _i729;
import '../../../features/chat/data/datasources/remote/chat_remote_datasource.dart'
    as _i572;
import '../../../features/chat/data/repositories/chat_repository_impl.dart'
    as _i399;
import '../../../features/chat/domain/repositories/chat_repository.dart'
    as _i75;
import '../../../features/chat/domain/usecases/get_chat_usecase.dart' as _i250;
import '../../../features/chat/domain/usecases/send_message_usecase.dart'
    as _i1019;
import '../../../features/chat/domain/usecases/start_chat_usecase.dart'
    as _i680;
import '../../../features/chat/domain/usecases/update_message_usecase.dart'
    as _i429;
import '../../../features/chat/domain/usecases/watch_chat_stream_usecase.dart'
    as _i212;
import '../../../features/chat/domain/usecases/watch_messages_by_chat_id_usecase.dart'
    as _i262;
import '../../../features/chat/presentation/cubit/getchat/getchat_cubit.dart'
    as _i156;
import '../../../features/chat/presentation/cubit/sendmessage/sendmessage_cubit.dart'
    as _i397;
import '../../../features/chat/presentation/cubit/startchat/startchat_cubit.dart'
    as _i556;
import '../../../features/chat/presentation/cubit/updatemessage/updatemessage_cubit.dart'
    as _i64;
import '../../../features/chat/presentation/cubit/watchchatstream/watchchatstream_cubit.dart'
    as _i962;
import '../../../features/chat/presentation/cubit/watchmessagesbychatid/watchmessagesbychatid_cubit.dart'
    as _i729;
import '../../../features/client_profile/data/datasources/local/client_profile_local_datasource.dart'
    as _i648;
import '../../../features/client_profile/data/datasources/local/daos/client_dao.dart'
    as _i899;
import '../../../features/client_profile/data/datasources/remote/client_profile_remote_datasource.dart'
    as _i588;
import '../../../features/client_profile/data/repositories/client_profile_repository_impl.dart'
    as _i560;
import '../../../features/client_profile/domain/repositories/client_profile_repository.dart'
    as _i627;
import '../../../features/client_profile/domain/usecases/add_client_weight_usecase.dart'
    as _i702;
import '../../../features/client_profile/domain/usecases/add_user_usecase.dart'
    as _i541;
import '../../../features/client_profile/domain/usecases/get_client_by_id_usecase.dart'
    as _i841;
import '../../../features/client_profile/domain/usecases/get_client_weights_usecase.dart'
    as _i535;
import '../../../features/client_profile/domain/usecases/is_client_profile_created_usecase.dart'
    as _i617;
import '../../../features/client_profile/domain/usecases/is_user_active_usecase.dart'
    as _i899;
import '../../../features/client_profile/domain/usecases/update_user_usecase.dart'
    as _i864;
import '../../../features/client_profile/presentation/bloc/client_profile_bloc.dart'
    as _i268;
import '../../../features/client_profile/presentation/clientweights/clientweights_cubit.dart'
    as _i677;
import '../../../features/client_profile/presentation/getclientweights/getclientweights_cubit.dart'
    as _i596;
import '../../../features/syncmanager/data/datasources/local/daos/sync_queue_dao.dart'
    as _i663;
import '../../../features/syncmanager/data/datasources/remote/sync_manager_remote_datasource.dart'
    as _i843;
import '../../../features/syncmanager/data/repositories/sync_manager_repository_impl.dart'
    as _i128;
import '../../../features/syncmanager/domain/repositories/sync_manager_repository.dart'
    as _i273;
import '../../../features/syncmanager/domain/usecases/check_connectivity_usecase.dart'
    as _i798;
import '../../../features/syncmanager/domain/usecases/event_listener_usecase.dart'
    as _i85;
import '../../../features/syncmanager/domain/usecases/mark_event_listened_usecase.dart'
    as _i177;
import '../../../features/syncmanager/presentation/bloc/syncmanager_bloc.dart'
    as _i219;
import '../../../features/trainer_profile/domain/usecases/get_clients_usecase.dart'
    as _i781;
import '../../../features/trainer_profile/presentation/bloc/trainer_profile_bloc.dart'
    as _i812;
import '../../../features/workout_history/data/datasources/local/daos/workout_history_dao.dart'
    as _i593;
import '../../../features/workout_history/data/datasources/local/workout_history_local_data_source.dart'
    as _i615;
import '../../../features/workout_history/data/datasources/remote/workout_history_remote_data_source.dart'
    as _i352;
import '../../../features/workout_history/data/repositories/workout_history_repository.dart'
    as _i473;
import '../../../features/workout_history/domain/repositories/workout_history_repository.dart'
    as _i198;
import '../../../features/workout_history/domain/usecases/get_workout_history_models_usecase.dart'
    as _i119;
import '../../../features/workout_history/domain/usecases/log_workout_history_usecase.dart'
    as _i208;
import '../../../features/workout_history/presentation/bloc/workout_history_bloc.dart'
    as _i942;
import '../../../features/workout_management/data/datasources/local/daos/workout_plan_dao.dart'
    as _i939;
import '../../../features/workout_management/data/datasources/local/workout_plan_management_localdatabase.dart'
    as _i415;
import '../../../features/workout_management/data/datasources/remote/workout_plan_management_remotedatasource.dart'
    as _i826;
import '../../../features/workout_management/data/repositories/workout_management_repository_impl.dart'
    as _i1071;
import '../../../features/workout_management/domain/repositories/workout_management_repository.dart'
    as _i530;
import '../../../features/workout_management/domain/usecases/assign_workout_plan_usecase.dart'
    as _i282;
import '../../../features/workout_management/domain/usecases/create_workout_plan_usecase.dart'
    as _i853;
import '../../../features/workout_management/domain/usecases/delete_assigned_workout_plan_usecase.dart'
    as _i175;
import '../../../features/workout_management/domain/usecases/delete_workout_plan_usecase.dart'
    as _i711;
import '../../../features/workout_management/domain/usecases/get_exercises_usecase.dart'
    as _i139;
import '../../../features/workout_management/domain/usecases/get_workout_plan_by_id_usecase.dart'
    as _i439;
import '../../../features/workout_management/domain/usecases/get_workout_plan_for_client_usecase.dart'
    as _i91;
import '../../../features/workout_management/domain/usecases/get_workout_plans_usecase.dart'
    as _i120;
import '../../../features/workout_management/domain/usecases/update_assigned_workout_plan_usecase.dart'
    as _i661;
import '../../../features/workout_management/domain/usecases/update_workout_plan_usecase.dart'
    as _i430;
import '../../../features/workout_management/presentation/bloc/getgifurl/getgifurl_cubit.dart'
    as _i449;
import '../../../features/workout_management/presentation/bloc/getworkoutplan/getworkoutplan_cubit.dart'
    as _i441;
import '../../../features/workout_management/presentation/bloc/workout_management_bloc.dart'
    as _i41;
import '../../../features/workout_management/presentation/getexercises/getexercises_cubit.dart'
    as _i29;
import '../../db/fit_flex_local_db.dart' as _i987;
import '../../util/api/api_service.dart' as _i546;
import '../../util/module/register_module.dart' as _i19;
import '../../util/network/network_info.dart' as _i228;
import '../../util/sharedpref/shared_prefs_util.dart' as _i878;
import '../widgets/platform_button.dart' as _i769;

extension GetItInjectableX on _i174.GetIt {
// initializes the registration of main-scope dependencies inside of GetIt
  Future<_i174.GetIt> init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) async {
    final gh = _i526.GetItHelper(
      this,
      environment,
      environmentFilter,
    );
    final registerModule = _$RegisterModule();
    gh.factory<_i895.Connectivity>(() => registerModule.connectivity);
    await gh.factoryAsync<_i460.SharedPreferences>(
      () => registerModule.prefs,
      preResolve: true,
    );
    gh.factory<_i59.FirebaseAuth>(() => registerModule.auth);
    gh.factory<_i974.FirebaseFirestore>(() => registerModule.db);
    gh.singleton<_i769.PlatformButton>(() => _i769.PlatformButton());
    gh.singleton<_i987.AppDatabase>(() => registerModule.localDb);
    gh.singleton<_i826.WorkoutPlanManagementRemotedatasource>(
        () => _i826.WorkoutPlanManagementRemotedatasourceImpl(
              auth: gh<_i59.FirebaseAuth>(),
              db: gh<_i974.FirebaseFirestore>(),
            ));
    gh.singleton<_i878.SharedPrefsUtil>(
        () => _i878.SharedPrefsUtil(gh<_i460.SharedPreferences>()));
    gh.singleton<_i588.ClientProfileRemoteDatasource>(
        () => _i588.ClientProfileRemoteDatasourceImpl(
              auth: gh<_i59.FirebaseAuth>(),
              db: gh<_i974.FirebaseFirestore>(),
              prefs: gh<_i878.SharedPrefsUtil>(),
            ));
    gh.factory<_i595.BroadcastDao>(
        () => _i595.BroadcastDao(gh<_i987.AppDatabase>()));
    gh.factory<_i729.ChatDao>(() => _i729.ChatDao(gh<_i987.AppDatabase>()));
    gh.factory<_i663.SyncQueueDao>(
        () => _i663.SyncQueueDao(gh<_i987.AppDatabase>()));
    gh.factory<_i593.WorkoutHistoryDao>(
        () => _i593.WorkoutHistoryDao(gh<_i987.AppDatabase>()));
    gh.singleton<_i40.AuthRemoteDatasource>(() => _i40.AuthRemoteDatasourceImpl(
          gh<_i878.SharedPrefsUtil>(),
          gh<_i974.FirebaseFirestore>(),
          gh<_i987.AppDatabase>(),
          auth: gh<_i59.FirebaseAuth>(),
        ));
    gh.singleton<_i392.ChatLocalDatasource>(
        () => _i392.ChatLocalDatasourceImpl(chatDao: gh<_i729.ChatDao>()));
    gh.singleton<_i546.ApiService>(() => _i546.ApiService(
          firestore: gh<_i974.FirebaseFirestore>(),
          sharedPrefs: gh<_i878.SharedPrefsUtil>(),
        ));
    gh.singleton<_i899.ClientsDao>(
        () => _i899.ClientsDao(gh<_i987.AppDatabase>()));
    gh.singleton<_i939.WorkoutPlanDao>(
        () => _i939.WorkoutPlanDao(gh<_i987.AppDatabase>()));
    gh.singleton<_i972.BroadcastLocalDatasource>(
        () => _i972.BroadcastLocalDatasourceImpl(gh<_i595.BroadcastDao>()));
    gh.singleton<_i648.ClientLocalDatasource>(
        () => _i648.ClientLocalDatasourceImpl(
              dao: gh<_i899.ClientsDao>(),
              database: gh<_i987.AppDatabase>(),
            ));
    gh.singleton<_i572.ChatRemoteDatasource>(
        () => _i572.ChatRemoteDatasourceImpl(
              auth: gh<_i59.FirebaseAuth>(),
              remoteDb: gh<_i974.FirebaseFirestore>(),
            ));
    gh.factory<_i449.GetgifurlCubit>(
        () => _i449.GetgifurlCubit(apiService: gh<_i546.ApiService>()));
    gh.singleton<_i352.WorkoutHistoryRemoteDataSource>(() =>
        _i352.WorkoutHistoryRemoteDataSourceImpl(
            db: gh<_i974.FirebaseFirestore>()));
    gh.singleton<_i228.NetworkInfo>(
        () => _i228.NetworkInfoImpl(gh<_i895.Connectivity>()));
    gh.singleton<_i415.WorkoutPlanManagementLocaldatasource>(
        () => _i415.WorkoutPlanManagementLocaldatasourceImpl(
              dao: gh<_i939.WorkoutPlanDao>(),
              database: gh<_i987.AppDatabase>(),
            ));
    gh.singleton<_i615.WorkoutHistoryLocalDataSource>(
        () => _i615.WorkoutHistoryLocalDataSourceImpl(
              dao: gh<_i593.WorkoutHistoryDao>(),
              database: gh<_i987.AppDatabase>(),
            ));
    gh.singleton<_i932.BroadcastRemoteDatasource>(
        () => _i932.BroadcastRemoteDatasourceImpl(
              auth: gh<_i59.FirebaseAuth>(),
              remoteDb: gh<_i974.FirebaseFirestore>(),
            ));
    gh.singleton<_i530.WorkoutManagementRepository>(
        () => _i1071.WorkoutManagementRepositoryImpl(
              gh<_i663.SyncQueueDao>(),
              networkInfo: gh<_i228.NetworkInfo>(),
              local: gh<_i415.WorkoutPlanManagementLocaldatasource>(),
              remote: gh<_i826.WorkoutPlanManagementRemotedatasource>(),
            ));
    gh.singleton<_i853.CreateWorkoutPlanUsecase>(() =>
        _i853.CreateWorkoutPlanUsecaseImpl(
            workoutManagementRepository:
                gh<_i530.WorkoutManagementRepository>()));
    gh.singleton<_i120.GetWorkoutPlansUsecase>(() =>
        _i120.GetWorkoutPlansUsecaseImpl(
            workoutManagementRepository:
                gh<_i530.WorkoutManagementRepository>()));
    gh.singleton<_i175.DeleteAssignedWorkoutPlanUsecase>(() =>
        _i175.DeleteAssignedWorkoutPlanUsecaseImpl(
            workoutManagementRepository:
                gh<_i530.WorkoutManagementRepository>()));
    gh.singleton<_i711.DeleteWorkoutPlanUsecase>(() =>
        _i711.DeleteWorkoutPlanUsecaseImpl(
            workoutManagementRepository:
                gh<_i530.WorkoutManagementRepository>()));
    gh.singleton<_i439.GetWorkoutPlanByIdUsecase>(() =>
        _i439.GetWorkoutPlanByIdUsecaseImpl(
            workoutManagementRepository:
                gh<_i530.WorkoutManagementRepository>()));
    gh.singleton<_i139.GetExercisesUsecase>(() => _i139.GetExercisesUsecaseImpl(
        workoutManagementRepository: gh<_i530.WorkoutManagementRepository>()));
    gh.singleton<_i627.ClientProfileRepository>(
        () => _i560.ClientProfileRepositoryImpl(
              gh<_i663.SyncQueueDao>(),
              networkInfo: gh<_i228.NetworkInfo>(),
              clientProfileRemoteDatasource:
                  gh<_i588.ClientProfileRemoteDatasource>(),
              clientProfileLocalDatasource: gh<_i648.ClientLocalDatasource>(),
            ));
    gh.singleton<_i282.AssignWorkoutPlanUsecase>(() =>
        _i282.AssignWorkoutPlanUsecaseImpl(
            workoutManagementRepository:
                gh<_i530.WorkoutManagementRepository>()));
    gh.singleton<_i91.GetWorkoutPlansForClientUsecase>(() =>
        _i91.GetWorkoutPlansForClientUsecaseImpl(
            workoutManagementRepository:
                gh<_i530.WorkoutManagementRepository>()));
    gh.singleton<_i843.SyncManagerRemoteDatasource>(
        () => _i843.SyncManagerRemoteDatasourceImpl(
              gh<_i59.FirebaseAuth>(),
              gh<_i974.FirebaseFirestore>(),
              gh<_i663.SyncQueueDao>(),
              gh<_i588.ClientProfileRemoteDatasource>(),
              gh<_i826.WorkoutPlanManagementRemotedatasource>(),
              gh<_i352.WorkoutHistoryRemoteDataSource>(),
              gh<_i572.ChatRemoteDatasource>(),
              connectivity: gh<_i895.Connectivity>(),
            ));
    gh.factory<_i29.GetexercisesCubit>(
        () => _i29.GetexercisesCubit(gh<_i139.GetExercisesUsecase>()));
    gh.singleton<_i196.BroadcastRepository>(() => _i375.BroadcastRepositoryImpl(
          networkInfo: gh<_i228.NetworkInfo>(),
          broadcastRemoteDatasource: gh<_i932.BroadcastRemoteDatasource>(),
          broadcastLocalDatasource: gh<_i972.BroadcastLocalDatasource>(),
          syncQueue: gh<_i663.SyncQueueDao>(),
          prefs: gh<_i878.SharedPrefsUtil>(),
        ));
    gh.singleton<_i661.UpdateAssignedWorkoutPlanUsecase>(() =>
        _i661.UpdateAssignedWorkoutPlanUsecaseImpl(
            workoutManagementRepository:
                gh<_i530.WorkoutManagementRepository>()));
    gh.singleton<_i20.AuthRepository>(() => _i441.AuthRepositoryImpl(
          remoteDatasource: gh<_i40.AuthRemoteDatasource>(),
          networkInfo: gh<_i228.NetworkInfo>(),
        ));
    gh.singleton<_i273.SyncManagerRepository>(() =>
        _i128.SyncManagerRepositoryImpl(
            remoteDatasource: gh<_i843.SyncManagerRemoteDatasource>()));
    gh.singleton<_i430.UpdateWorkoutPlanUsecase>(() =>
        _i430.UpdateWorkoutPlanUsecaseImpl(
            workoutManagementRepository:
                gh<_i530.WorkoutManagementRepository>()));
    gh.singleton<_i98.IsClientProfileCreatedActiveUsecase>(() =>
        _i98.IsClientProfileCreatedActiveUsecaseImpl(
            clientProfileRepository: gh<_i20.AuthRepository>()));
    gh.singleton<_i374.IsUserActiveUsecase>(() => _i374.IsUserActiveUsecaseImpl(
        clientProfileRepository: gh<_i20.AuthRepository>()));
    gh.singleton<_i831.LogInUsecase>(() =>
        _i831.LogInUsecaseImpl(authRepository: gh<_i20.AuthRepository>()));
    gh.singleton<_i535.GetClientWeightsUsecase>(() =>
        _i535.GetClientWeightsUsecaseImpl(
            clientProfileRepository: gh<_i627.ClientProfileRepository>()));
    gh.singleton<_i988.ForgotPasswordUsecase>(() =>
        _i988.ForgotPasswordUsecaseImpl(
            authRepository: gh<_i20.AuthRepository>()));
    gh.singleton<_i189.DeleteAccountUsecase>(() =>
        _i189.DeleteAccountUsecaseImpl(
            authRepository: gh<_i20.AuthRepository>()));
    gh.singleton<_i671.PostAnnouncementUsecase>(() =>
        _i671.PostAnnouncementUsecaseImpl(
            broadcastRepository: gh<_i196.BroadcastRepository>()));
    gh.singleton<_i617.IsClientProfileCreatedActiveUsecase>(() =>
        _i617.IsClientProfileCreatedActiveUsecaseImpl(
            clientProfileRepository: gh<_i627.ClientProfileRepository>()));
    gh.singleton<_i645.ListenToEventsUsecase>(() =>
        _i645.LogInUsecaseImpl(authRepository: gh<_i20.AuthRepository>()));
    gh.singleton<_i949.AuthenticateUserUsecase>(() =>
        _i949.AuthenticateUserUsecaseImpl(
            authRepository: gh<_i20.AuthRepository>()));
    gh.singleton<_i955.CreateAccountUsecase>(() =>
        _i955.CreateAccountUsecaseImpl(
            authRepository: gh<_i20.AuthRepository>()));
    gh.singleton<_i541.AddUserUsecase>(() => _i541.AddUserUsecaseImpl(
        clientProfileRepository: gh<_i627.ClientProfileRepository>()));
    gh.singleton<_i702.AddClientWeightUsecase>(() =>
        _i702.AddClientWeightUsecaseImpl(
            clientProfileRepository: gh<_i627.ClientProfileRepository>()));
    gh.factory<_i677.ClientweightsCubit>(
        () => _i677.ClientweightsCubit(gh<_i702.AddClientWeightUsecase>()));
    gh.singleton<_i899.IsUserActiveUsecase>(() => _i899.IsUserActiveUsecaseImpl(
        clientProfileRepository: gh<_i627.ClientProfileRepository>()));
    gh.singleton<_i75.ChatRepository>(() => _i399.ChatRepositoryImpl(
          networkInfo: gh<_i228.NetworkInfo>(),
          localDb: gh<_i392.ChatLocalDatasource>(),
          remoteDb: gh<_i572.ChatRemoteDatasource>(),
          syncQueue: gh<_i663.SyncQueueDao>(),
        ));
    gh.singleton<_i580.AddReactionUsecase>(() => _i580.AddReactionUsecaseImpl(
        broadcastRepository: gh<_i196.BroadcastRepository>()));
    gh.singleton<_i429.UpdateMessageUsecase>(() =>
        _i429.UpdateMessageUsecaseImpl(
            chatRepository: gh<_i75.ChatRepository>()));
    gh.singleton<_i781.GetClientsUsecaseUsecase>(() =>
        _i781.GetClientsUsecaseUsecaseImpl(
            clientProfileRepository: gh<_i627.ClientProfileRepository>()));
    gh.singleton<_i262.WatchMessagesByChatIdUsecase>(() =>
        _i262.WatchMessagesByChatIdUsecaseImpl(
            chatRepository: gh<_i75.ChatRepository>()));
    gh.singleton<_i995.FetchAnnouncementsPaginatedUsecase>(() =>
        _i995.FetchAnnouncementsPaginatedUsecaseImpl(
            broadcastRepository: gh<_i196.BroadcastRepository>()));
    gh.factory<_i1009.PostAnnouncementCubit>(() =>
        _i1009.PostAnnouncementCubit(gh<_i671.PostAnnouncementUsecase>()));
    gh.singleton<_i447.LogOutUsecase>(() =>
        _i447.LogOutUsecaseImpl(authRepository: gh<_i20.AuthRepository>()));
    gh.singleton<_i27.WatchNewAnnouncementsUsecase>(() =>
        _i27.WatchNewAnnouncementsUsecaseImpl(
            broadcastRepository: gh<_i196.BroadcastRepository>()));
    gh.singleton<_i732.WatchCommentsByAnnouncementIdUsecase>(() =>
        _i732.WatchCommentsByAnnouncementIdUsecaseImpl(
            broadcastRepository: gh<_i196.BroadcastRepository>()));
    gh.factory<_i596.GetclientweightsCubit>(
        () => _i596.GetclientweightsCubit(gh<_i535.GetClientWeightsUsecase>()));
    gh.singleton<_i864.UpdateUserUsecase>(() => _i864.UpdateUserUsecaseImpl(
        clientProfileRepository: gh<_i627.ClientProfileRepository>()));
    gh.singleton<_i92.SendNotificationUsecase>(() =>
        _i92.SendNotificationUsecaseImpl(
            broadcastRepository: gh<_i196.BroadcastRepository>()));
    gh.singleton<_i198.WorkoutHistoryRepository>(
        () => _i473.WorkoutHistoryRepositoryImpl(
              gh<_i663.SyncQueueDao>(),
              networkInfo: gh<_i228.NetworkInfo>(),
              local: gh<_i615.WorkoutHistoryLocalDataSource>(),
              remote: gh<_i352.WorkoutHistoryRemoteDataSource>(),
            ));
    gh.singleton<_i940.WatchReactionsByAnnouncementIdUsecase>(() =>
        _i940.WatchReactionsByAnnouncementIdUsecaseImpl(
            broadcastRepository: gh<_i196.BroadcastRepository>()));
    gh.singleton<_i841.GetClientByIdUsecase>(() =>
        _i841.GetClientByIdUsecaseImpl(
            clientProfileRepository: gh<_i627.ClientProfileRepository>()));
    gh.singleton<_i953.AddCommentUsecase>(() => _i953.AddCommentUsecaseImpl(
        broadcastRepository: gh<_i196.BroadcastRepository>()));
    gh.singleton<_i1026.GetGymsUsecase>(() => _i1026.GetGymsUsecaseImpl(
        clientProfileRepository: gh<_i627.ClientProfileRepository>()));
    gh.factory<_i729.WatchMessagesbyChatIdCubit>(() =>
        _i729.WatchMessagesbyChatIdCubit(
            gh<_i262.WatchMessagesByChatIdUsecase>()));
    gh.singleton<_i17.WatchAnnouncementUsecase>(() =>
        _i17.WatchAnnouncementUsecaseImpl(
            broadcastRepository: gh<_i196.BroadcastRepository>()));
    gh.factory<_i441.GetworkoutplanCubit>(() =>
        _i441.GetworkoutplanCubit(gh<_i91.GetWorkoutPlansForClientUsecase>()));
    gh.factory<_i41.WorkoutManagementBloc>(() => _i41.WorkoutManagementBloc(
          gh<_i139.GetExercisesUsecase>(),
          gh<_i853.CreateWorkoutPlanUsecase>(),
          gh<_i120.GetWorkoutPlansUsecase>(),
          gh<_i430.UpdateWorkoutPlanUsecase>(),
          gh<_i282.AssignWorkoutPlanUsecase>(),
          gh<_i91.GetWorkoutPlansForClientUsecase>(),
          gh<_i175.DeleteAssignedWorkoutPlanUsecase>(),
          gh<_i711.DeleteWorkoutPlanUsecase>(),
          gh<_i661.UpdateAssignedWorkoutPlanUsecase>(),
          gh<_i439.GetWorkoutPlanByIdUsecase>(),
        ));
    gh.singleton<_i1069.GetEmojisUsecase>(() => _i1069.GetEmojisUsecaseImpl(
        broadcastRepository: gh<_i196.BroadcastRepository>()));
    gh.factory<_i695.GetGymsCubit>(
        () => _i695.GetGymsCubit(gh<_i1026.GetGymsUsecase>()));
    gh.singleton<_i119.GetWorkoutHistoryUsecase>(() =>
        _i119.GetWorkoutHistoryUsecaseImpl(
            workoutHistoryRepository: gh<_i198.WorkoutHistoryRepository>()));
    gh.factory<_i1059.GetEmojisCubit>(
        () => _i1059.GetEmojisCubit(gh<_i1069.GetEmojisUsecase>()));
    gh.factory<_i268.ClientProfileBloc>(() => _i268.ClientProfileBloc(
          gh<_i541.AddUserUsecase>(),
          gh<_i864.UpdateUserUsecase>(),
          gh<_i617.IsClientProfileCreatedActiveUsecase>(),
          gh<_i899.IsUserActiveUsecase>(),
          gh<_i841.GetClientByIdUsecase>(),
        ));
    gh.singleton<_i177.MarkEventListenedUsecase>(() =>
        _i177.MarkEventListenedUsecaseImpl(
            syncManagerRepository: gh<_i273.SyncManagerRepository>()));
    gh.factory<_i108.WatchCommentsByAnnouncmentIdCubit>(() =>
        _i108.WatchCommentsByAnnouncmentIdCubit(
            gh<_i732.WatchCommentsByAnnouncementIdUsecase>()));
    gh.singleton<_i85.EventListenerUsecase>(() => _i85.EventListenerUsecaseImpl(
        syncManagerRepository: gh<_i273.SyncManagerRepository>()));
    gh.singleton<_i798.CheckConnectivityUsecase>(() =>
        _i798.CheckConnectivityUsecaseImpl(
            syncManagerRepository: gh<_i273.SyncManagerRepository>()));
    gh.factory<_i843.WatchAnnouncementCubit>(() => _i843.WatchAnnouncementCubit(
          gh<_i17.WatchAnnouncementUsecase>(),
          gh<_i995.FetchAnnouncementsPaginatedUsecase>(),
          gh<_i27.WatchNewAnnouncementsUsecase>(),
        ));
    gh.factory<_i812.TrainerProfileBloc>(
        () => _i812.TrainerProfileBloc(gh<_i781.GetClientsUsecaseUsecase>()));
    gh.singleton<_i208.LogWorkoutHistoryUsecase>(() =>
        _i208.LogWorkoutHistoryUsecaseImpl(
            workoutHistoryRepository: gh<_i198.WorkoutHistoryRepository>()));
    gh.factory<_i764.DeleteAccountCubit>(
        () => _i764.DeleteAccountCubit(gh<_i189.DeleteAccountUsecase>()));
    gh.singleton<_i250.GetChatUsecase>(() =>
        _i250.GetChatUsecaseImpl(chatRepository: gh<_i75.ChatRepository>()));
    gh.factory<_i90.WatchReactionsbyAnnouncmentIdCubit>(() =>
        _i90.WatchReactionsbyAnnouncmentIdCubit(
            gh<_i940.WatchReactionsByAnnouncementIdUsecase>()));
    gh.factory<_i70.AuthenticationBloc>(() => _i70.AuthenticationBloc(
          authenticateUserUsecase: gh<_i949.AuthenticateUserUsecase>(),
          createAccountUsecase: gh<_i955.CreateAccountUsecase>(),
          logInUsecase: gh<_i831.LogInUsecase>(),
          logOutUsecase: gh<_i447.LogOutUsecase>(),
          forgotPasswordUsecase: gh<_i988.ForgotPasswordUsecase>(),
          listenToEventsUsecase: gh<_i645.ListenToEventsUsecase>(),
        ));
    gh.singleton<_i212.WatchChatStreamUsecase>(() =>
        _i212.WatchChatStreamUsecaseImpl(
            chatRepository: gh<_i75.ChatRepository>()));
    gh.singleton<_i680.StartChatUsecase>(() =>
        _i680.StartChatUsecaseImpl(chatRepository: gh<_i75.ChatRepository>()));
    gh.singleton<_i1019.SendMessageUsecase>(() => _i1019.SendMessageUsecaseImpl(
        chatRepository: gh<_i75.ChatRepository>()));
    gh.factory<_i64.UpdateMessageCubit>(
        () => _i64.UpdateMessageCubit(gh<_i429.UpdateMessageUsecase>()));
    gh.factory<_i556.StartChatCubit>(
        () => _i556.StartChatCubit(gh<_i680.StartChatUsecase>()));
    gh.factory<_i942.WorkoutHistoryBloc>(() => _i942.WorkoutHistoryBloc(
          gh<_i208.LogWorkoutHistoryUsecase>(),
          gh<_i119.GetWorkoutHistoryUsecase>(),
        ));
    gh.factory<_i797.AddReactionCubit>(
        () => _i797.AddReactionCubit(gh<_i580.AddReactionUsecase>()));
    gh.factory<_i397.SendMessageCubit>(
        () => _i397.SendMessageCubit(gh<_i1019.SendMessageUsecase>()));
    gh.factory<_i1041.SendNotificationCubit>(
        () => _i1041.SendNotificationCubit(gh<_i92.SendNotificationUsecase>()));
    gh.factory<_i219.SyncmanagerBloc>(() => _i219.SyncmanagerBloc(
          gh<_i798.CheckConnectivityUsecase>(),
          gh<_i85.EventListenerUsecase>(),
          gh<_i177.MarkEventListenedUsecase>(),
        ));
    gh.factory<_i1002.AddcommentCubit>(
        () => _i1002.AddcommentCubit(gh<_i953.AddCommentUsecase>()));
    gh.factory<_i156.GetChatCubit>(
        () => _i156.GetChatCubit(gh<_i250.GetChatUsecase>()));
    gh.factory<_i962.WatchChatStreamCubit>(
        () => _i962.WatchChatStreamCubit(gh<_i212.WatchChatStreamUsecase>()));
    return this;
  }
}

class _$RegisterModule extends _i19.RegisterModule {}
