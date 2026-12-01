import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/enums/app_loading.dart';
import 'support_repository.dart';
import 'support_state.dart';

class SupportCubit extends Cubit<SupportState> {
  SupportCubit(this._repository) : super(const SupportState());

  final SupportRepository _repository;

  Future<void> load() async {
    emit(state.copyWith(status: AppLoading.loading, errorMessage: ''));
    final result = await _repository.list();
    if (isClosed) return;
    result.when(
      success: (tickets) {
        emit(
          state.copyWith(
            status: AppLoading.success,
            tickets: tickets,
            errorMessage: '',
          ),
        );
      },
      failure: (error) {
        emit(
          state.copyWith(status: AppLoading.error, errorMessage: error.message),
        );
      },
    );
  }

  Future<bool> submit({
    required String type,
    required String description,
    String? imagePath,
  }) async {
    emit(state.copyWith(submitStatus: AppLoading.loading, errorMessage: ''));
    final result = await _repository.create(
      type: type,
      description: description,
      imagePath: imagePath,
    );
    if (isClosed) return false;
    return result.when(
      success: (ticket) {
        emit(
          state.copyWith(
            status: AppLoading.success,
            submitStatus: AppLoading.success,
            tickets: [ticket, ...state.tickets],
            errorMessage: '',
          ),
        );
        return true;
      },
      failure: (error) {
        emit(
          state.copyWith(
            submitStatus: AppLoading.error,
            errorMessage: error.message,
          ),
        );
        return false;
      },
    );
  }
}
