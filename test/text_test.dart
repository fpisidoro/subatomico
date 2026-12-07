import 'package:subatomico/subatomico.dart';
import 'package:subatomico/src/text.dart' show formatNumber;
import 'package:test/test.dart';

void main() {
  group('Reading times', () {
    final cases = {
      '3h': 10800.0,
      '3 hours': 10800.0,
      '1h 30m': 5400.0,
      '1h30min': 5400.0,
      '1 hour and 30 minutes': 5400.0,
      '90 min': 5400.0,
      '2.5 days': 216000.0,
      '45s': 45.0,
      '500 ms': 0.5,
      '1 week': 604800.0,
      '-2h': -7200.0,
      'PT1H30M': 5400.0,
      'P1DT2H': 93600.0,
      'pt90m': 5400.0,
    };
    cases.forEach((text, seconds) {
      test(text,
          () => expect(parseDurationSeconds(text), closeTo(seconds, 1e-9)));
    });

    test('years', () {
      expect(parseDurationSeconds('1 y'), 365.25 * 86400);
    });

    test('Duration', () {
      expect(parseDuration('1h 30m'), Duration(minutes: 90));
    });

    test('bad input explains itself', () {
      expect(() => parseDurationSeconds(''), throwsFormatException);
      expect(() => parseDurationSeconds('3 fortnights'), throwsFormatException);
      expect(() => parseDurationSeconds('soon'), throwsFormatException);
      expect(() => parseDurationSeconds('3h then'), throwsFormatException);
    });
  });

  group('Writing numbers and times', () {
    test('formatNumber', () {
      expect(formatNumber(3.75), '3.75');
      expect(formatNumber(3.7500001), '3.75');
      expect(formatNumber(458.8), '458.8');
      expect(formatNumber(12400000), '12400000');
      expect(formatNumber(2.7528e10), '2.753e10');
      expect(formatNumber(0.00012346), '0.0001235');
      expect(formatNumber(1.2e-7), '1.2e-7');
      expect(formatNumber(0), '0');
      expect(formatNumber(-3.14159), '-3.142');
    });

    test('formatSeconds', () {
      expect(formatSeconds(10800), '3 h');
      expect(formatSeconds(90), '1.5 min');
      expect(formatSeconds(0.25), '250 ms');
      expect(formatSeconds(-7200), '-2 h');
      expect(formatSeconds(3 * 365.25 * 86400), '3 y');
    });

    test('formatDuration', () {
      expect(formatDuration(Duration(hours: 2, minutes: 24)), '2 h 24 min');
      expect(formatDuration(Duration(days: 3, hours: 4)), '3 d 4 h');
      expect(formatDuration(Duration(seconds: 13)), '13 s');
      expect(formatDuration(-Duration(hours: 1)), '-1 h');
    });
  });
}
