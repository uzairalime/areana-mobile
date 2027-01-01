import 'dart:async' show unawaited;

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/enums/app_loading.dart';
import '../../../core/services/analytics_service.dart';
import '../../../core/services/locator.dart';
import '../model/areana_models.dart';
import '../model/sport_game.dart';
import '../model/venue.dart';
import 'home_repository.dart';

class VenueDetailState extends Equatable {
  const VenueDetailState({
    this.status = AppLoading.initial,
    this.errorMessage = '',
    this.detail,
    this.reviews = const [],
    this.hasMoreReviews = false,
    this.related = const [],
    this.relatedStatus = AppLoading.initial,
  });

  final AppLoading status;
  final String errorMessage;
  final AreanaVenueDetail? detail;
  final List<AreanaReview> reviews;
  final bool hasMoreReviews;
  final List<Venue> related;
  final AppLoading relatedStatus;

  VenueDetailState copyWith({
    AppLoading? status,
    String? errorMessage,
    AreanaVenueDetail? detail,
    List<AreanaReview>? reviews,
    bool? hasMoreReviews,
    List<Venue>? related,
    AppLoading? relatedStatus,
  }) {
    return VenueDetailState(
      status: status ?? this.status,
      errorMessage: errorMessage ?? this.errorMessage,
      detail: detail ?? this.detail,
      reviews: reviews ?? this.reviews,
      hasMoreReviews: hasMoreReviews ?? this.hasMoreReviews,
      related: related ?? this.related,
      relatedStatus: relatedStatus ?? this.relatedStatus,
    );
  }

  @override
  List<Object?> get props => [
    status,
    errorMessage,
    detail,
    reviews,
    hasMoreReviews,
    related,
    relatedStatus,
  ];
}

/// Same-sport venues first, then same-city extras. The open venue is dropped.
List<Venue> pickRelatedVenues({
  required String venueId,
  required List<Venue> primary,
  List<Venue> extra = const [],
  int limit = 8,
}) {
  final seen = <String>{venueId};
  final picked = <Venue>[];
  for (final venue in [...primary, ...extra]) {
    if (venue.id.isEmpty || !seen.add(venue.id)) continue;
    picked.add(venue);
    if (picked.length >= limit) break;
  }
  return picked;
}

class VenueDetailCubit extends Cubit<VenueDetailState> {
  VenueDetailCubit(this._repository, this.venueId)
    : super(const VenueDetailState()) {
    load();
  }

  final HomeRepository _repository;
  final String venueId;

  Future<void> load() async {
    emit(
      state.copyWith(
        status: AppLoading.loading,
        errorMessage: '',
        related: const [],
        relatedStatus: AppLoading.initial,
      ),
    );
    final result = await _repository.fetchVenueDetail(venueId);
    if (isClosed) return;
    await result.when(
      success: (detail) async {
        emit(state.copyWith(status: AppLoading.success, detail: detail));
        await _repository.postVenueEvent(venueId: venueId, type: 'view');
        unawaited(maybeGet<AnalyticsService>()?.logVenueView(venueId));
        await Future.wait([loadPreviewReviews(), loadRelated(detail.venue)]);
      },
      failure: (error) {
        emit(
          state.copyWith(status: AppLoading.error, errorMessage: error.message),
        );
      },
    );
  }

  Future<void> loadPreviewReviews() async {
    final result = await _repository.fetchVenueReviews(venueId, limit: 4);
    if (isClosed) return;
    final page = result.dataOrNull;
    if (page == null) return;
    if (page.items.isEmpty) {
      final google = await _repository.fetchVenueGoogleReviews(venueId);
      if (isClosed) return;
      final items = google.dataOrNull ?? const <AreanaReview>[];
      emit(
        state.copyWith(
          reviews: items,
          hasMoreReviews: items.isNotEmpty,
        ),
      );
      return;
    }
    emit(
      state.copyWith(
        reviews: page.items,
        hasMoreReviews: page.hasMore || page.items.length >= 4,
      ),
    );
  }

