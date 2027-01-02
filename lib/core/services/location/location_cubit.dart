import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';

import 'location_service.dart';
import 'location_state.dart';

/// ReelStay-style permission + one-shot position for Near me / maps.
class LocationCubit extends Cubit<LocationState> {
  LocationCubit(this._service) : super(const LocationState());

  final LocationService _service;
  Future<void>? _inFlight;
  Future<void>? _accessInFlight;

  Future<void> checkPermission() => ensurePermission(fetchLocation: true);

  /// User tap on Near me Enable / Settings. Prompts in-app when possible,
  /// otherwise opens the system screen that can unblock location.
  Future<void> requestAccess() async {
    final existing = _accessInFlight;
    if (existing != null) return existing;

    final future = _requestAccess();
    _accessInFlight = future;
    try {
      await future;
    } finally {
      if (identical(_accessInFlight, future)) _accessInFlight = null;
    }
  }

  Future<void> _requestAccess() async {
    await ensurePermission(fetchLocation: true);
    if (isClosed) return;
    if (!state.hasPosition && state.needsSettings) {
      await openSettings();
    }
  }

  Future<void> ensurePermission({bool fetchLocation = false}) async {
    final existing = _inFlight;
    if (existing != null) {
      await existing;
      if (fetchLocation &&
          state.serviceEnabled &&
          state.isGranted &&
          !state.hasPosition) {
        await _readPosition();
      }
      return;
    }

    final future = _ensurePermission(fetchLocation: fetchLocation);
    _inFlight = future;
    try {
      await future;
    } finally {
      if (identical(_inFlight, future)) _inFlight = null;
    }
  }

  Future<void> _ensurePermission({required bool fetchLocation}) async {
    emit(state.copyWith(isLoading: fetchLocation, clearError: true));

    try {
      final serviceEnabled = await _service.isServiceEnabled();
      if (isClosed) return;

      var permission = await _service.checkPermission();
      if (isClosed) return;

      // Location-off must be detected before a permission prompt. On iOS the
      // prompt is silent while Location Services is disabled, so Enable looked
      // like a no-op.
      if (!serviceEnabled) {
        _fail(
          'Location services are off. Turn them on to find nearby courts.',
          permission: permission,
          serviceEnabled: false,
        );
        return;
      }

      if (permission == LocationPermission.deniedForever) {
        _fail(
          'Location access is turned off. Enable it in Settings to see courts near you.',
          permission: permission,
          serviceEnabled: true,
        );
        return;
      }

      if (!_isGranted(permission)) {
        permission = await _service.requestPermission();
        if (isClosed) return;
      }

      if (!_isGranted(permission)) {
        _fail(
          permission == LocationPermission.deniedForever
              ? 'Location access is turned off. Enable it in Settings to see courts near you.'
              : 'Allow location access to see courts near you.',
          permission: permission,
          serviceEnabled: true,
        );
        return;
      }

      emit(
        state.copyWith(
          permission: permission,
          serviceEnabled: true,
          clearError: true,
        ),
      );
      if (fetchLocation) await _readPosition();
    } catch (_) {
      _fail('Could not check location access.');
    }
  }

  Future<void> refreshPosition() async {
    if (!state.isGranted || !state.serviceEnabled) {
      await ensurePermission(fetchLocation: true);
      return;
    }
    await _readPosition();
  }

  Future<void> openSettings() async {
    try {
      final serviceEnabled = await _service.isServiceEnabled();
      if (!serviceEnabled) {
        await _service.openLocationSettings();
        return;
      }
      final permission = await _service.checkPermission();
      if (permission == LocationPermission.deniedForever) {
        await _service.openAppSettings();
        return;
      }
      await _service.openLocationSettings();
    } catch (_) {
      // Settings intents can fail on unsupported platforms; keep current UI.
    }
  }

  Future<void> _readPosition() async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final position = await _service.currentPosition();
      if (isClosed) return;
      if (position == null || !position.isValid) {
        _fail('Could not read your current location.');
        return;
      }
      emit(
        state.copyWith(
          position: position,
          isLoading: false,
          serviceEnabled: true,
          clearError: true,
        ),
      );
    } catch (_) {
      _fail('Could not read your current location.');
    }
  }

  void _fail(
    String message, {
    LocationPermission? permission,
    bool? serviceEnabled,
  }) {
    if (isClosed) return;
    emit(
      state.copyWith(
        permission: permission,
        isLoading: false,
        errorMessage: message,
        serviceEnabled: serviceEnabled,
      ),
    );
  }

  static bool _isGranted(LocationPermission permission) =>
      permission == LocationPermission.whileInUse ||
      permission == LocationPermission.always;
}
