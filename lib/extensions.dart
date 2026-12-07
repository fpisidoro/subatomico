/// Optional shorthand for writing activities and times as numbers.
///
/// ```dart
/// import 'package:subatomico/subatomico.dart';
/// import 'package:subatomico/extensions.dart';
///
/// var dose = Radioactive('F-18', 12.4.mCi);
/// print(dose.activityAfter(3.hours)); // 3.979 mCi
/// print(370.MBq.inMillicurie);        // 10.0
/// ```
///
/// This is a separate import so the short names don't clash with other
/// packages unless you ask for them.
library;

// Unit symbols are capitalized on purpose: MBq is not mBq.
// ignore_for_file: non_constant_identifier_names

import 'activity.dart';

extension SubatomicoActivityNumbers on num {
  Activity get Bq => Activity.becquerel(this);
  Activity get kBq => Activity.kilobecquerel(this);
  Activity get MBq => Activity.megabecquerel(this);
  Activity get GBq => Activity.gigabecquerel(this);
  Activity get TBq => Activity.terabecquerel(this);
  Activity get Ci => Activity.curie(this);
  Activity get mCi => Activity.millicurie(this);
  Activity get uCi => Activity.microcurie(this);
  Activity get nCi => Activity.nanocurie(this);
  Activity get dpm => Activity.disintegrationsPerMinute(this);
}

extension SubatomicoTimeNumbers on num {
  Duration get seconds => Duration(microseconds: (this * 1e6).round());
  Duration get minutes => Duration(microseconds: (this * 6e7).round());
  Duration get hours => Duration(microseconds: (this * 3.6e9).round());
  Duration get days => Duration(microseconds: (this * 8.64e10).round());
  Duration get weeks => Duration(microseconds: (this * 6.048e11).round());
}