  Future<void> loadRelated(AreanaVenue source) async {
    emit(state.copyWith(relatedStatus: AppLoading.loading));
    final sport = SportGame.apiName(
      source.sports.isNotEmpty ? source.sports.first : null,
    );
    final city = source.city.trim();
    final primary = await _repository.fetchVenues(
      sport: sport,
      city: sport == null && city.isNotEmpty ? city : null,
      sort: 'rating',
      limit: 8,
    );
    if (isClosed) return;
    if (primary.isError) {
      emit(state.copyWith(relatedStatus: AppLoading.error, related: const []));
      return;
    }
    final first =
        primary.dataOrNull?.items.map((item) => item.toVenue()).toList() ??
        const <Venue>[];
    var picked = pickRelatedVenues(venueId: venueId, primary: first);
    if (picked.length < 4 && sport != null && city.isNotEmpty) {
      final extra = await _repository.fetchVenues(
        city: city,
        sort: 'rating',
        limit: 8,
      );
      if (isClosed) return;
      final more = extra.dataOrNull?.items
          .map((item) => item.toVenue())
          .toList();
      if (more != null) {
        picked = pickRelatedVenues(
          venueId: venueId,
          primary: picked,
          extra: more,
        );
      }
    }
    if (isClosed) return;
    emit(state.copyWith(related: picked, relatedStatus: AppLoading.success));
  }
}

class CourtDetailState extends Equatable {
  const CourtDetailState({
    this.status = AppLoading.initial,
    this.errorMessage = '',
    this.detail,
    this.reviews = const [],
    this.hasMoreReviews = false,
  });

  final AppLoading status;
  final String errorMessage;
  final AreanaCourtDetail? detail;
  final List<AreanaReview> reviews;
  final bool hasMoreReviews;

  CourtDetailState copyWith({
    AppLoading? status,
    String? errorMessage,
    AreanaCourtDetail? detail,
    List<AreanaReview>? reviews,
    bool? hasMoreReviews,
  }) {
    return CourtDetailState(
      status: status ?? this.status,
      errorMessage: errorMessage ?? this.errorMessage,
      detail: detail ?? this.detail,
      reviews: reviews ?? this.reviews,
      hasMoreReviews: hasMoreReviews ?? this.hasMoreReviews,
    );
  }

  @override
  List<Object?> get props => [status, errorMessage, detail, reviews];
}

class CourtDetailCubit extends Cubit<CourtDetailState> {
  CourtDetailCubit(this._repository, this.courtId)
    : super(const CourtDetailState()) {
    load();
  }

  final HomeRepository _repository;
  final String courtId;
  String? _reviewCursor;

  Future<void> load() async {
    emit(state.copyWith(status: AppLoading.loading, errorMessage: ''));
    final result = await _repository.fetchCourtDetail(courtId);
    if (isClosed) return;
    await result.when(
      success: (detail) async {
        emit(state.copyWith(status: AppLoading.success, detail: detail));
        await _repository.postVenueEvent(
          venueId: detail.venueId,
          type: 'court_view',
          courtId: courtId,
        );
        unawaited(
          maybeGet<AnalyticsService>()?.logCourtView(
            venueId: detail.venueId,
            courtId: courtId,
          ),
        );
        await loadMoreReviews();
      },
      failure: (error) {
        emit(
          state.copyWith(status: AppLoading.error, errorMessage: error.message),
        );
      },
    );
  }

  Future<void> loadMoreReviews() async {
    final result = await _repository.fetchCourtReviews(
      courtId,
      cursor: _reviewCursor,
    );
    if (isClosed) return;
    result.when(
      success: (page) {
        _reviewCursor = page.nextCursor;
        emit(
          state.copyWith(
            reviews: [...state.reviews, ...page.items],
            hasMoreReviews: page.hasMore,
          ),
        );
      },
      failure: (_) {},
    );
  }
}
