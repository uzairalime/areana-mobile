import 'package:arana360/core/services/location/app_lat_lng.dart';
import 'package:arana360/core/services/location/location_cubit.dart';
import 'package:arana360/core/services/location/location_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';

class FakeLocationService extends LocationService {
  bool serviceEnabled = true;
  LocationPermission permission = LocationPermission.denied;
  LocationPermission requestResult = LocationPermission.whileInUse;
  AppLatLng? position = const AppLatLng(latitude: 31.5204, longitude: 74.3587);
  var requestPermissionCalls = 0;
  var openLocationSettingsCalls = 0;
  var openAppSettingsCalls = 0;
  var currentPositionCalls = 0;

  @override
  Future<bool> isServiceEnabled() async => serviceEnabled;

  @override
  Future<LocationPermission> checkPermission() async => permission;

  @override
  Future<LocationPermission> requestPermission() async {
    requestPermissionCalls++;
    if (permission == LocationPermission.deniedForever) return permission;
    permission = requestResult;
    return permission;
  }

  @override
  Future<AppLatLng?> currentPosition({
    LocationAccuracy accuracy = LocationAccuracy.high,
    Duration timeLimit = const Duration(seconds: 12),
  }) async {
    currentPositionCalls++;
    return position;
  }

  @override
  Future<bool> openAppSettings() async {
    openAppSettingsCalls++;
    return true;
  }

  @override
  Future<bool> openLocationSettings() async {
    openLocationSettingsCalls++;
    return true;
  }
}

void main() {
  late FakeLocationService service;
  late LocationCubit cubit;

  setUp(() {
    service = FakeLocationService();
    cubit = LocationCubit(service);
  });

  tearDown(() async {
    await cubit.close();
  });

  test(
    'location off skips the permission prompt and marks settings needed',
    () async {
      service.serviceEnabled = false;
      service.permission = LocationPermission.denied;

      await cubit.ensurePermission(fetchLocation: true);

      expect(cubit.state.serviceEnabled, isFalse);
      expect(cubit.state.needsSettings, isTrue);
      expect(cubit.state.hasPosition, isFalse);
      expect(
        cubit.state.errorMessage,
        'Location services are off. Turn them on to find nearby courts.',
      );
      expect(service.requestPermissionCalls, 0);
      expect(service.currentPositionCalls, 0);
    },
  );

  test('Enable with location off opens location settings', () async {
    service.serviceEnabled = false;
    service.permission = LocationPermission.whileInUse;

    await cubit.requestAccess();

    expect(service.openLocationSettingsCalls, 1);
    expect(service.openAppSettingsCalls, 0);
    expect(service.requestPermissionCalls, 0);
  });

  test('Enable with denied permission still shows the in-app prompt', () async {
    service.serviceEnabled = true;
    service.permission = LocationPermission.denied;
    service.requestResult = LocationPermission.denied;

    await cubit.requestAccess();

    expect(service.requestPermissionCalls, 1);
    expect(service.openLocationSettingsCalls, 0);
    expect(service.openAppSettingsCalls, 0);
    expect(cubit.state.needsSettings, isFalse);
  });

  test('denied forever opens app settings, not location settings', () async {
    service.serviceEnabled = true;
    service.permission = LocationPermission.deniedForever;

    await cubit.requestAccess();

    expect(service.openAppSettingsCalls, 1);
    expect(service.openLocationSettingsCalls, 0);
    expect(service.requestPermissionCalls, 0);
  });

  test('granted permission with location on reads a position', () async {
    service.permission = LocationPermission.whileInUse;

    await cubit.ensurePermission(fetchLocation: true);

    expect(cubit.state.hasPosition, isTrue);
    expect(cubit.state.serviceEnabled, isTrue);
    expect(service.currentPositionCalls, 1);
  });

  test('overlapping Enable taps share one in-flight check', () async {
    service.serviceEnabled = false;

    await Future.wait([cubit.requestAccess(), cubit.requestAccess()]);

    expect(service.openLocationSettingsCalls, 1);
    expect(service.requestPermissionCalls, 0);
  });
}
