import 'package:flutter_test/flutter_test.dart';
import 'package:handbaton_app/core/time_format.dart';
import 'package:handbaton_app/features/handoffs/data/handoff.dart';

void main() {
  // Wednesday, Nov 25 2026, 7:29 am local.
  final now = DateTime(2026, 11, 25, 7, 29);

  test('time: "6:52 am", "10:05 pm", lower case', () {
    expect(TimeFormat.time(DateTime(2026, 11, 25, 6, 52)), '6:52 am');
    expect(TimeFormat.time(DateTime(2026, 11, 24, 22, 5)), '10:05 pm');
    expect(TimeFormat.time(DateTime(2026, 11, 24, 12, 0)), '12:00 pm');
  });

  test('short: today → time; this week → "Mon 10:05 pm"; older → "Nov 18 10:05 pm"', () {
    expect(TimeFormat.short(DateTime(2026, 11, 25, 6, 52), now: now), '6:52 am');
    expect(TimeFormat.short(DateTime(2026, 11, 23, 22, 5), now: now), 'Mon 10:05 pm');
    expect(TimeFormat.short(DateTime(2026, 11, 18, 22, 5), now: now), 'Nov 18 10:05 pm');
  });

  test('withDay always says the day', () {
    expect(TimeFormat.withDay(DateTime(2026, 11, 25, 6, 52), now: now), 'Wed 6:52 am');
  });

  test('UTC times are shown in local time', () {
    final utc = DateTime.utc(2026, 11, 25, 12, 0);
    expect(TimeFormat.time(utc), TimeFormat.time(utc.toLocal()));
  });

  test('minutes: "37 min", "1 h 5 min", "2 h"', () {
    expect(TimeFormat.minutes(37), '37 min');
    expect(TimeFormat.minutes(65), '1 h 5 min');
    expect(TimeFormat.minutes(120), '2 h');
  });

  test('carried items: "2nd shift", "3rd shift", "11th shift"', () {
    expect(ordinal(2), '2nd');
    expect(ordinal(3), '3rd');
    expect(ordinal(4), '4th');
    expect(ordinal(11), '11th');
    expect(ordinal(21), '21st');
  });
}
