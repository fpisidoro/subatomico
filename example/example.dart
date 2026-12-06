import 'package:subatomico/extensions.dart';
import 'package:subatomico/subatomico.dart';

void main() {
  // I have a 12.4 mCi dose of F-18 FDG calibrated at 8:00, but the patient
  // can't be injected for another 3 hours. What will the activity be then?
  final calibration = DateTime(2026, 12, 6, 8, 0);
  final dose = Radioactive('F-18', '12.4 mCi', calibration);

  print('At injection: ${dose.activityAfter(Duration(hours: 3))}');
  print('In MBq: ${dose.activityAfter(Duration(hours: 3)).to('MBq')}');

  // When will it be down to 5 mCi?
  print('Reaches 5 mCi after ${formatDuration(dose.timeUntil('5 mCi'))}, '
      'at ${dose.whenActivityIs('5 mCi')}');

  // Half-lives without looking them up.
  final tc = Radionuclide('Tc-99m');
  print('$tc — ${tc.source}');
  print('F-18 half-life in hours: ${Radionuclide('F-18').halflifeInHours}');

  // Unit conversions.
  final iodine = Activity('150 mCi');
  print('$iodine = ${iodine.to('GBq')} = ${iodine.to('MBq')}');
  print('10 mCi + 185 MBq = ${Activity('10 mCi') + Activity('185 MBq')}');
  print('1 mCi == 37 MBq: ${Activity('1 mCi') == Activity('37 MBq')}');

  // The optional shorthand.
  print('370 MBq in mCi: ${370.MBq.inMillicurie}');
  print(
      'Shorthand decay: ${Radioactive('F-18', 12.4.mCi, calibration).activityAfter(3.hours)}');
}
