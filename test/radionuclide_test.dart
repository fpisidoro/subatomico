import 'dart:math' as math;

import 'package:subatomico/subatomico.dart';
import 'package:test/test.dart';

void main() {
  group('Finding isotopes', () {
    test('included', () {
      expect(Radionuclide.included('I-131'), isTrue);
      expect(Radionuclide.included('iodine'), isFalse);
      expect(Radionuclide.included('U-237'), isFalse);
    });

    test('forgiving spellings all find the same isotope', () {
      for (final spelling in [
        'Ga-68',
        'Ga68',
        'ga 68',
        'Gallium-68',
        'gallium 68',
        'GALLIUM68',
        '68Ga',
        '68-Ga',
      ]) {
        expect(Radionuclide(spelling).symbol, 'Ga-68', reason: spelling);
      }
    });

    test('metastable states', () {
      expect(Radionuclide('Tc99m').symbol, 'Tc-99m');
      expect(Radionuclide('99mTc').symbol, 'Tc-99m');
      expect(Radionuclide('technetium-99m').symbol, 'Tc-99m');
      expect(Radionuclide('Tc-99').symbol, 'Tc-99');
    });

    test('alternative element spellings', () {
      expect(Radionuclide('caesium-137').symbol, 'Cs-137');
      expect(Radionuclide('sulphur-35').symbol, 'S-35');
    });

    test('isotope() still works', () {
      expect(Radionuclide.isotope('COBALT 57').symbol, 'Co-57');
    });

    test('unknown isotopes explain what to do', () {
      expect(
          () => Radionuclide('iodine'),
          throwsA(isA<ArgumentError>()
              .having((e) => e.message, 'message', contains('I-131'))));
      expect(
          () => Radionuclide('technetium 991'),
          throwsA(isA<ArgumentError>()
              .having((e) => e.message, 'message', contains('Tc-99m'))));
      expect(Radionuclide.tryParse('Xx-1'), isNull);
    });

    test('lists', () {
      final symbols = Radionuclide.listAbbreviations();
      expect(symbols.length, 79);
      expect(symbols.first, 'Am-241');
      expect(symbols, contains('F-18'));
      expect(Radionuclide.listFullNames(), contains('fluorine-18'));
      expect(Radionuclide.all.length, 79);
    });
  });

  group('Half-lives (ENSDF)', () {
    test('values', () {
      expect(
          Radionuclide('F-18').halflifeInSeconds, closeTo(109.77 * 60, 1e-6));
      expect(Radionuclide('Tc-99m').halflifeInHours, closeTo(6.0072, 1e-9));
      expect(Radionuclide('I-131').halflifeInDays, closeTo(8.0252, 1e-9));
      expect(Radionuclide('Ga-68').halflife.inMinutes, 67);
      expect(Radionuclide('Kr-81m').halflifeInSeconds, closeTo(13.1, 1e-9));
      expect(Radionuclide('Re-186').halflifeInDays, closeTo(3.7185, 1e-9));
    });

    test('text and metadata', () {
      final f18 = Radionuclide('F-18');
      expect(f18.halflifeText, '109.77 min');
      expect(f18.name, 'fluorine-18');
      expect(f18.decayMode, 'EC+B+');
      expect(f18.source, contains('ENSDF'));
      expect(f18.decayConstant, closeTo(math.ln2 / 6586.2, 1e-15));
      expect(f18.toString(), 'F-18 (T½ = 109.77 min)');
    });

    test('very long half-lives keep full precision', () {
      final u238 = Radionuclide('U-238');
      expect(u238.halflifeInYears, closeTo(4.468e9, 1e7));
      expect(() => u238.halflife, throwsRangeError);
    });

    test('custom half-life', () {
      final custom = Radionuclide.halflife(Duration(seconds: 123));
      expect(custom.halflife.inSeconds, 123);
      expect(custom.symbol, isNull);
      expect(custom.source, 'user supplied');
      expect(() => Radionuclide.halflife(Duration.zero), throwsArgumentError);
    });

    test('decay factor', () {
      final f18 = Radionuclide('F-18');
      expect(f18.decayFactor(f18.halflife), closeTo(0.5, 1e-9));
      expect(f18.decayFactor(f18.halflife * 2), closeTo(0.25, 1e-9));
      expect(f18.decayFactor(-f18.halflife), closeTo(2, 1e-9));
    });
  });
}
