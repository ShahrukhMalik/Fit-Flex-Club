import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:fit_flex_club/src/core/util/error/failures.dart';
import 'package:fit_flex_club/src/core/util/usecase/usecase.dart';
import 'package:fit_flex_club/src/features/broadcast/domain/entities/announcement_entity.dart';
import 'package:fit_flex_club/src/features/broadcast/domain/repositories/broadcast_repository.dart';
import 'package:fit_flex_club/src/features/broadcast/domain/usecases/broadcast_usecase.dart';
import 'package:injectable/injectable.dart';

class WatchNewAnnouncementsParams extends Equatable {
  /// `createdAt` millis of the newest already-loaded announcement.
  final int afterCreatedAt;

  const WatchNewAnnouncementsParams({required this.afterCreatedAt});

  @override
  List<Object?> get props => [afterCreatedAt];
}

/// Streams announcements created after a cursor, so the feed can prepend new
/// posts without reloading the whole list.
abstract class WatchNewAnnouncementsUsecase extends BroadcastUsecase
    implements
        UseCase<Stream<List<Announcement>>, WatchNewAnnouncementsParams> {}

@Singleton(as: WatchNewAnnouncementsUsecase)
class WatchNewAnnouncementsUsecaseImpl extends WatchNewAnnouncementsUsecase {
  final BroadcastRepository broadcastRepository;

  WatchNewAnnouncementsUsecaseImpl({required this.broadcastRepository});

  @override
  Future<Either<Failures, Stream<List<Announcement>>>> call(
    WatchNewAnnouncementsParams params,
  ) {
    return broadcastRepository.watchNewAnnouncements(
      afterCreatedAt: params.afterCreatedAt,
    );
  }
}
