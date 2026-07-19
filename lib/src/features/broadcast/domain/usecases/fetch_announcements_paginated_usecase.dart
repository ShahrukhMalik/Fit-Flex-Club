import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:fit_flex_club/src/core/util/error/failures.dart';
import 'package:fit_flex_club/src/core/util/usecase/usecase.dart';
import 'package:fit_flex_club/src/features/broadcast/data/models/paginated_result.dart';
import 'package:fit_flex_club/src/features/broadcast/domain/repositories/broadcast_repository.dart';
import 'package:fit_flex_club/src/features/broadcast/domain/usecases/broadcast_usecase.dart';
import 'package:injectable/injectable.dart';

/// Parameters for fetching paginated announcements
class FetchAnnouncementsPaginatedParams extends Equatable {
  /// `createdAt` millis of the last item already loaded; null for the first page.
  final int? lastCreatedAt;
  final int limit;

  const FetchAnnouncementsPaginatedParams({
    this.lastCreatedAt,
    this.limit = 10,
  });

  @override
  List<Object?> get props => [lastCreatedAt, limit];
}

/// Use case for fetching paginated announcements
abstract class FetchAnnouncementsPaginatedUsecase extends BroadcastUsecase
    implements
        UseCase<PaginatedAnnouncementsResult,
            FetchAnnouncementsPaginatedParams> {}

@Singleton(as: FetchAnnouncementsPaginatedUsecase)
class FetchAnnouncementsPaginatedUsecaseImpl
    extends FetchAnnouncementsPaginatedUsecase {
  final BroadcastRepository broadcastRepository;

  FetchAnnouncementsPaginatedUsecaseImpl({required this.broadcastRepository});

  @override
  Future<Either<Failures, PaginatedAnnouncementsResult>> call(
    FetchAnnouncementsPaginatedParams params,
  ) {
    return broadcastRepository.fetchAnnouncementsPaginated(
      lastCreatedAt: params.lastCreatedAt,
      limit: params.limit,
    );
  }
}
