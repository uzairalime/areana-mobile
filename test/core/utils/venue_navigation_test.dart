import 'package:arana360/core/consts/app_colors.dart';
import 'package:arana360/core/router/app_router.dart';
import 'package:arana360/core/utils/venue_navigation.dart';
import 'package:arana360/features/home/model/venue.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

Venue _venue(String id) => Venue(
  id: id,
  name: 'Court $id',
  sport: 'Tennis',
  location: 'Lahore',
  priceFrom: 1000,
  amenities: const [],
  nextSlot: '',
  heroColor: AppColors.primary,
);

void main() {
  testWidgets('recommended venue replaces detail so back returns to the list', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(path: '/home', builder: (_, _) => const Text('Home list')),
        GoRoute(
          path: '${AppRoutes.venueDetail}/:id',
          builder: (context, state) {
            final id = state.pathParameters['id']!;
            return Scaffold(
              body: Column(
                children: [
                  Text('Venue $id'),
                  TextButton(
                    onPressed: () => VenueNavigation.openDetail(
                      context,
                      _venue(id == 'a' ? 'b' : 'c'),
                      replace: true,
                    ),
                    child: const Text('Open recommended'),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    router.push('${AppRoutes.venueDetail}/a', extra: _venue('a'));
    await tester.pumpAndSettle();
    expect(find.text('Venue a'), findsOneWidget);

    await tester.tap(find.text('Open recommended'));
    await tester.pumpAndSettle();
    expect(find.text('Venue b'), findsOneWidget);
    expect(find.text('Venue a'), findsNothing);

    await tester.tap(find.text('Open recommended'));
    await tester.pumpAndSettle();
    expect(find.text('Venue c'), findsOneWidget);

    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('Home list'), findsOneWidget);
    expect(find.textContaining('Venue'), findsNothing);
  });
}
