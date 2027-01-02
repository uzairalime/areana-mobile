import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/enums/app_loading.dart';
import '../../../core/services/api_result.dart';
import '../../../core/services/session_cubit.dart';
import '../../auth/model/user_model.dart';
import '../model/notification_prefs.dart';
import '../model/profile_overview.dart';
import 'profile_repository.dart';
import 'profile_state.dart';

/// Result of one favorite tap after the request finishes.
enum FavoriteChange { saved, removed, unchanged }

class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit(this._repository, this._session) : super(const ProfileState());

  final ProfileRepository _repository;
  final SessionCubit _session;
  var _savedIdsHydrated = false;
  String? _savedIdsUserId;
  String? _savedIdsLoadingFor;
  int _savedIdsRequestId = 0;
  int _overviewRequestId = 0;
  String? _overviewLoadingFor;
  UserModel? _overviewLoadingUser;

  final formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final emailController = TextEditingController();
  final cityController = TextEditingController();

  /// Start the hub fetch as soon as the dashboard is up, without a
  /// second shimmer when the profile tab opens.
  Future<void> ensureLoaded() async {
    if (!_session.state.isAuthenticated) {
      _overviewRequestId++;
      _overviewLoadingFor = null;
      _overviewLoadingUser = null;
      if (!isClosed &&
          (state.overview != null || state.status != AppLoading.initial)) {
        emit(const ProfileState());
      }
      return;
    }
    final sessionUser = _session.state.user;
    final userId = sessionUser?.id;
    final cachedUser = state.overview?.user;
    // Same account is not enough: complete-profile keeps the id and
    // rewrites name/phone. Skip only when the cached hub matches session.
    if (cachedUser?.id == userId &&
        state.status.isSuccess &&
        cachedUser == sessionUser) {
      return;
    }
    _adoptSessionUser(sessionUser);
    if (_overviewLoadingFor == userId && _overviewLoadingUser == sessionUser) {
      return;
    }
    return load();
  }

  Future<void> load() async {
    if (!_session.state.isAuthenticated) {
      _overviewRequestId++;
      _overviewLoadingFor = null;
      _overviewLoadingUser = null;
      if (!isClosed) emit(const ProfileState());
      return;
    }
    final sessionUser = _session.state.user;
    final userId = sessionUser?.id;
    final id = ++_overviewRequestId;
    _overviewLoadingFor = userId;
    _overviewLoadingUser = sessionUser;
    final showLoading =
        state.overview == null || state.overview!.user.id != userId;
    emit(
      state.copyWith(
        status: showLoading ? AppLoading.loading : state.status,
        errorMessage: '',
      ),
    );
    final result = await _repository.fetchOverview();
    if (isClosed || id != _overviewRequestId) return;
    _overviewLoadingFor = null;
    _overviewLoadingUser = null;
    result.when(
      success: (overview) {
        final next = _overviewPreferringSession(overview);
        _syncControllers(next.user);
        emit(
          state.copyWith(
            status: AppLoading.success,
            overview: _overviewKeepingSavedCount(next),
            selectedSports: [...next.user.favouriteSports],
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

  Future<void> saveProfile({String? phone, String? photoPath}) async {
    if (!(formKey.currentState?.validate() ?? false)) return;
    emit(state.copyWith(saveStatus: AppLoading.loading, errorMessage: ''));
    final result = await _repository.updateProfile(
      name: nameController.text.trim(),
      phone: (phone ?? phoneController.text).trim(),
      city: cityController.text.trim(),
      favouriteSports: state.selectedSports,
      avatarPath: photoPath,
    );
    if (isClosed) return;
    result.when(
      success: (user) {
        final overview = state.overview?.copyWith(user: user);
        emit(
          state.copyWith(
            saveStatus: AppLoading.success,
            overview: overview,
            errorMessage: '',
          ),
        );
      },
      failure: (error) {
        emit(
          state.copyWith(
            saveStatus: AppLoading.error,
            errorMessage: error.message,
          ),
        );
      },
    );
  }

  void toggleSport(String sportId) {
    final next = [...state.selectedSports];
    if (next.contains(sportId)) {
      next.remove(sportId);
    } else {
      next.add(sportId);
    }
    emit(state.copyWith(selectedSports: next));
  }

  Future<void> savePaymentPreference(String value) async {
    emit(state.copyWith(saveStatus: AppLoading.loading, errorMessage: ''));
    final result = await _repository.updateProfile(paymentPreference: value);
    if (isClosed) return;
    _handleUserSave(result);
  }

  Future<void> setTwoStep(bool enabled) async {
    emit(state.copyWith(actionStatus: AppLoading.loading, errorMessage: ''));
    final result = await _repository.updateProfile(twoStepEnabled: enabled);
    if (isClosed) return;
    result.when(
      success: (user) {
        emit(
          state.copyWith(
            actionStatus: AppLoading.success,
            overview: state.overview?.copyWith(user: user),
            errorMessage: '',
          ),
        );
      },
      failure: (error) {
        emit(
          state.copyWith(
            actionStatus: AppLoading.error,
            errorMessage: error.message,
          ),
        );
      },
    );
  }

  // No change-password: players sign in with email OTP, and the
  // Areana API has no password-change endpoint for players.
  Future<bool> deleteAccount() async {
    emit(state.copyWith(actionStatus: AppLoading.loading, errorMessage: ''));
    final result = await _repository.deleteAccount();
    if (isClosed) return false;
    return result.when(
      success: (_) async {
        await _session.clear();
        emit(state.copyWith(actionStatus: AppLoading.success));
        return true;
      },
      failure: (error) {
        emit(
          state.copyWith(
            actionStatus: AppLoading.error,
            errorMessage: error.message,
          ),
        );
        return false;
      },
    );
  }

  Future<void> loadNotificationPrefs() async {
    emit(state.copyWith(status: AppLoading.loading, errorMessage: ''));
    final result = await _repository.fetchNotificationPrefs();
    if (isClosed) return;
    result.when(
      success: (prefs) {
        emit(
          state.copyWith(
            status: AppLoading.success,
            notificationPrefs: prefs,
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

  Future<void> updateNotificationPrefs(NotificationPrefs prefs) async {
    emit(
      state.copyWith(
        notificationPrefs: prefs,
        actionStatus: AppLoading.loading,
        errorMessage: '',
      ),
    );
    final result = await _repository.updateNotificationPrefs(prefs);
    if (isClosed) return;
    result.when(
      success: (next) {
        emit(
          state.copyWith(
            notificationPrefs: next,
            actionStatus: AppLoading.success,
          ),
        );
      },
      failure: (error) {
        emit(
          state.copyWith(
            actionStatus: AppLoading.error,
            errorMessage: error.message,
          ),
        );
      },
    );
  }

  Future<void> loadSavedVenues() async {
    final userId = _session.state.user?.id;
    final requestId = ++_savedIdsRequestId;
    _savedIdsLoadingFor = null;
    emit(state.copyWith(status: AppLoading.loading, errorMessage: ''));
    final result = await _repository.fetchSavedVenues();
    if (isClosed ||
        requestId != _savedIdsRequestId ||
        _session.state.user?.id != userId) {
      return;
    }
    result.when(
      success: (venues) {
        _savedIdsHydrated = true;
        _savedIdsUserId = userId;
        emit(
          state.copyWith(
            status: AppLoading.success,
            savedVenues: venues,
            savedVenueIds: [for (final v in venues) v.id],
            overview: _overviewWithSavedCount(venues.length),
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

  /// Hydrates heart state for venue cards without loading full venue objects.
  Future<void> ensureSavedVenueIds() async {
    final userId = _session.state.user?.id;
    if (!_session.state.isAuthenticated || userId == null) {
      _savedIdsRequestId++;
      _savedIdsHydrated = false;
      _savedIdsUserId = null;
      _savedIdsLoadingFor = null;
      if (!isClosed &&
          (state.savedVenueIds.isNotEmpty || state.savedVenues.isNotEmpty)) {
        emit(state.copyWith(savedVenueIds: const [], savedVenues: const []));
      }
      return;
    }
    if (_savedIdsUserId != userId) {
      _savedIdsHydrated = false;
      _savedIdsUserId = userId;
      emit(state.copyWith(savedVenueIds: const [], savedVenues: const []));
    }
    if (_savedIdsHydrated || _savedIdsLoadingFor == userId) return;
    final requestId = ++_savedIdsRequestId;
    final snapshot = state.savedVenueIds.toSet();
    _savedIdsLoadingFor = userId;
    try {
      final result = await _repository.fetchSavedVenueIds();
      if (isClosed ||
          requestId != _savedIdsRequestId ||
          !_session.state.isAuthenticated ||
          _session.state.user?.id != userId) {
        return;
      }
      result.when(
        success: (ids) {
          final current = state.savedVenueIds.toSet();
          final removed = snapshot.difference(current);
          final merged = {
            ...ids.where((id) => !removed.contains(id)),
            ...current.difference(snapshot),
          }.toList();
          _savedIdsHydrated = true;
          emit(
            state.copyWith(
              savedVenueIds: merged,
              overview: _overviewWithSavedCount(merged.length),
              errorMessage: '',
            ),
          );
        },
        failure: (_) {},
      );
    } finally {
      if (requestId == _savedIdsRequestId) _savedIdsLoadingFor = null;
    }
  }

  /// Toggles save. A second tap for the same venue is ignored until this
  /// request finishes, so the heart cannot flip twice in one action.
  Future<FavoriteChange> toggleSavedVenue(String venueId) async {
    if (venueId.isEmpty || state.isFavoriteBusy(venueId)) {
      return FavoriteChange.unchanged;
    }
    final wasSaved = state.isVenueSaved(venueId);
    emit(state.copyWith(busyVenueIds: [...state.busyVenueIds, venueId]));
    try {
      final savedNow = wasSaved
          ? !(await unsaveVenue(venueId))
          : await saveVenue(venueId);
      if (savedNow == wasSaved) return FavoriteChange.unchanged;
      return savedNow ? FavoriteChange.saved : FavoriteChange.removed;
    } finally {
      if (!isClosed) {
        emit(
          state.copyWith(
            busyVenueIds: [
              for (final id in state.busyVenueIds)
                if (id != venueId) id,
            ],
          ),
        );
      }
    }
  }

  Future<bool> saveVenue(String venueId) async {
    if (venueId.isEmpty || state.isVenueSaved(venueId)) return true;

    final previousIds = state.savedVenueIds;
    final nextIds = [...previousIds, venueId];
    emit(
      state.copyWith(
        savedVenueIds: nextIds,
        overview: _overviewWithSavedCount(nextIds.length),
      ),
    );

    final result = await _repository.saveVenue(venueId);
    if (isClosed) return state.isVenueSaved(venueId);
    return result.when(
      success: (_) => true,
      failure: (error) {
        emit(
          state.copyWith(
            savedVenueIds: previousIds,
            overview: _overviewWithSavedCount(previousIds.length),
            errorMessage: error.message,
          ),
        );
        return false;
      },
    );
  }

  /// Returns `true` when unsaved successfully (venue is no longer saved).
  Future<bool> unsaveVenue(String venueId) async {
    if (venueId.isEmpty || !state.isVenueSaved(venueId)) return true;

    final previousVenues = state.savedVenues;
    final previousIds = state.savedVenueIds;
    final nextIds = previousIds.where((id) => id != venueId).toList();
    emit(
      state.copyWith(
        savedVenues: previousVenues.where((v) => v.id != venueId).toList(),
        savedVenueIds: nextIds,
        overview: _overviewWithSavedCount(nextIds.length),
      ),
    );

    final result = await _repository.unsaveVenue(venueId);
    if (isClosed) return !state.isVenueSaved(venueId);
    return result.when(
      success: (_) => true,
      failure: (error) {
        emit(
          state.copyWith(
            savedVenues: previousVenues,
            savedVenueIds: previousIds,
            overview: _overviewWithSavedCount(previousIds.length),
            errorMessage: error.message,
          ),
        );
        return false;
      },
    );
  }

  ProfileOverview? _overviewWithSavedCount(int count) {
    final overview = state.overview;
    if (overview == null) return null;
    return overview.copyWith(
      stats: overview.stats.copyWith(savedVenuesCount: count),
    );
  }

  /// `/users/me` has no favorites total. Keep the count from hydrated
  /// ids, or from the last known overview, so a hub reload cannot
  /// reset My Favourite back to 0.
  ProfileOverview _overviewKeepingSavedCount(ProfileOverview overview) {
    final count = _savedIdsHydrated
        ? state.savedVenueIds.length
        : (state.overview?.stats.savedVenuesCount ??
              overview.stats.savedVenuesCount);
    if (count == overview.stats.savedVenuesCount) return overview;
    return overview.copyWith(
      stats: overview.stats.copyWith(savedVenuesCount: count),
    );
  }

  Future<void> loadReviews() async {
    emit(state.copyWith(status: AppLoading.loading, errorMessage: ''));
    final result = await _repository.fetchReviews();
    if (isClosed) return;
    result.when(
      success: (reviews) {
        emit(
          state.copyWith(
            status: AppLoading.success,
            reviews: reviews,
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

  Future<void> loadHelp() async {
    emit(state.copyWith(status: AppLoading.loading, errorMessage: ''));
    final result = await _repository.fetchHelp();
    if (isClosed) return;
    result.when(
      success: (faqs) {
        emit(
          state.copyWith(
            status: AppLoading.success,
            faqs: faqs,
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

  Future<void> requestDownloadData() async {
    emit(state.copyWith(actionStatus: AppLoading.loading, errorMessage: ''));
    final result = await _repository.requestDownloadData();
    if (isClosed) return;
    result.when(
      success: (_) {
        emit(state.copyWith(actionStatus: AppLoading.success));
      },
      failure: (error) {
        emit(
          state.copyWith(
            actionStatus: AppLoading.error,
            errorMessage: error.message,
          ),
        );
      },
    );
  }

  void clearSaveStatus() {
    if (state.saveStatus.isInitial && state.errorMessage.isEmpty) return;
    emit(state.copyWith(saveStatus: AppLoading.initial, errorMessage: ''));
  }

  void clearActionStatus() {
    if (state.actionStatus.isInitial && state.errorMessage.isEmpty) return;
    emit(state.copyWith(actionStatus: AppLoading.initial, errorMessage: ''));
  }

  /// Paint complete-profile fields immediately. The hub fetch can
  /// finish after that write and must not flash the old empty name.
  void _adoptSessionUser(UserModel? sessionUser) {
    final overview = state.overview;
    if (sessionUser == null ||
        overview == null ||
        overview.user.id != sessionUser.id ||
        overview.user == sessionUser) {
      return;
    }
    _syncControllers(sessionUser);
    emit(state.copyWith(overview: overview.copyWith(user: sessionUser)));
  }

  /// A `/users/me` started before complete-profile can return the
  /// incomplete snapshot after session already has the finished user.
  ProfileOverview _overviewPreferringSession(ProfileOverview overview) {
    final sessionUser = _session.state.user;
    if (sessionUser == null || sessionUser.id != overview.user.id) {
      return overview;
    }
    if (sessionUser.isProfileCompleted && !overview.user.isProfileCompleted) {
      return overview.copyWith(user: sessionUser);
    }
    return overview;
  }

  void _syncControllers(UserModel user) {
    nameController.text = user.name;
    phoneController.text = user.phone;
    emailController.text = user.email;
    cityController.text = user.city;
  }

  void _handleUserSave(ApiResult<UserModel> result) {
    result.when(
      success: (user) {
        emit(
          state.copyWith(
            saveStatus: AppLoading.success,
            overview: state.overview?.copyWith(user: user),
            errorMessage: '',
          ),
        );
      },
      failure: (error) {
        emit(
          state.copyWith(
            saveStatus: AppLoading.error,
            errorMessage: error.message,
          ),
        );
      },
    );
  }

  @override
  Future<void> close() {
    nameController.dispose();
    phoneController.dispose();
    emailController.dispose();
    cityController.dispose();
    return super.close();
  }
}
