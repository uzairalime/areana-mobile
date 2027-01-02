/// Slot clocks. Minutes are from the play-day midnight and may exceed
/// 1440 for overnight sessions (1500 = 1:00 AM the next calendar day).
abstract final class SlotTimeFormat {
  static int wrap(int minutes) => ((minutes % 1440) + 1440) % 1440;

  /// 1080 -> `18:00`. 1500 -> `01:00`.
  static String clock24(int minutes) {
    final wrapped = wrap(minutes);
    final h = wrapped ~/ 60;
    final m = wrapped % 60;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }

  /// 1080 -> `6:00 PM`. 60 -> `1:00 AM`.
  static String clock12(int minutes) {
    final wrapped = wrap(minutes);
    final h24 = wrapped ~/ 60;
    final m = wrapped % 60;
    final suffix = h24 >= 12 ? 'PM' : 'AM';
    final h12 = h24 % 12 == 0 ? 12 : h24 % 12;
    return '$h12:${m.toString().padLeft(2, '0')} $suffix';
  }

  /// `(1080, 1200)` -> `18:00 – 20:00`.
  /// `(1380, 1500)` -> `23:00 – 01:00 (+1 day)`.
  static String range24(int startMinutes, int endMinutes) {
    final base = '${clock24(startMinutes)} – ${clock24(endMinutes)}';
    return _withSpill(base, endMinutes);
  }

  static String range12(int startMinutes, int endMinutes) {
    final base = '${clock12(startMinutes)} – ${clock12(endMinutes)}';
    return _withSpill(base, endMinutes);
  }

  static String _withSpill(String base, int endMinutes) {
    final spillDays = endMinutes ~/ 1440;
    if (spillDays < 1) return base;
    return '$base (+$spillDays day${spillDays > 1 ? 's' : ''})';
  }
}
