import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../home/cubit/home_repository.dart';
import '../../home/model/areana_models.dart';

class BookingVenueState extends Equatable {
  const BookingVenueState({this.detail});

  final AreanaVenueDetail? detail;

  BookingVenueState copyWith({AreanaVenueDetail? detail}) {
    return BookingVenueState(detail: detail ?? this.detail);
  }

  @override
  List<Object?> get props => [detail];
}

/// Venue facts for a booking. One detail request, no related venues or reviews.
class BookingVenueCubit extends Cubit<BookingVenueState> {
  BookingVenueCubit(this._repository, this.venueId)
    : super(const BookingVenueState()) {
    if (venueId.isNotEmpty) {
      load();
    }
  }

  final HomeRepository _repository;
  final String venueId;

  Future<void> load() async {
    final result = await _repository.fetchVenueDetail(venueId);
    if (isClosed) return;
    result.when(
      success: (detail) => emit(state.copyWith(detail: detail)),
      failure: (_) {},
    );
  }
}
