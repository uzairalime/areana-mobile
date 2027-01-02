import 'package:arana360/core/consts/app_colors.dart';
import 'package:arana360/core/router/app_router.dart';
import 'package:arana360/core/utils/venue_navigation.dart';
import 'package:arana360/features/home/model/venue.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

Venue _venue() => const Venue(
  id: 'venue-1',
  name: 'Arena One',
  sport: 'Cricket',
  location: 'Lahore',
  priceFrom: 2500,
  amenities: [],
  nextSlot: '',
  heroColor: AppColors.primary,
);

GoRouter _router() {
  return GoRouter(
    initialLocation: AppRoutes.home,
    routes: [
      GoRoute(
        path: AppRoutes.home,
        builder: (_, _) => const Scaffold(body: Text('Home')),
      ),
      GoRoute(
        path: AppRoutes.bookings,
        builder: (_, _) => const Scaffold(body: Text('Bookings')),
      ),
      GoRoute(
        path: '${AppRoutes.venueDetail}/:id',
        builder: (_, _) => const Scaffold(body: Text('Venue')),
      ),
      GoRoute(
        path: '${AppRoutes.courtDetail}/:id',
        builder: (_, _) => const Scaffold(body: Text('Court')),
      ),
      GoRoute(
        path: AppRoutes.pickSlot,
        builder: (_, _) => const Scaffold(body: Text('Slot')),
      ),
      GoRoute(
        path: AppRoutes.bookingDetails,
        builder: (_, _) => const Scaffold(body: Text('Details')),
      ),
      GoRoute(
        path: AppRoutes.checkout,
        builder: (context, _) => Scaffold(
          body: TextButton(
            onPressed: () =>
                VenueNavigation.showConfirmed(context, venue: _venue()),
            child: const Text('Checkout'),
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.bookingConfirmed,
        builder: (context, _) => PopScope(
          canPop: context.canPop(),
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            VenueNavigation.leaveConfirmed(context, venue: _venue());
          },
          child: const Scaffold(body: Text('Confirmed')),
        ),
      ),
    ],
  );
}

Future<void> _openFunnel(WidgetTester tester, GoRouter router) async {
  router.push(AppRoutes.pickSlot);
  await tester.pumpAndSettle();
  router.push(AppRoutes.bookingDetails);
  await tester.pumpAndSettle();
  router.push(AppRoutes.checkout);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('after booking, back from the ticket returns to the venue', (
    tester,
  ) async {
    final router = _router();
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    router.push('${AppRoutes.venueDetail}/venue-1', extra: _venue());
    await tester.pumpAndSettle();
    await _openFunnel(tester, router);

    await tester.tap(find.text('Checkout'));
    await tester.pumpAndSettle();
    expect(find.text('Confirmed'), findsOneWidget);
    expect(find.text('Checkout'), findsNothing);
    expect(router.state.uri.path, AppRoutes.bookingConfirmed);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Venue'), findsOneWidget);
    expect(find.text('Checkout'), findsNothing);
    expect(find.text('Home'), findsNothing);
    expect(router.state.uri.path, '${AppRoutes.venueDetail}/venue-1');

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('after booking from a court, back returns to that court', (
    tester,
  ) async {
    final router = _router();
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    router.push('${AppRoutes.courtDetail}/court-1');
    await tester.pumpAndSettle();
    await _openFunnel(tester, router);

    await tester.tap(find.text('Checkout'));
    await tester.pumpAndSettle();
    expect(find.text('Confirmed'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Court'), findsOneWidget);
    expect(find.text('Slot'), findsNothing);
    expect(router.state.uri.path, '${AppRoutes.courtDetail}/court-1');
  });

  testWidgets('rebook from bookings returns to the booked venue', (
    tester,
  ) async {
    final router = _router();
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    router.go(AppRoutes.bookings);
    await tester.pumpAndSettle();
    await _openFunnel(tester, router);

    await tester.tap(find.text('Checkout'));
    await tester.pumpAndSettle();
    expect(find.text('Confirmed'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Venue'), findsOneWidget);
    expect(router.state.uri.path, '${AppRoutes.venueDetail}/venue-1');

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Bookings'), findsOneWidget);
  });

  testWidgets('booking stack with no arena still opens the venue on back', (
    tester,
  ) async {
    final router = _router();
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    router.go(AppRoutes.bookingDetails);
    await tester.pumpAndSettle();
    router.push(AppRoutes.checkout);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Checkout'));
    await tester.pumpAndSettle();
    expect(find.text('Confirmed'), findsOneWidget);
    expect(find.text('Details'), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Venue'), findsOneWidget);
    expect(find.text('Home'), findsNothing);
    expect(router.state.uri.path, '${AppRoutes.venueDetail}/venue-1');
  });
}
