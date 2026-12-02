/// Helpers for Asia/Kolkata (IST = UTC+05:30) operational ISO-8601 dates.
class DateUtilities {
  DateUtilities._();

  static const Duration istOffset = Duration(hours: 5, minutes: 30);

  static String todayIstIsoDate([DateTime? utcNow]) {
    final ist = (utcNow ?? DateTime.now().toUtc()).add(istOffset);
    return formatIsoDate(ist);
  }

  static String formatIsoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}
