/// Player-facing offer math. Matches the API card rules so venue detail
/// can show the same after-discount hour even before the detail payload
/// includes fromPrice.
library;

class PricedOffer {
  const PricedOffer({
    required this.kind,
    required this.normalValue,
    required this.peakValue,
  });

  final String kind;
  final double normalValue;
  final double peakValue;
}

class CourtHourRate {
  const CourtHourRate({
    required this.pricePerHour,
    this.priceWindows = const [],
  });

  final double pricePerHour;
  final List<double> priceWindows;
}

class ListedHourPrices {
  const ListedHourPrices({required this.fromPrice, this.originalFromPrice});

  final int? fromPrice;
  final int? originalFromPrice;
}

double _roundMoney(double n) => (n * 100).round() / 100;

double discountForSlot(double slotPrice, PricedOffer offer, bool peak) {
  if (!(slotPrice > 0)) return 0;
  final value = peak ? offer.peakValue : offer.normalValue;
  if (!(value > 0)) return 0;
  final raw = offer.kind == 'flat' ? value : (slotPrice * value) / 100;
  final capped = raw < 0 ? 0.0 : (raw > slotPrice ? slotPrice : raw);
  return _roundMoney(capped);
}

List<PricedOffer> _asOffers(Object? offer) {
  if (offer == null) return const [];
  if (offer is PricedOffer) return [offer];
  if (offer is List) {
    return [
      for (final item in offer)
        if (item is PricedOffer) item,
    ];
  }
  return const [];
}

double discountedHourlyRate(double price, Object? offer, bool peak) {
  if (!(price > 0)) return price;
  var best = price;
  for (final item in _asOffers(offer)) {
    final next = _roundMoney(price - discountForSlot(price, item, peak));
    if (next < best) best = next;
  }
  return best;
}

ListedHourPrices cardFromPrices(List<CourtHourRate> courts, Object? offer) {
  final originalRates = <double>[];
  final discountedRates = <double>[];
  for (final court in courts) {
    final base = court.pricePerHour;
    if (!base.isFinite) continue;
    originalRates.add(base);
    discountedRates.add(discountedHourlyRate(base, offer, false));
    for (final price in court.priceWindows) {
      if (!price.isFinite) continue;
      originalRates.add(price);
      discountedRates.add(discountedHourlyRate(price, offer, price > base));
    }
  }
  if (originalRates.isEmpty || discountedRates.isEmpty) {
    return const ListedHourPrices(fromPrice: null);
  }
  final originalFromPrice = originalRates.reduce((a, b) => a < b ? a : b);
  final fromPrice = discountedRates.reduce((a, b) => a < b ? a : b);
  return ListedHourPrices(
    fromPrice: fromPrice.round(),
    originalFromPrice: fromPrice < originalFromPrice
        ? originalFromPrice.round()
        : null,
  );
}

String _trimOfferNum(double value) {
  if (value == value.roundToDouble()) return value.round().toString();
  return value
      .toStringAsFixed(2)
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');
}

/// Compact offer chip. If both normal and peak are discounted, show the
/// larger cut. If only one side is discounted, show that side.
String? headlineOfferLabel(PricedOffer? offer) {
  if (offer == null) return null;
  final value = offer.normalValue > offer.peakValue
      ? offer.normalValue
      : offer.peakValue;
  if (!(value > 0)) return null;
  final trimmed = _trimOfferNum(value);
  return offer.kind == 'flat' ? 'Rs $trimmed off' : '$trimmed% off';
}

ListedHourPrices venueDetailPrices({
  double? fromPrice,
  double? originalFromPrice,
  PricedOffer? liveOffer,
  List<PricedOffer> liveOffers = const [],
  List<CourtHourRate> courts = const [],
}) {
  if (fromPrice != null && fromPrice.isFinite) {
    final listed = fromPrice.round();
    final original = originalFromPrice != null && originalFromPrice > listed
        ? originalFromPrice.round()
        : null;
    return ListedHourPrices(fromPrice: listed, originalFromPrice: original);
  }
  return cardFromPrices(courts, liveOffers.isNotEmpty ? liveOffers : liveOffer);
}
