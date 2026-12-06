/// Parsing and formatting helpers shared by the human and agent interfaces.
library;

import 'dart:math' as math;

/// Seconds in one Julian year (365.25 days), used for year-long durations.
const secondsPerYear = 365.25 * 86400;

const _durationUnits = <String, double>{
  'ms': 1e-3,
  'msec': 1e-3,
  'millisecond': 1e-3,
  'milliseconds': 1e-3,
  's': 1,
  'sec': 1,
  'secs': 1,
  'second': 1,
  'seconds': 1,
  'm': 60,
  'min': 60,
  'mins': 60,
  'minute': 60,
  'minutes': 60,
  'h': 3600,
  'hr': 3600,
  'hrs': 3600,
  'hour': 3600,
  'hours': 3600,
  'd': 86400,
  'day': 86400,
  'days': 86400,
  'w': 604800,
  'wk': 604800,
  'week': 604800,
  'weeks': 604800,
  'y': secondsPerYear,
  'yr': secondsPerYear,
  'yrs': secondsPerYear,
  'year': secondsPerYear,
  'years': secondsPerYear,
};

/// Parses a length of time written the way people write it, returning seconds.
///
/// Accepts `3h`, `3 hours`, `1h 30m`, `1 hour and 30 minutes`, `90 min`,
/// `2.5 days`, `-2h` (in the past), and ISO 8601 durations such as `PT1H30M`.
double parseDurationSeconds(String text) {
  final original = text;
  var s = text.trim().toLowerCase();
  if (s.isEmpty) throw FormatException('Empty duration.');

  var sign = 1.0;
  if (s.startsWith('-')) {
    sign = -1;
    s = s.substring(1).trim();
  } else if (s.startsWith('+')) {
    s = s.substring(1).trim();
  }

  final iso = RegExp(
          r'^p(?:(\d+(?:\.\d+)?)y)?(?:(\d+(?:\.\d+)?)w)?(?:(\d+(?:\.\d+)?)d)?'
          r'(?:t(?:(\d+(?:\.\d+)?)h)?(?:(\d+(?:\.\d+)?)m)?(?:(\d+(?:\.\d+)?)s)?)?$')
      .firstMatch(s);
  if (iso != null && s != 'p') {
    const factors = [secondsPerYear, 604800.0, 86400.0, 3600.0, 60.0, 1.0];
    var total = 0.0;
    for (var i = 0; i < factors.length; i++) {
      final g = iso.group(i + 1);
      if (g != null) total += double.parse(g) * factors[i];
    }
    return sign * total;
  }

  s = s.replaceAll(RegExp(r'\band\b|,'), ' ');
  final part = RegExp(r'(\d+(?:\.\d+)?(?:e[+-]?\d+)?)\s*([a-z]+)');
  var total = 0.0;
  var consumed = 0;
  for (final m in part.allMatches(s)) {
    final factor = _durationUnits[m.group(2)!];
    if (factor == null) {
      throw FormatException('Unknown time unit "${m.group(2)}" in "$original". '
          'Use s, min, h, d, w or y (for example "3h" or "1h 30min").');
    }
    total += double.parse(m.group(1)!) * factor;
    consumed += m.group(0)!.replaceAll(' ', '').length;
  }
  if (consumed == 0 || consumed != s.replaceAll(' ', '').length) {
    throw FormatException('Could not read "$original" as a length of time. '
        'Write it like "3h", "90 min", "1h 30m", "2.5 days" or "PT3H".');
  }
  return sign * total;
}

/// Parses a duration string into a [Duration] (see [parseDurationSeconds]).
Duration parseDuration(String text) =>
    secondsToDuration(parseDurationSeconds(text));

/// Converts seconds to a [Duration], rounding to the nearest microsecond.
Duration secondsToDuration(double seconds) {
  if (seconds.isNaN || seconds.abs() > 9.2e12) {
    throw RangeError('$seconds s is too long to fit in a Dart Duration '
        '(about 292,000 years maximum). Use the seconds or years value instead.');
  }
  return Duration(microseconds: (seconds * 1e6).round());
}

/// Converts a [Duration] to seconds as a double.
double durationToSeconds(Duration d) => d.inMicroseconds / 1e6;

/// Writes a length of time in the largest sensible unit, e.g. `3.75 h`.
String formatSeconds(double seconds, {int significantFigures = 4}) {
  final sign = seconds < 0 ? '-' : '';
  final a = seconds.abs();
  String f(double v, String unit) =>
      '$sign${formatNumber(v, significantFigures: significantFigures)} $unit';
  if (a >= secondsPerYear) return f(a / secondsPerYear, 'y');
  if (a >= 86400) return f(a / 86400, 'd');
  if (a >= 3600) return f(a / 3600, 'h');
  if (a >= 60) return f(a / 60, 'min');
  if (a >= 1 || a == 0) return f(a, 's');
  return f(a * 1000, 'ms');
}

/// Writes a [Duration] as friendly text, e.g. `2 h 15 min`.
String formatDuration(Duration d) {
  if (d.inMicroseconds.abs() < 60e6) {
    return formatSeconds(durationToSeconds(d));
  }
  final sign = d.isNegative ? '-' : '';
  var rest = d.abs();
  final parts = <String>[];
  final days = rest.inDays;
  if (days > 0) parts.add('$days d');
  rest -= Duration(days: days);
  final hours = rest.inHours;
  if (hours > 0) parts.add('$hours h');
  rest -= Duration(hours: hours);
  final minutes = (rest.inSeconds / 60).round();
  if (minutes > 0 && days == 0) parts.add('$minutes min');
  if (parts.isEmpty) parts.add('0 min');
  return sign + parts.join(' ');
}

/// Rounds to [significantFigures] and drops trailing zeros: `3.7500` → `3.75`.
String formatNumber(num value, {int significantFigures = 4}) {
  if (value == 0) return '0';
  if (!value.isFinite) return value.toString();
  final magnitude = (math.log(value.abs()) / math.ln10).floor();
  if (magnitude >= 9 || magnitude < -4) {
    var text = value.toStringAsExponential(significantFigures - 1);
    text = text.replaceFirst(RegExp(r'\.?0+e'), 'e');
    return text.replaceFirst('e+', 'e');
  }
  final decimals = math.max(0, significantFigures - 1 - magnitude);
  var text = value.toStringAsFixed(decimals);
  if (text.contains('.')) {
    text =
        text.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  }
  return text;
}
