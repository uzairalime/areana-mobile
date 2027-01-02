import 'package:arana360/features/home/model/offer_pricing.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const arenaOffer = PricedOffer(
    kind: 'percent',
    normalValue: 33,
    peakValue: 25,
  );

  test('Arena360 detail hour is 33% off the 1500 court rate', () {
    final listed = cardFromPrices(const [
      CourtHourRate(pricePerHour: 1500),
    ], arenaOffer);
    expect(listed.fromPrice, 1005);
    expect(listed.originalFromPrice, 1500);
  });

  test('detail hour uses the best of several live offers', () {
    const weekday = PricedOffer(kind: 'percent', normalValue: 20, peakValue: 0);
    const peak = PricedOffer(kind: 'percent', normalValue: 0, peakValue: 40);
    final listed = cardFromPrices(
      const [
        CourtHourRate(pricePerHour: 2000, priceWindows: [2500]),
      ],
      const [weekday, peak],
    );
    expect(listed.fromPrice, 1500);
    expect(listed.originalFromPrice, 2000);
  });

  test(
    'detail prefers API fromPrice when the backend already discounted it',
    () {
      final listed = venueDetailPrices(
        fromPrice: 1005,
        originalFromPrice: 1500,
        liveOffer: arenaOffer,
        courts: const [CourtHourRate(pricePerHour: 1500)],
      );
      expect(listed.fromPrice, 1005);
      expect(listed.originalFromPrice, 1500);
    },
  );

  test('detail falls back to live offer math when fromPrice is absent', () {
    final listed = venueDetailPrices(
      liveOffer: arenaOffer,
      courts: const [CourtHourRate(pricePerHour: 1500)],
    );
    expect(listed.fromPrice, 1005);
    expect(listed.originalFromPrice, 1500);
  });

  test('offer chip shows the larger cut when both sides are discounted', () {
    expect(headlineOfferLabel(arenaOffer), '33% off');
    expect(
      headlineOfferLabel(
        const PricedOffer(kind: 'percent', normalValue: 20, peakValue: 40),
      ),
      '40% off',
    );
  });

  test('offer chip shows the only discounted side', () {
    expect(
      headlineOfferLabel(
        const PricedOffer(kind: 'percent', normalValue: 15, peakValue: 0),
      ),
      '15% off',
    );
    expect(
      headlineOfferLabel(
        const PricedOffer(kind: 'flat', normalValue: 0, peakValue: 300),
      ),
      'Rs 300 off',
    );
  });
}
