/// Sportivo venues keep Pakistan time: Asia/Karachi, UTC+5, no DST.
/// Booking dates and "today" follow that clock, not the phone timezone.
abstract final class PktClock {
  static const offset = Duration(hours: 5);

  /// Overnight spill stays on the previous play date until 06:00 PKT,
  /// matching the backend next-day early-hour window (`startMinutes < 360`).
  static const overnightCutoffMinutes = 360;

  /// Wall clock in Pakistan. Year/month/day/hour/minute are PKT fields.
  static DateTime now([DateTime? clock]) {
    final utc = (clock ?? DateTime.now()).toUtc();
    return utc.add(offset);
  }

  static DateTime today([DateTime? clock]) {
    final n = now(clock);
    return DateTime(n.year, n.month, n.day);
  }

  static DateTime yesterday([DateTime? clock]) {
    final day = today(clock);
    return DateTime(day.year, day.month, day.day - 1);
  }

  static int nowMinutes([DateTime? clock]) {
    final n = now(clock);
    return n.hour * 60 + n.minute;
  }

  static bool overnightStillOpen([DateTime? clock]) =>
      nowMinutes(clock) < overnightCutoffMinutes;
}
