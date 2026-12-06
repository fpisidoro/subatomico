import 'package:subatomico/extensions.dart';
import 'package:subatomico/subatomico.dart';
import 'package:test/test.dart';

void main() {
  group('Creating activities', () {
    test('named constructors', () {
      expect(Activity.becquerel(500).inBecquerel, 500);
      expect(Activity.kilobecquerel(2).inBecquerel, 2000);
      expect(Activity.megabecquerel(5).inBecquerel, 5e6);
      expect(Activity.gigabecquerel(1).inBecquerel, 1e9);
      expect(Activity.curie(1).inBecquerel, 3.7e10);
      expect(Activity.millicurie(1).inBecquerel, 3.7e7);
      expect(Activity.microcurie(1).inBecquerel, 3.7e4);
      expect(Activity.nanocurie(1).inBecquerel, 37);
      expect(Activity.countsPerSecond(500).inBecquerel, 500);
      expect(
          Activity.countsPerMinute(100).inBecquerel, closeTo(100 / 60, 1e-12));
      expect(Activity.disintegrationsPerMinute(60).inBecquerel, 1);
    });

    test('counting efficiency', () {
      expect(Activity.countsPerSecond(30, efficiency: 0.3).inBecquerel,
          closeTo(100, 1e-9));
    });

    test('number and unit', () {
      expect(Activity(12.4, 'mCi').inMillicurie, closeTo(12.4, 1e-12));
      expect(Activity(370, 'megabecquerels').inMillicurie, closeTo(10, 1e-12));
      expect(Activity(1, ActivityUnit.curie).inBecquerel, 3.7e10);
      expect(Activity('5', 'uCi').inMicrocurie, closeTo(5, 1e-12));
    });

    test('one piece of text', () {
      expect(Activity('10.4 millicuries').inMillicurie, closeTo(10.4, 1e-12));
      expect(Activity('370MBq').inMegabecquerel, closeTo(370, 1e-12));
      expect(Activity('1.2e3 Bq').inBecquerel, closeTo(1200, 1e-9));
      expect(Activity('52,004 cpm').inUnit('cpm'), closeTo(52004, 1e-6));
      expect(Activity('5 µCi').inMicrocurie, closeTo(5, 1e-12));
      expect(Activity('5 μCi').inMicrocurie, closeTo(5, 1e-12)); // Greek mu
      expect(Activity('2 GBQ').inGigabecquerel, closeTo(2, 1e-12));
      expect(Activity('3 counts/min').inUnit('cpm'), closeTo(3, 1e-12));
    });

    test('empty activity is zero becquerels', () {
      expect(Activity().inBecquerel, 0);
    });

    test('bad input explains itself', () {
      expect(() => Activity('12.4'), throwsFormatException);
      expect(() => Activity('lots of mCi'), throwsFormatException);
      expect(() => Activity(5, 'furlongs'), throwsFormatException);
      expect(Activity.tryParse('nonsense'), isNull);
    });

    test('mbq and MCi are ambiguous', () {
      expect(
          () => Activity('10 mbq'),
          throwsA(isA<FormatException>()
              .having((e) => e.message, 'message', contains('MBq'))));
      expect(() => Activity('10 MCi'), throwsFormatException);
      expect(Activity('10 mBq').inBecquerel, closeTo(0.01, 1e-15));
      expect(Activity('10 MBq').inBecquerel, 1e7);
    });
  });

  group('Converting activities', () {
    final dose = Activity(12.4, 'mCi');

    test('output getters', () {
      expect(dose.inMegabecquerel, closeTo(458.8, 1e-9));
      expect(dose.inGigabecquerel, closeTo(0.4588, 1e-12));
      expect(dose.inKilobecquerel, closeTo(458800, 1e-6));
      expect(dose.inCurie, closeTo(0.0124, 1e-15));
      expect(dose.inMicrocurie, closeTo(12400, 1e-9));
      expect(dose.inNanocurie, closeTo(1.24e7, 1e-3));
      expect(Activity.becquerel(1).inDisintegrationsPerMinute, 60);
    });

    test('inUnit and to', () {
      expect(dose.inUnit('MBq'), closeTo(458.8, 1e-9));
      expect(dose.to('MBq').toString(), '458.8 MBq');
      expect(dose.to('MBq').inMillicurie, closeTo(12.4, 1e-12));
    });

    test('toString keeps the unit it was made in', () {
      expect(dose.toString(), '12.4 mCi');
      expect(Activity('370 MBq').toString(), '370 MBq');
      expect(dose.format(unit: 'GBq', significantFigures: 2), '0.46 GBq');
    });

    test('arithmetic and comparison', () {
      expect((Activity('1 mCi') + Activity('37 MBq')).inMillicurie,
          closeTo(2, 1e-12));
      expect((Activity('3 mCi') - Activity('1 mCi')).inMillicurie,
          closeTo(2, 1e-12));
      expect((Activity('3 mCi') * 2).inMillicurie, closeTo(6, 1e-12));
      expect((Activity('3 mCi') / 3).inMillicurie, closeTo(1, 1e-12));
      expect(Activity('1 mCi') > Activity('1 MBq'), isTrue);
      expect(Activity('1 mCi') == Activity('37 MBq'), isTrue);
      expect([Activity('1 Ci'), Activity('1 Bq')]..sort(),
          [Activity('1 Bq'), Activity('1 Ci')]);
    });
  });

  group('Number extensions', () {
    test('activities', () {
      expect(370.MBq.inMillicurie, closeTo(10, 1e-12));
      expect(12.4.mCi.toString(), '12.4 mCi');
      expect(1.Ci.inGigabecquerel, closeTo(37, 1e-12));
      expect(5.uCi.inKilobecquerel, closeTo(185, 1e-12));
    });

    test('times', () {
      expect(3.hours, Duration(hours: 3));
      expect(1.5.hours, Duration(minutes: 90));
      expect(2.days, Duration(days: 2));
      expect(90.seconds, Duration(minutes: 1, seconds: 30));
    });
  });
}
