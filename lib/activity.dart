import 'src/text.dart';
import 'src/units.dart';

/// An amount of radioactivity, with easy conversion between units.
///
/// ```dart
/// var dose = Activity(12.4, 'mCi');
/// var same = Activity('12.4 millicuries');
/// var also = Activity.millicurie(12.4);
///
/// dose.inMegabecquerel;   // 458.8
/// dose.inUnit('GBq');     // 0.4588
/// print(dose);            // 12.4 mCi
/// print(dose.to('MBq'));  // 458.8 MBq
/// ```
class Activity implements Comparable<Activity> {
  /// The activity in becquerels (decays per second). Every other unit is
  /// worked out from this.
  final double inBecquerel;

  /// The unit this activity is shown in by [toString]. It doesn't change the
  /// amount.
  final ActivityUnit unit;

  /// Creates an activity from a number and a unit, or from one piece of text.
  ///
  /// ```dart
  /// Activity(10, 'mCi');
  /// Activity(370, 'megabecquerels');
  /// Activity('10.4 millicuries');
  /// Activity('2.5e6 dpm');
  /// ```
  ///
  /// Throws a [FormatException] if the unit or the text can't be read.
  factory Activity([Object amount = 0, Object? unit]) {
    if (amount is Activity && unit == null) return amount;
    if (amount is String && unit == null) return Activity.parse(amount);
    final value =
        amount is num ? amount : num.tryParse(amount.toString().trim());
    if (value == null) {
      throw FormatException('"$amount" is not a number. Write it like '
          'Activity(12.4, "mCi") or Activity("12.4 mCi").');
    }
    final u = unit == null
        ? ActivityUnit.becquerel
        : unit is ActivityUnit
            ? unit
            : ActivityUnit.parse(unit.toString());
    return Activity._(value * u.becquerels, u);
  }

  const Activity._(this.inBecquerel, this.unit);

  /// Reads an activity written as text, such as `12.4 mCi`, `370MBq`,
  /// `10.4 millicuries`, `1.2e3 Bq` or `52,004 cpm`.
  static Activity parse(String text) {
    final match = RegExp(
            r'^\s*([+-]?(?:\d[\d,]*\.?\d*|\.\d+)(?:[eE][+-]?\d+)?)\s*(.*?)\s*$')
        .firstMatch(text);
    if (match == null || match.group(2)!.isEmpty) {
      throw FormatException('Could not read "$text" as an activity. '
          'Write a number and a unit, like "12.4 mCi" or "370 MBq".');
    }
    final value = double.parse(match.group(1)!.replaceAll(',', ''));
    return Activity(value, ActivityUnit.parse(match.group(2)!));
  }

  /// Like [parse], but returns null instead of throwing.
  static Activity? tryParse(String text) {
    try {
      return parse(text);
    } on FormatException {
      return null;
    }
  }

  Activity.becquerel(num value)
      : this._(value.toDouble(), ActivityUnit.becquerel);
  Activity.kilobecquerel(num value)
      : this._(value * 1e3, ActivityUnit.kilobecquerel);
  Activity.megabecquerel(num value)
      : this._(value * 1e6, ActivityUnit.megabecquerel);
  Activity.gigabecquerel(num value)
      : this._(value * 1e9, ActivityUnit.gigabecquerel);
  Activity.terabecquerel(num value)
      : this._(value * 1e12, ActivityUnit.terabecquerel);
  Activity.curie(num value) : this._(value * 3.7e10, ActivityUnit.curie);
  Activity.millicurie(num value)
      : this._(value * 3.7e7, ActivityUnit.millicurie);
  Activity.microcurie(num value)
      : this._(value * 3.7e4, ActivityUnit.microcurie);
  Activity.nanocurie(num value) : this._(value * 37.0, ActivityUnit.nanocurie);
  Activity.disintegrationsPerMinute(num value)
      : this._(value / 60, ActivityUnit.disintegrationsPerMinute);

  /// Counts per second, assuming 100% counting efficiency (1 count = 1
  /// decay). Pass [efficiency] (0–1) to correct for your detector.
  Activity.countsPerSecond(num value, {double efficiency = 1})
      : this._(value / efficiency, ActivityUnit.countsPerSecond);

  /// Counts per minute, assuming 100% counting efficiency unless an
  /// [efficiency] (0–1) is given.
  Activity.countsPerMinute(num value, {double efficiency = 1})
      : this._(value / 60 / efficiency, ActivityUnit.countsPerMinute);

  double get inKilobecquerel => inBecquerel / 1e3;
  double get inMegabecquerel => inBecquerel / 1e6;
  double get inGigabecquerel => inBecquerel / 1e9;
  double get inTerabecquerel => inBecquerel / 1e12;
  double get inCurie => inBecquerel / 3.7e10;
  double get inMillicurie => inBecquerel / 3.7e7;
  double get inMicrocurie => inBecquerel / 3.7e4;
  double get inNanocurie => inBecquerel / 37;
  double get inDisintegrationsPerMinute => inBecquerel * 60;

  /// The amount in any unit, given by name: `'MBq'`, `'millicuries'`, `'dpm'`.
  double inUnit(Object unit) => inBecquerel / _unit(unit).becquerels;

  /// The same activity, shown in a different unit.
  Activity to(Object unit) => Activity._(inBecquerel, _unit(unit));

  /// The amount in this activity's own [unit].
  double get value => inUnit(unit);

  /// Text such as `12.4 mCi`, rounded to [significantFigures], in [unit]
  /// (defaults to this activity's own unit).
  String format({Object? unit, int significantFigures = 4}) {
    final u = unit == null ? this.unit : _unit(unit);
    return '${formatNumber(inUnit(u), significantFigures: significantFigures)} ${u.symbol}';
  }

  @override
  String toString() => format();

  Activity operator +(Activity other) =>
      Activity._(inBecquerel + other.inBecquerel, unit);
  Activity operator -(Activity other) =>
      Activity._(inBecquerel - other.inBecquerel, unit);
  Activity operator *(num factor) => Activity._(inBecquerel * factor, unit);
  Activity operator /(num divisor) => Activity._(inBecquerel / divisor, unit);

  bool operator <(Activity other) => inBecquerel < other.inBecquerel;
  bool operator <=(Activity other) => inBecquerel <= other.inBecquerel;
  bool operator >(Activity other) => inBecquerel > other.inBecquerel;
  bool operator >=(Activity other) => inBecquerel >= other.inBecquerel;

  @override
  int compareTo(Activity other) => inBecquerel.compareTo(other.inBecquerel);

  /// Two activities are equal when they are the same amount, whatever unit
  /// they are shown in. (Comparison is exact, so results of different
  /// calculations may differ by floating-point rounding.)
  @override
  bool operator ==(Object other) =>
      other is Activity && inBecquerel == other.inBecquerel;

  @override
  int get hashCode => inBecquerel.hashCode;

  static ActivityUnit _unit(Object unit) =>
      unit is ActivityUnit ? unit : ActivityUnit.parse(unit.toString());
}
