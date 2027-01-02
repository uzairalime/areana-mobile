import 'package:arana360/core/services/location/app_lat_lng.dart';
import 'package:arana360/core/services/location/location_cubit.dart';
import 'package:arana360/core/services/location/location_service.dart';
import 'package:arana360/features/home/widgets/home_near_me_section.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';

class FakeLocationService extends LocationService {
  bool serviceEnabled = true;
  LocationPermission permission = LocationPermission.denied;
  LocationPermission requestResult = LocationPermission.whileInUse;
  AppLatLng? position = const AppLatLng(latitude: 31.5204, longitude: 74.3587);
  var requestPermissionCalls = 0;
  var openLocationSettingsCalls = 0;
  var openAppSettingsCalls = 0;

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

Future<void> _pumpNearMe(WidgetTester tester, {required LocationCubit cubit}) {
  return tester.pumpWidget(
    MaterialApp(
      home: BlocProvider.value(
        value: cubit,
        child: const Scaffold(body: HomeNearMeSection(venues: [])),
      ),
    ),
  );
}

void main() {
  testWidgets('location off: Near me Settings opens location settings', (
    tester,
  ) async {
    final service = FakeLocationService()
      ..serviceEnabled = false
      ..permission = LocationPermission.whileInUse;
    final cubit = LocationCubit(service);
    addTearDown(cubit.close);

    await _pumpNearMe(tester, cubit: cubit);
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOneWidget);
    expect(
      find.text(
        'Location services are off. Turn them on to find nearby courts.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    expect(service.openLocationSettingsCalls, 1);
    expect(service.requestPermissionCalls, 0);
  });

  testWidgets('location on and denied: Enable asks for permission', (
    tester,
  ) async {
    final service = FakeLocationService()
      ..permission = LocationPermission.denied
      ..requestResult = LocationPermission.denied;
    final cubit = LocationCubit(service);
    addTearDown(cubit.close);

    await _pumpNearMe(tester, cubit: cubit);
    await tester.pumpAndSettle();

    expect(find.text('Enable'), findsOneWidget);
    final requestsAfterInit = service.requestPermissionCalls;

    await tester.tap(find.text('Enable'));
    await tester.pumpAndSettle();

    expect(service.requestPermissionCalls, requestsAfterInit + 1);
    expect(service.openLocationSettingsCalls, 0);
  });

  testWidgets('returning from settings retries location when it is back on', (
    tester,
  ) async {
    final service = FakeLocationService()
      ..serviceEnabled = false
      ..permission = LocationPermission.whileInUse;
    final cubit = LocationCubit(service);
    addTearDown(cubit.close);

    await _pumpNearMe(tester, cubit: cubit);
    await tester.pumpAndSettle();
    expect(cubit.state.hasPosition, isFalse);

    service.serviceEnabled = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(cubit.state.hasPosition, isTrue);
    expect(find.text('Near me'), findsOneWidget);
    expect(find.text('Settings'), findsNothing);
  });
}
