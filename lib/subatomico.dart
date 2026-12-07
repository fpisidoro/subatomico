/// Radioactivity made easy: half-lives, unit conversions and decay.
///
/// ```dart
/// import 'package:subatomico/subatomico.dart';
///
/// var dose = Radioactive('F-18', '12.4 mCi', DateTime.now());
/// print(dose.activityAfter(Duration(hours: 3))); // 3.979 mCi
/// ```
library;

export 'activity.dart';
export 'radioactive.dart';
export 'radionuclide.dart';
export 'src/text.dart'
    show parseDuration, parseDurationSeconds, formatDuration, formatSeconds;
export 'src/units.dart' show ActivityUnit;
