import '../localization.dart';

/// Formats an instant for display only; stored timestamps remain unchanged.
/// Recent labels apply to today: under a minute, then under an hour.
String formatTime(DateTime value, {DateTime? now}) {
  final local = value.toLocal();
  final current = (now ?? DateTime.now()).toLocal();
  final today = DateTime(current.year, current.month, current.day);
  final date = DateTime(local.year, local.month, local.day);
  if (date == today) {
    final elapsed = current.difference(local);
    if (!elapsed.isNegative) {
      if (elapsed < const Duration(minutes: 1)) return copy.timeJustNow;
      if (elapsed < const Duration(hours: 1)) {
        return copy.timeMinutesAgo((elapsed.inMinutes).toString());
      }
    }
    String pad(int n) => n.toString().padLeft(2, '0');
    return copy.timeToday(
      (pad(local.hour)).toString(),
      (pad(local.minute)).toString(),
    );
  }
  // Calendar arithmetic also handles days with daylight saving transitions.
  if (date == DateTime(current.year, current.month, current.day - 1)) {
    return copy.timeYesterday;
  }
  return copy.timeDate(
    (local.year).toString(),
    (local.month).toString(),
    (local.day).toString(),
  );
}

/// Keeps existing non-date labels (such as “刚刚”) intact.
String formatStoredTime(String value, {DateTime? now}) {
  final time = DateTime.tryParse(value);
  return time == null ? value : formatTime(time, now: now);
}
