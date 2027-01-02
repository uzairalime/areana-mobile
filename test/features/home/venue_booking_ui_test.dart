import 'package:arana360/core/consts/app_colors.dart';
import 'package:arana360/core/widgets/filter_icon_button.dart';
import 'package:arana360/features/explore/widgets/explore_map_panel.dart';
import 'package:arana360/features/explore/widgets/explore_venue_tile.dart';
import 'package:arana360/features/home/model/court_filter.dart';
import 'package:arana360/features/home/model/sport_game.dart';
import 'package:arana360/features/home/widgets/court_filter_sheet.dart';
import 'package:arana360/features/home/cubit/venue_detail_cubit.dart';
import 'package:arana360/features/home/model/areana_models.dart';
import 'package:arana360/features/home/model/venue_about.dart';
import 'package:arana360/features/home/model/venue.dart';
import 'package:arana360/features/home/widgets/amenity_chips.dart';
import 'package:arana360/features/home/widgets/venue_card.dart';
import 'package:arana360/features/home/widgets/venue_detail_sections.dart';
import 'package:arana360/features/home/widgets/venue_detail_shimmer.dart';
import 'package:arana360/features/home/widgets/venue_faq_section.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Venue _venue({double rating = 0, int reviewCount = 0}) => Venue(
  id: 'venue-1',
  name: 'Squash Court 10',
  sport: 'Squash',
  location: '21 Sports Lane, Lahore',
  priceFrom: 2500,
  amenities: const ['Parking', 'Floodlights'],
  nextSlot: 'Today 4:00 PM',
  heroColor: AppColors.primary,
  rating: rating,
  reviewCount: reviewCount,
);

AreanaReview _review(String id) => AreanaReview(
  id: id,
  rating: 5,
  comment: 'Great court $id',
  createdAt: '2026-11-20T10:00:00.000Z',
  userName: 'Player $id',
);

Future<void> _pump(WidgetTester tester, Widget child) {
  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );
}

