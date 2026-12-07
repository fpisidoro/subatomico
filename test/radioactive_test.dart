import 'dart:math' as math;

import 'package:subatomico/subatomico.dart';
import 'package:test/test.dart';

void main() {
  final calibration = DateTime.utc(2026, 12, 6, 8);

  group('README example', () {
    test('F-18 dose three hours later', () {
      var f18 = Radionuclide.isotope('F-18');
      var initialActivity = Activity(12.4, 'mCi');
      var f18fdg = Radioactive(f18, initialActivity, calibration);
      var newActivity = f18fdg.activityAfter(Duration(hours: 3)).inMillicurie;
      // 12.4 × 0.5^(180 / 109.77)
      expect(newActivity, closeTo(12.4 * math.pow(0.5, 180 / 109.77), 1e-9));
      expect(newActivity, closeTo(3.979, 0.001));
    });
  });

  group('Decay', () {
    final dose = Radioactive('F-18', '12.4 mCi', calibration);

    test('accepts text for isotope and activity', () {
      expect(dose.radionuclide.symbol, 'F-18');
      expect(dose.activity.inMillicurie, closeTo(12.4, 1e-12));
    });

    test('keeps the unit it was given', () {
      expect(dose.activityAfter(Duration(hours: 3)).toString(), '3.979 mCi');
    });

    test('one half-life halves it', () {
      expect(
          dose
              .activityAfter(Duration(seconds: 6586, milliseconds: 200))
              .inMillicurie,
          closeTo(6.2, 1e-9));
    });

    test('decay back', () {
      expect(
          dose
              .activityBefore(
                  Duration(minutes: 109, seconds: 46, milliseconds: 200))
              .inMillicurie,
          closeTo(24.8, 1e-9));
      expect(dose.activityAfter(-Duration(hours: 1)),
          dose.activityBefore(Duration(hours: 1)));
    });

    test('at a date and time', () {
      expect(dose.activityAt(calibration.add(Duration(hours: 3))),
          dose.activityAfter(Duration(hours: 3)));
      expect(dose.activityAt(calibration).inMillicurie, closeTo(12.4, 1e-12));
    });

    test('defaults to now', () {
      final now = Radioactive('Tc-99m', '20 mCi');
      expect(now.activityNow.inMillicurie, closeTo(20, 0.01));
    });

    test('recalibrate', () {
      final later = dose.calibratedAt(calibration.add(Duration(hours: 2)));
      expect(later.activity, dose.activityAfter(Duration(hours: 2)));
      expect(later.activityAt(calibration.add(Duration(hours: 5))).inMillicurie,
          closeTo(dose.activityAfter(Duration(hours: 5)).inMillicurie, 1e-9));
    });
  });

  group('Time to reach an activity', () {
    final dose = Radioactive('F-18', '12.4 mCi', calibration);

    test('timeUntil', () {
      final t = dose.timeUntil('5 mCi');
      final expected = 6586.2 * math.log(12.4 / 5) / math.ln2;
      expect(t.inMicroseconds / 1e6, closeTo(expected, 1e-3));
      expect(formatDuration(t), '2 h 24 min');
    });

    test('round trip', () {
      final t = dose.timeUntil(Activity('100 MBq'));
      expect(dose.activityAfter(t).inMegabecquerel, closeTo(100, 1e-6));
    });

    test('a higher target is in the past', () {
      expect(dose.timeUntil('24.8 mCi').inMicroseconds / 1e6,
          closeTo(-6586.2, 1e-3));
    });

    test('whenActivityIs', () {
      final when = dose.whenActivityIs('6.2 mCi');
      expect(when.difference(calibration).inMicroseconds / 1e6,
          closeTo(6586.2, 1e-3));
    });

    test('zero is never reached', () {
      expect(() => dose.timeUntil('0 mCi'), throwsArgumentError);
    });

    test('long-lived isotopes in seconds', () {
      final u = Radioactive('U-238', '1 Ci', calibration);
      expect(u.secondsUntil('0.5 Ci'),
          closeTo(Radionuclide('U-238').halflifeInSeconds, 1e3));
    });
  });
}
