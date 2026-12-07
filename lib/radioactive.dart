import 'dart:math' as math;

import 'activity.dart';
import 'radionuclide.dart';
import 'src/text.dart';

/// A radioactive source: an isotope, how much activity it had, and when.
///
/// ```dart
/// var dose = Radioactive('F-18', '12.4 mCi', DateTime.now());
///
/// dose.activityAfter(Duration(hours: 3));   // 3.979 mCi
/// dose.activityAt(DateTime(2026, 12, 6, 14, 30));
/// dose.timeUntil('5 mCi');                  // 2 h 24 min
/// dose.whenActivityIs('5 mCi');             // the DateTime it gets there
/// ```
class Radioactive {
  /// The isotope.
  final Radionuclide radionuclide;

  /// The activity at [calibrationTime].
  final Activity activity;

  /// When [activity] was measured (or is calibrated for).
  final DateTime calibrationTime;

  /// Creates a radioactive source.
  ///
  /// [radionuclide] can be a [Radionuclide] or a name like `'F-18'`.
  /// [activity] can be an [Activity] or text like `'12.4 mCi'`.
  /// [calibrationTime] is when that activity was measured; it defaults to now.
  Radioactive(Object radionuclide, Object activity, [DateTime? calibrationTime])
      : radionuclide = radionuclide is Radionuclide
            ? radionuclide
            : Radionuclide(radionuclide.toString()),
        activity = Activity(activity),
        calibrationTime = calibrationTime ?? DateTime.now();

  /// The activity after [elapsed] time has passed since calibration. A
  /// negative duration gives the activity before calibration.
  Activity activityAfter(Duration elapsed) =>
      activity * radionuclide.decayFactor(elapsed);

  /// The activity [earlier] than calibration (decay back).
  Activity activityBefore(Duration earlier) => activityAfter(-earlier);

  /// The activity at a given date and time, before or after calibration.
  Activity activityAt(DateTime time) =>
      activityAfter(time.difference(calibrationTime));

  /// The activity right now.
  Activity get activityNow => activityAt(DateTime.now());

  /// How long after calibration until the activity is [target] (an
  /// [Activity] or text like `'5 mCi'`).
  ///
  /// The result is negative if the source had that activity *before*
  /// calibration (the target is higher than the calibrated activity).
  Duration timeUntil(Object target) => secondsToDuration(secondsUntil(target));

  /// Like [timeUntil], in seconds. Use this for very long-lived isotopes.
  double secondsUntil(Object target) {
    final t = Activity(target);
    if (!(t.inBecquerel > 0) || !(activity.inBecquerel > 0)) {
      throw ArgumentError('Activities must be greater than zero to work out '
          'a decay time (got ${activity.format()} and ${t.format()}).');
    }
    return radionuclide.halflifeInSeconds *
        math.log(activity.inBecquerel / t.inBecquerel) /
        math.ln2;
  }

  /// The date and time at which the activity is [target].
  DateTime whenActivityIs(Object target) =>
      calibrationTime.add(timeUntil(target));

  /// The same source, recalibrated to a new time (with the activity it has
  /// then).
  Radioactive calibratedAt(DateTime time) =>
      Radioactive(radionuclide, activityAt(time), time);

  @override
  String toString() =>
      '${radionuclide.symbol ?? 'Radionuclide'} ${activity.format()} at '
      '${calibrationTime.toIso8601String()} (T½ ${radionuclide.halflifeText}; '
      '${formatDuration(DateTime.now().difference(calibrationTime))} ago)';
}
