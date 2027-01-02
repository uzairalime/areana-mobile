import 'package:arana360/core/consts/app_strings.dart';
import 'package:arana360/core/services/locator.dart';
import 'package:arana360/core/services/session_cubit.dart';
import 'package:arana360/core/services/session_store.dart';
import 'package:arana360/features/dashboard/screen/dashboard_shell.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/in_memory_secure_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late GoRouter router;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await getIt.reset();
    final store = SessionStore(secureStorage: InMemorySecureStorage());
    getIt.registerSingleton<SessionStore>(store);
    getIt.registerSingleton<SessionCubit>(SessionCubit(store));
  });

  tearDown(() async {
    router.dispose();
    await getIt.reset();
  });

  Future<void> pumpShell(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    router = GoRouter(
      initialLocation: '/home',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) {
            return DashboardShell(navigationShell: navigationShell);
          },
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/home',
                  builder: (_, _) => const Text('home-tab'),
                  routes: [
                    GoRoute(
                      path: 'notifications',
                      builder: (_, _) => const Text('home-notes'),
                    ),
                  ],
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/bookings',
                  builder: (_, _) => const Text('bookings-tab'),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/explore',
                  builder: (_, _) => const Text('explore-tab'),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/chats',
                  builder: (_, _) => const Text('chats-tab'),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/account',
                  builder: (_, _) => const Text('account-tab'),
                  routes: [
                    GoRoute(
                      path: 'notifications',
                      builder: (_, _) => const Text('account-notes'),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
        GoRoute(path: '/venue', builder: (_, _) => const Text('venue-detail')),
      ],
    );

    await tester.pumpWidget(
      BlocProvider.value(
        value: getIt<SessionCubit>(),
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('back on a tab returns Home, then Home asks to exit', (
    tester,
  ) async {
    await pumpShell(tester);

    router.go('/explore');
    await tester.pumpAndSettle();
    expect(find.text('explore-tab'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('home-tab'), findsOneWidget);
    expect(find.text(AppStrings.exitAppTitle), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.exitAppTitle), findsOneWidget);

    await tester.tap(find.text(AppStrings.stayInApp));
    await tester.pumpAndSettle();
    expect(find.text('home-tab'), findsOneWidget);
    expect(find.text(AppStrings.exitAppTitle), findsNothing);
  });

  testWidgets('back pops nested tab screens before leaving the tab', (
    tester,
  ) async {
    await pumpShell(tester);

    router.go('/account/notifications');
    await tester.pumpAndSettle();
    expect(find.text('account-notes'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('account-tab'), findsOneWidget);
    expect(find.text('home-tab'), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('home-tab'), findsOneWidget);
  });

  testWidgets('back pops a pushed overlay before switching tabs', (
    tester,
  ) async {
    await pumpShell(tester);

    router.go('/explore');
    await tester.pumpAndSettle();
    router.push('/venue');
    await tester.pumpAndSettle();
    expect(find.text('venue-detail'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('explore-tab'), findsOneWidget);
    expect(find.text('home-tab'), findsNothing);
  });
}
