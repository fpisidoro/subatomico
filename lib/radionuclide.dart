import 'dart:math' as math;

import 'src/data/halflives.dart';
import 'src/nuclide_data.dart';
import 'src/text.dart';

/// A radioactive isotope and its half-life.
///
/// ```dart
/// var iodine = Radionuclide('I-131');
/// var same = Radionuclide('iodine 131');      // spelling is forgiving
/// var custom = Radionuclide.halflife(Duration(days: 6, hours: 18));
/// ```
class Radionuclide {
  /// Symbol such as `F-18`, or null for a nuclide created from a half-life.
  final String? symbol;

  /// Full name such as `fluorine-18`, or null for a custom nuclide.
  final String? name;

  /// Half-life in seconds. Use this for very long-lived isotopes (U-238,
  /// U-235, I-129) whose half-lives are too long for a Dart [Duration].
  final double halflifeInSeconds;

  final NuclideData? _data;

  /// Looks up a built-in isotope. Accepts `F-18`, `F18`, `f 18`,
  /// `fluorine-18`, `Fluorine 18`, `Tc-99m`, `Tc99m`, `technetium-99m`, ...
  ///
  /// Throws an [ArgumentError] explaining what went wrong, with suggestions,
  /// if the isotope is not built in. Use [Radionuclide.halflife] for those.
  factory Radionuclide(String isotope) {
    final data = _find(isotope);
    if (data == null) throw ArgumentError(_notFoundMessage(isotope));
    return Radionuclide._fromData(data);
  }

  /// Same as [Radionuclide.new]; kept from the original API.
  factory Radionuclide.isotope(String isotope) = Radionuclide;

  /// Creates a radionuclide that is not built in, from its half-life.
  Radionuclide.halflife(Duration halflife)
      : this.halflifeSeconds(durationToSeconds(halflife));

  /// Creates a radionuclide from a half-life in seconds.
  Radionuclide.halflifeSeconds(this.halflifeInSeconds, {this.name})
      : symbol = null,
        _data = null {
    if (!(halflifeInSeconds > 0)) {
      throw ArgumentError.value(
          halflifeInSeconds, 'halflife', 'Half-life must be positive.');
    }
  }

  Radionuclide._fromData(NuclideData data)
      : symbol = data.symbol,
        name = data.name,
        halflifeInSeconds = data.halflifeSeconds,
        _data = data;

  /// Like [Radionuclide.new], but returns null if the isotope isn't built in.
  static Radionuclide? tryParse(String isotope) {
    final data = _find(isotope);
    return data == null ? null : Radionuclide._fromData(data);
  }

  /// Whether an isotope's half-life is built in.
  static bool included(String isotope) => _find(isotope) != null;

  /// Every built-in isotope symbol, sorted: `Am-241`, `At-211`, ...
  static List<String> listAbbreviations() =>
      [for (final d in builtInNuclides) d.symbol];

  /// Every built-in isotope's full name, sorted: `americium-241`, ...
  static List<String> listFullNames() =>
      [for (final d in builtInNuclides) d.name]..sort();

  /// Every built-in isotope.
  static List<Radionuclide> get all =>
      [for (final d in builtInNuclides) Radionuclide._fromData(d)];

  /// The half-life as a Dart [Duration].
  ///
  /// Throws a [RangeError] for half-lives over about 292,000 years; use
  /// [halflifeInSeconds] or [halflifeInYears] for those.
  Duration get halflife => secondsToDuration(halflifeInSeconds);

  /// Half-life in hours.
  double get halflifeInHours => halflifeInSeconds / 3600;

  /// Half-life in days.
  double get halflifeInDays => halflifeInSeconds / 86400;

  /// Half-life in years (365.25 days).
  double get halflifeInYears => halflifeInSeconds / secondsPerYear;

  /// The half-life written for people, e.g. `109.77 min` or `6.0072 h`.
  String get halflifeText =>
      _data?.halflifeText ?? formatSeconds(halflifeInSeconds);

  /// The decay constant λ = ln 2 / T½, per second.
  double get decayConstant => math.ln2 / halflifeInSeconds;

  /// Main decay mode (`B-`, `EC`, `EC+B+`, `A`, `IT`), if built in.
  String? get decayMode => _data?.decayMode;

  /// Where the half-life came from.
  String get source => _data == null
      ? 'user supplied'
      : 'ENSDF via IAEA Nuclear Data Services (evaluation ${_data.evaluationDate})';

  /// Fraction of activity remaining after [elapsed] (negative = earlier).
  double decayFactor(Duration elapsed) =>
      decayFactorAfterSeconds(durationToSeconds(elapsed));

  /// Fraction of activity remaining after [seconds].
  double decayFactorAfterSeconds(double seconds) =>
      math.pow(0.5, seconds / halflifeInSeconds).toDouble();

  @override
  String toString() => symbol == null
      ? 'Radionuclide(T½ = $halflifeText)'
      : '$symbol (T½ = $halflifeText)';

  @override
  bool operator ==(Object other) =>
      other is Radionuclide &&
      other.symbol == symbol &&
      other.halflifeInSeconds == halflifeInSeconds;

  @override
  int get hashCode => Object.hash(symbol, halflifeInSeconds);

  // --- name lookup -------------------------------------------------------

  static final Map<String, NuclideData> _index = {
    for (final d in builtInNuclides) ...{
      _key(d.symbol): d,
      _key(d.name): d,
      if (d.name.startsWith('cesium'))
        _key(d.name.replaceFirst('cesium', 'caesium')): d,
      if (d.name.startsWith('sulfur'))
        _key(d.name.replaceFirst('sulfur', 'sulphur')): d,
    }
  };

  static String _key(String s) =>
      s.toLowerCase().replaceAll(RegExp(r'[\s\-_]'), '');

  static NuclideData? _find(String text) {
    var key = _key(text);
    // Accept mass-first spellings like "18F", "99mTc", "131-I".
    final massFirst = RegExp(r'^(\d+m?)([a-z]+)$').firstMatch(key);
    if (massFirst != null) key = '${massFirst.group(2)}${massFirst.group(1)}';
    return _index[key];
  }

  static String _notFoundMessage(String text) {
    final key = _key(text);
    final letters = RegExp(r'^[a-z]+').stringMatch(key) ?? '';
    final hasMass = RegExp(r'\d').hasMatch(key);
    final sameElement = builtInNuclides
        .where((d) =>
            letters.isNotEmpty &&
            (_key(d.symbol).replaceAll(RegExp(r'\d+m?$'), '') == letters ||
                _key(d.name).replaceAll(RegExp(r'\d+m?$'), '') == letters))
        .map((d) => d.symbol)
        .toList();
    final buffer = StringBuffer('"$text" is not a built-in isotope.');
    if (!hasMass && sameElement.isNotEmpty) {
      buffer.write(' Include the mass number, e.g. ${sameElement.join(', ')}.');
    } else if (sameElement.isNotEmpty) {
      buffer.write(
          ' Built-in isotopes of that element: ${sameElement.join(', ')}.');
    }
    buffer.write(' For other isotopes, give the half-life instead '
        '(Radionuclide.halflife(...) in Dart, or the halflife argument).');
    return buffer.toString();
  }
}
