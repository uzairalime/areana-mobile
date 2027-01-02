import 'package:arana360/features/home/model/areana_models.dart';
import 'package:arana360/features/home/widgets/home_offers_section.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('home offers lists every offer from the same arena', (
    tester,
  ) async {
    const offers = [
      AreanaOffer(
        id: 'offer-new',
        venueId: 'venue-1',
        title: 'Weekend cut',
        label: '15% off',
        venueName: 'Sports Arena360 Haroonabad',
        city: 'Haroonabad',
      ),
      AreanaOffer(
        id: 'offer-old',
        venueId: 'venue-1',
        title: '14 August offer',
        label: '30% off',
        venueName: 'Sports Arena360 Haroonabad',
        city: 'Haroonabad',
      ),
    ];

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: HomeOffersSection(offers: offers)),
      ),
    );

    expect(find.text('Weekend cut'), findsOneWidget);
    expect(find.text('14 August offer'), findsOneWidget);
  });
}
