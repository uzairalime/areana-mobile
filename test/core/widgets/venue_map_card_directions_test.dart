import 'package:arana360/core/consts/app_colors.dart';
import 'package:arana360/core/widgets/venue_map_view.dart';
import 'package:arana360/features/home/model/venue.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('location map shows a Directions button', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: VenueMapCard(
            title: 'Location',
            subtitle: 'DHA, Lahore',
            venues: [
              Venue(
                id: 'venue-1',
                name: 'Arena One',
                sport: 'Cricket',
                location: 'DHA, Lahore',
                priceFrom: 2500,
                amenities: [],
                nextSlot: '',
                heroColor: AppColors.primary,
                latitude: 31.47,
                longitude: 74.41,
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.text('Location'), findsOneWidget);
    expect(find.text('Directions'), findsOneWidget);
    expect(find.byIcon(Icons.near_me_rounded), findsOneWidget);
  });
}
