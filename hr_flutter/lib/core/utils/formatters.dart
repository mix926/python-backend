import 'package:intl/intl.dart';

/// Shared date/time and currency formatters.
class Fmt {
  Fmt._();

  static final DateFormat _date = DateFormat('dd MMM yyyy');
  static final DateFormat _dateShort = DateFormat('dd MMM');
  static final DateFormat _time = DateFormat('HH:mm');
  static final DateFormat _dateTime = DateFormat('dd MMM yyyy, HH:mm');

  static String date(DateTime? d) => d == null ? '—' : _date.format(d);
  static String dateShort(DateTime? d) => d == null ? '—' : _dateShort.format(d);
  static String time(DateTime? d) => d == null ? '—' : _time.format(d);
  static String dateTime(DateTime? d) => d == null ? '—' : _dateTime.format(d);

  /// Safe ISO parse; backend may omit microseconds / timezone.
  static DateTime? parse(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw)?.toLocal();
  }

  /// "8h 30m" style working duration.
  static String duration(DateTime? inTime, DateTime? outTime) {
    if (inTime == null || outTime == null) return '—';
    final d = outTime.difference(inTime);
    if (d.isNegative) return '—';
    final h = d.inHours;
    final m = d.inMinutes % 60;
    return h > 0 ? '${h}h ${m}m' : '${m}m';
  }

  static String money(num? value, {String symbol = '\$'}) {
    if (value == null) return '—';
    final f = NumberFormat.currency(symbol: symbol, decimalDigits: 2);
    return f.format(value);
  }

  static String monthYear(String? raw) {
    if (raw == null || raw.length < 7) return raw ?? '—';
    try {
      final d = DateTime.parse('${raw}-01');
      return DateFormat('MMMM yyyy').format(d);
    } catch (_) {
      return raw;
    }
  }
}