void main() {
  testWidgets('venue card drops next-free-slot and shows rating when present', (
    tester,
  ) async {
    await _pump(
      tester,
      VenueCard(
        venue: _venue(rating: 4.5, reviewCount: 21),
        onOpen: () {},
        showFavorite: false,
      ),
    );
    expect(find.text('Next free slot'), findsNothing);
    expect(find.text('Today 4:00 PM'), findsNothing);
    expect(find.text('Book'), findsNothing);
    expect(find.text('4.5'), findsOneWidget);
    expect(find.text('(21 reviews)'), findsNothing);
    expect(find.text('Pay at ground'), findsNothing);
    expect(find.text('Parking'), findsNothing);
    expect(find.text('Squash'), findsNothing);
    expect(find.byIcon(SportGame.squash.icon), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('venue card hides rating when the venue has none', (
    tester,
  ) async {
    await _pump(
      tester,
      VenueCard(venue: _venue(), onOpen: () {}, showFavorite: false),
    );
    expect(find.textContaining('reviews'), findsNothing);
    expect(find.text('Book'), findsNothing);
    expect(find.byIcon(SportGame.squash.icon), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reviews preview shows four items then see more', (tester) async {
    var taps = 0;
    await _pump(
      tester,
      VenueReviewsSection(
        reviews: [
          _review('1'),
          _review('2'),
          _review('3'),
          _review('4'),
          _review('5'),
        ],
        hasMore: true,
        reviewCount: 21,
        onSeeMore: () => taps++,
      ),
    );
    expect(find.text('Great court 1'), findsOneWidget);
    expect(find.text('Great court 4'), findsOneWidget);
    expect(find.text('Great court 5'), findsNothing);
    expect(find.text('View all'), findsOneWidget);
    await tester.tap(find.text('View all'));
    expect(taps, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a rated venue with no written reviews still offers view all', (
    tester,
  ) async {
    var taps = 0;
    await _pump(
      tester,
      VenueReviewsSection(
        reviews: const [],
        hasMore: false,
        reviewCount: 20,
        onSeeMore: () => taps++,
      ),
    );
    expect(find.text('No reviews yet.'), findsNothing);
    expect(find.text('View all'), findsOneWidget);
    await tester.tap(find.text('View all'));
    expect(taps, 1);

    await _pump(
      tester,
      const VenueReviewsSection(reviews: [], hasMore: false, reviewCount: 0),
    );
    expect(find.text('No reviews yet.'), findsOneWidget);
    expect(find.text('View all'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sport chips use the same icon chip as amenities', (
    tester,
  ) async {
    await _pump(
      tester,
      const SportTypeChips(sports: ['Cricket', 'Football', 'Cricket']),
    );
    expect(find.byIcon(SportGame.cricket.icon), findsOneWidget);
    expect(find.byIcon(SportGame.football.icon), findsOneWidget);
    expect(find.text('Cricket'), findsOneWidget);
    expect(find.text('Football'), findsOneWidget);
    expect(find.text('Pay at ground'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  test('sport labels keep every court sport, not only the first', () {
    expect(
      venueSportLabels(sport: 'Cricket', sports: const ['Cricket', 'Football']),
      ['Cricket', 'Football'],
    );
    expect(
      venueSportLabels(
        sport: 'Cricket',
        courts: const [
          AreanaCourt(
            id: 'court-1',
            venueId: 'venue-1',
            name: 'Cricket',
            sport: 'Cricket',
          ),
          AreanaCourt(
            id: 'court-2',
            venueId: 'venue-1',
            name: 'Football',
            sport: 'Football',
          ),
        ],
      ),
      ['Cricket', 'Football'],
    );
  });

  test('about uses the venue place, sport, and amenities', () {
    final text = venueAboutText(
      name: 'Squash Court 20',
      location: '31 Sports Lane, Lahore',
      sport: 'Squash',
      amenities: const ['Parking', 'Floodlights'],
      courts: const [
        AreanaCourt(
          id: 'court-1',
          venueId: 'venue-1',
          name: 'Squash 1',
          sport: 'Squash',
        ),
      ],
    );
    expect(text, contains('Squash Court 20'));
    expect(text, contains('31 Sports Lane, Lahore'));
    expect(text, contains('outdoor courts'));
    expect(text, contains('Parking and Floodlights'));
    expect(
      venueAboutText(
        name: 'Squash Court 20',
        location: 'Lahore',
        description: 'A quiet club court.',
      ),
      'A quiet club court.',
    );
  });

  test('related venues skip the open arena and stay unique', () {
    final current = _venue();
    final other = Venue(
      id: 'venue-2',
      name: 'Court 12',
      sport: 'Squash',
      location: '21 Sports Lane, Lahore',
      priceFrom: 2500,
      amenities: const [],
      nextSlot: '',
      heroColor: AppColors.primary,
    );
    final extra = Venue(
      id: 'venue-3',
      name: 'Court 13',
      sport: 'Squash',
      location: '21 Sports Lane, Lahore',
      priceFrom: 1800,
      amenities: const [],
      nextSlot: '',
      heroColor: AppColors.primary,
    );
    final picked = pickRelatedVenues(
      venueId: current.id,
      primary: [current, other, other],
      extra: [extra],
    );
    expect(picked.map((venue) => venue.id), ['venue-2', 'venue-3']);
  });

  testWidgets('recommended row shows rating, name, and location', (
    tester,
  ) async {
    await _pump(
      tester,
      RelatedVenuesSection(
        venues: [
          Venue(
            id: 'venue-2',
            name: 'Padel Court 4',
            sport: 'Padel',
            location: 'Gulberg, Lahore',
            priceFrom: 3200,
            amenities: const ['Parking'],
            nextSlot: '',
            heroColor: AppColors.primary,
            rating: 4.5,
          ),
        ],
      ),
    );
    expect(find.text('Recommended venues'), findsOneWidget);
    expect(find.text('4.5'), findsOneWidget);
    expect(find.text('Padel Court 4'), findsOneWidget);
    expect(find.text('Gulberg, Lahore'), findsOneWidget);
    expect(find.byIcon(Icons.location_on_rounded), findsOneWidget);
    expect(find.byIcon(Icons.favorite_border_rounded), findsOneWidget);
    expect(find.textContaining('/hr'), findsNothing);
    expect(find.text('Parking'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('recommended shimmer matches the venue card layout', (
    tester,
  ) async {
    await _pump(tester, const RelatedVenuesShimmer());
    expect(find.byType(RelatedVenuesShimmer), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('map preview keeps a single view action', (tester) async {
    await _pump(
      tester,
      VenueMapPreviewCard(venue: _venue(rating: 4.5), onView: () {}),
    );
    expect(find.text('Squash Court 10'), findsOneWidget);
    expect(find.text('View'), findsNothing);
    expect(find.text('4.5'), findsOneWidget);
    expect(find.text('From Rs 2,500'), findsOneWidget);
    expect(find.byIcon(Icons.location_on_rounded), findsOneWidget);
    expect(find.text('Parking'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('explore tile hides the sport type chip', (tester) async {
    await _pump(
      tester,
      ExploreVenueTile(
        venue: Venue(
          id: 'venue-2',
          name: 'Hockey Court 19',
          sport: 'Hockey',
          location: '30 Sports Lane, Lahore',
          priceFrom: 3200,
          amenities: const [],
          nextSlot: '',
          heroColor: AppColors.primary,
        ),
        onTap: () {},
      ),
    );
    expect(find.text('Hockey Court 19'), findsOneWidget);
    expect(find.text('Hockey'), findsNothing);
    expect(find.byIcon(SportGame.hockey.icon), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('filter sheet keeps several sports, an amenity, and a surface', (
    tester,
  ) async {
    CourtFilterDraft? result;
    tester.view.physicalSize = const Size(900, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            return TextButton(
              onPressed: () async {
                result = await showCourtFilterSheet(context);
              },
              child: const Text('open'),
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('Select every game you want to play'), findsOneWidget);
    await tester.tap(find.text('Football'));
    await tester.tap(find.text('Futsal'));
    await tester.drag(
      find.text('Select every game you want to play'),
      const Offset(0, -700),
    );
    await tester.pumpAndSettle();
    expect(find.text('Amenities'), findsOneWidget);
    expect(find.text('Surface'), findsOneWidget);
    await tester.tap(find.text('Parking'));
    await tester.tap(find.text('Artificial'));
    await tester.ensureVisible(find.textContaining('Show courts'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Show courts'));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.sportIds, ['football', 'futsal']);
    expect(result!.amenities, ['Parking']);
    expect(result!.surface, 'artificial_grass');
    expect(result!.apiSports, 'Football,Futsal');
    expect(result!.apiAmenities, 'Parking');
    expect(tester.takeException(), isNull);
  });

  testWidgets('filter sheet footer sits close to the home indicator', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1179, 2556);
    tester.view.devicePixelRatio = 3;
    tester.view.padding = const FakeViewPadding(top: 177, bottom: 102);
    tester.view.viewPadding = const FakeViewPadding(top: 177, bottom: 102);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            return TextButton(
              onPressed: () => showCourtFilterSheet(context),
              child: const Text('open'),
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    final sheet = tester.getRect(find.byType(CourtFilterSheet));
    final clearBtn = tester.getRect(
      find.ancestor(
        of: find.text('Clear All'),
        matching: find.byType(TextButton),
      ),
    );
    expect(sheet.bottom, 852);
    expect(sheet.bottom - clearBtn.bottom, lessThanOrEqualTo(38));
    expect(tester.takeException(), isNull);
  });

  testWidgets('venue FAQs stay closed until a question is tapped', (
    tester,
  ) async {
    await _pump(
      tester,
      const VenueFaqSection(
        faqs: [
          AreanaVenueFaq(
            question: 'How old Sports Arena360 Haroonabad?',
            answer: 'Sports Arena360 Haroonabad was built in 2026.',
          ),
          AreanaVenueFaq(
            question: 'Is parking available?',
            answer: 'Yes, on site.',
          ),
        ],
      ),
    );
    expect(find.text('Questions & answers'), findsOneWidget);
    expect(find.text('How old Sports Arena360 Haroonabad?'), findsOneWidget);
    expect(
      find.text('Sports Arena360 Haroonabad was built in 2026.'),
      findsNothing,
    );
    await tester.tap(find.text('How old Sports Arena360 Haroonabad?'));
    await tester.pumpAndSettle();
    expect(
      find.text('Sports Arena360 Haroonabad was built in 2026.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Is parking available?'));
    await tester.pumpAndSettle();
    expect(find.text('Yes, on site.'), findsOneWidget);
    expect(
      find.text('Sports Arena360 Haroonabad was built in 2026.'),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('filter icon shows the applied count', (tester) async {
    await _pump(tester, FilterIconButton(onTap: () {}, count: 2));
    expect(find.text('2'), findsOneWidget);
    await _pump(tester, FilterIconButton(onTap: () {}));
    expect(find.text('2'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
