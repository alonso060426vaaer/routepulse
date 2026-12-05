import 'package:intl/intl.dart';

abstract final class Fmt {
  static final _day = DateFormat("EEEE d 'de' MMMM", 'es');
  static final _dayShort = DateFormat("EEE d 'de' MMM", 'es');
  static final _time = DateFormat('HH:mm', 'es');
  static final _dateTime = DateFormat('dd/MM/yyyy HH:mm', 'es');
  // Formato peruano: S/ 1,234.50 (intl no trae es_PE y caería en "1234,50 S/").
  static final _amount = NumberFormat('#,##0.00', 'en_US');
  static final _apiDate = DateFormat('yyyy-MM-dd');

  static String day(DateTime d) {
    final s = _day.format(d);
    return s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
  }

  /// "Mar. 1 de dic." para barras angostas.
  static String dayShort(DateTime d) {
    final s = _dayShort.format(d);
    return s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
  }

  /// "1 entregada" / "3 entregadas".
  static String count(int n, String singular, String plural) => '$n ${n == 1 ? singular : plural}';

  static String time(DateTime d) => _time.format(d.toLocal());
  static String dateTime(DateTime d) => _dateTime.format(d.toLocal());
  static String money(num v) => 'S/ ${_amount.format(v)}';
  static String apiDate(DateTime d) => _apiDate.format(d);

  static String timeWindow(DateTime? from, DateTime? to) {
    if (from == null && to == null) return 'Sin horario';
    if (from != null && to != null) return '${time(from)} – ${time(to)}';
    return from != null ? 'Desde ${time(from)}' : 'Hasta ${time(to!)}';
  }
}
