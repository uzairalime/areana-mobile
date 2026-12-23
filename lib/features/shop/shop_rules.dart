/// Client-side copies of the shop rules the UI needs.
/// The server still decides price, stock, and visibility.
int clampShopQty(int qty) {
  if (qty < 1) return 1;
  if (qty > 99) return 99;
  return qty;
}

bool productInStock(int stock, {bool active = true}) => active && stock > 0;

bool shopVisible({
  required String ownerStatus,
  required bool published,
  DateTime? suspendedAt,
  DateTime? freeUntil,
  DateTime? paidUntil,
  required DateTime now,
}) {
  if (ownerStatus != 'active' || !published || suspendedAt != null) {
    return false;
  }
  final freeOpen = freeUntil != null && now.isBefore(freeUntil);
  final paidOpen = paidUntil != null && now.isBefore(paidUntil);
  return freeOpen || paidOpen;
}
