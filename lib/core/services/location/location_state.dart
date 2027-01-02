import 'package:equatable/equatable.dart';
import 'package:geolocator/geolocator.dart';

import 'app_lat_lng.dart';

class LocationState extends Equatable {
  const LocationState({
    this.permission = LocationPermission.unableToDetermine,
    this.position,
    this.isLoading = false,
    this.errorMessage = '',
    this.serviceEnabled = true,
  });

  final LocationPermission permission;
  final AppLatLng? position;
  final bool isLoading;
  final String errorMessage;
  final bool serviceEnabled;

  bool get isGranted =>
      permission == LocationPermission.whileInUse ||
      permission == LocationPermission.always;

  bool get isDeniedForever => permission == LocationPermission.deniedForever;

  bool get hasPosition => position?.isValid ?? false;

  /// Device location is off, or the OS will not show another permission prompt.
  bool get needsSettings => !serviceEnabled || isDeniedForever;

  LocationState copyWith({
    LocationPermission? permission,
    AppLatLng? position,
    bool? isLoading,
    String? errorMessage,
    bool? serviceEnabled,
    bool clearPosition = false,
    bool clearError = false,
  }) {
    return LocationState(
      permission: permission ?? this.permission,
      position: clearPosition ? null : position ?? this.position,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? '' : errorMessage ?? this.errorMessage,
      serviceEnabled: serviceEnabled ?? this.serviceEnabled,
    );
  }

  @override
  List<Object?> get props => [
    permission,
    position,
    isLoading,
    errorMessage,
    serviceEnabled,
  ];
}
