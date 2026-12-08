// Everyday nuclear medicine and radiation safety questions, answered with
// subatomico. Run with: dart run example/scenarios.dart
import 'package:subatomico/subatomico.dart';

void main() {
  // 1. Morning Tc-99m vial: what's left after lunch?
  final vial = Radioactive('Tc-99m', '30 mCi', DateTime(2026, 12, 7, 7, 0));
  print('1. Tc-99m at 1 PM: ${vial.activityAt(DateTime(2026, 12, 7, 13, 0))}');

  // 2. Drawing up F-18 ahead of time.
  final needed = Radioactive('F-18', '10 mCi', DateTime(2026, 12, 7, 14, 0));
  print(
      '2. Draw at 12:30: ${needed.activityAt(DateTime(2026, 12, 7, 12, 30))}');

  // 3. Ga-68 PSMA: latest injection time for a 5 mCi dose.
  final ga68 = Radioactive('Ga-68', '30 mCi', DateTime(2026, 12, 7, 9, 0));
  print('3. Inject 5 mCi by: ${ga68.whenActivityIs('5 mCi')}');

  // 4. I-131 capsule calibrated for Friday noon, given Thursday at 9 AM.
  final capsule =
      Radioactive('I-131', '150 mCi', DateTime(2026, 12, 11, 12, 0));
  print(
      '4. Thursday 9 AM: ${capsule.activityAt(DateTime(2026, 12, 10, 9, 0))}');

  // 5. Lu-177 label in GBq.
  final lu = Activity('7.4 GBq');
  print('5. 7.4 GBq = ${lu.to('mCi')}');

  // 6. Wipe test with a 30% efficient counter vs the 0.005 µCi limit.
  final wipe = Activity.countsPerMinute(2200, efficiency: 0.30);
  final limit = Activity('0.005 µCi');
  print('6. Wipe ${wipe.format(unit: 'dpm')} vs limit '
      '${limit.format(unit: 'dpm')}: ${wipe < limit ? 'pass' : 'FAIL'}');

  // 7. Decay-in-storage: 10 half-lives of I-131.
  final i131 = Radionuclide('I-131');
  final tenHalflives = i131.halflife * 10;
  print('7. 10 half-lives of I-131: ${formatDuration(tenHalflives)} '
      '(${(i131.halflifeInDays * 10).toStringAsFixed(1)} days), '
      'leaves ${(i131.decayFactor(tenHalflives) * 100).toStringAsFixed(3)}%');

  // 8. Old Cs-137 check source.
  final checkSource = Radioactive('Cs-137', '200 µCi', DateTime(1995, 6, 1));
  print('8. Cs-137 on 2026-12-07: '
      '${checkSource.activityAt(DateTime(2026, 12, 7))}');

  // 9. An isotope that isn't built in: Tb-161, T½ 6.89 days.
  final tb161 = Radionuclide.halflife(Duration(hours: 165, minutes: 22));
  final tbDose = Radioactive(tb161, '100 mCi', DateTime(2026, 12, 7, 8, 0));
  print('9. Tb-161 after 3 days: '
      '${tbDose.activityAfter(Duration(days: 3))}');

  // 10. Mixing units.
  final total = Activity('10 mCi') + Activity('185 MBq') + Activity('2500 µCi');
  print('10. Total: $total (${total.to('MBq')})');
}
