import 'package:intl/intl.dart';

/// Times in the phone's local time (spec §2 rule 11): "6:52 am", "Mon 10:05 pm", "37 min".
abstract final class TimeFormat {
  static final _time = DateFormat('h:mm a', 'en_US');
  static final _day = DateFormat('EEE', 'en_US');
  static final _date = DateFormat('MMM d', 'en_US');

  /// "6:52 am".
  static String time(DateTime t) => _time.format(t.toLocal()).toLowerCase();

  /// Today → "6:52 am"; this week → "Mon 10:05 pm"; older → "Nov 18 10:05 pm".
  static String short(DateTime t, {DateTime? now}) {
    final local = t.toLocal();
    final today = _dayOf((now ?? DateTime.now()).toLocal());
    final day = _dayOf(local);
    if (day == today) return time(local);
    if (today.difference(day).inDays < 7) return '${_day.format(local)} ${time(local)}';
    return '${_date.format(local)} ${time(local)}';
  }

  /// Always with the day, for the handoff detail: "Tue 6:52 am" (older: "Nov 18 6:52 am").
  static String withDay(DateTime t, {DateTime? now}) {
    final local = t.toLocal();
    final today = _dayOf((now ?? DateTime.now()).toLocal());
    if (today.difference(_dayOf(local)).inDays < 7) return '${_day.format(local)} ${time(local)}';
    return '${_date.format(local)} ${time(local)}';
  }

  /// "37 min", "1 h 5 min", "2 h".
  static String minutes(int m) {
    if (m < 60) return '$m min';
    final h = m ~/ 60;
    final rest = m % 60;
    return rest == 0 ? '$h h' : '$h h $rest min';
  }

  static bool isToday(DateTime t, {DateTime? now}) => _dayOf(t.toLocal()) == _dayOf((now ?? DateTime.now()).toLocal());

  static DateTime _dayOf(DateTime t) => DateTime(t.year, t.month, t.day);
}
