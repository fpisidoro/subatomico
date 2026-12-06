/// Activity units and forgiving, human-friendly parsing of unit names.
library;

/// A unit of radioactivity, defined by how many becquerels one unit is.
class ActivityUnit {
  /// Canonical symbol, e.g. `mCi`.
  final String symbol;

  /// Singular name, e.g. `millicurie`.
  final String name;

  /// Number of becquerels in one of this unit.
  final double becquerels;

  const ActivityUnit(this.symbol, this.name, this.becquerels);

  static const becquerel = ActivityUnit('Bq', 'becquerel', 1);
  static const millibecquerel = ActivityUnit('mBq', 'millibecquerel', 1e-3);
  static const kilobecquerel = ActivityUnit('kBq', 'kilobecquerel', 1e3);
  static const megabecquerel = ActivityUnit('MBq', 'megabecquerel', 1e6);
  static const gigabecquerel = ActivityUnit('GBq', 'gigabecquerel', 1e9);
  static const terabecquerel = ActivityUnit('TBq', 'terabecquerel', 1e12);
  static const petabecquerel = ActivityUnit('PBq', 'petabecquerel', 1e15);
  static const curie = ActivityUnit('Ci', 'curie', 3.7e10);
  static const kilocurie = ActivityUnit('kCi', 'kilocurie', 3.7e13);
  static const millicurie = ActivityUnit('mCi', 'millicurie', 3.7e7);
  static const microcurie = ActivityUnit('µCi', 'microcurie', 3.7e4);
  static const nanocurie = ActivityUnit('nCi', 'nanocurie', 37);
  static const picocurie = ActivityUnit('pCi', 'picocurie', 0.037);
  static const rutherford = ActivityUnit('Rd', 'rutherford', 1e6);
  static const disintegrationsPerSecond =
      ActivityUnit('dps', 'disintegration per second', 1);
  static const disintegrationsPerMinute =
      ActivityUnit('dpm', 'disintegration per minute', 1 / 60);

  /// Counts per second, treated as disintegrations per second (that is,
  /// 100% counting efficiency). Divide by your detector efficiency first if
  /// you need true activity.
  static const countsPerSecond = ActivityUnit('cps', 'count per second', 1);

  /// Counts per minute, treated as disintegrations per minute (100% counting
  /// efficiency).
  static const countsPerMinute =
      ActivityUnit('cpm', 'count per minute', 1 / 60);

  /// Every supported unit.
  static const all = [
    becquerel,
    millibecquerel,
    kilobecquerel,
    megabecquerel,
    gigabecquerel,
    terabecquerel,
    petabecquerel,
    curie,
    kilocurie,
    millicurie,
    microcurie,
    nanocurie,
    picocurie,
    rutherford,
    disintegrationsPerSecond,
    disintegrationsPerMinute,
    countsPerSecond,
    countsPerMinute,
  ];

  /// Finds a unit from almost any reasonable spelling: `MBq`, `megabecquerels`,
  /// `mCi`, `millicurie`, `uCi`, `µCi`, `dpm`, `counts/min`, ...
  ///
  /// Throws a [FormatException] that explains the problem when the unit is
  /// unknown or ambiguous (for example `mbq`, which could be MBq or mBq).
  static ActivityUnit parse(String text) {
    final unit = tryParse(text);
    if (unit != null) return unit;
    final key = _normalize(text);
    if (text.trim() == 'MCi') {
      throw FormatException(
          '"MCi" is ambiguous: use "mCi" for millicurie. Megacuries are not '
          'supported; use 1e6 Ci.');
    }
    if (key == 'mbq') {
      throw FormatException(
          '"$text" is ambiguous: use "MBq" for megabecquerel or "mBq" for '
          'millibecquerel.');
    }
    throw FormatException('Unknown activity unit "$text". '
        'Try one of: ${all.map((u) => u.symbol).toSet().join(', ')}.');
  }

  /// Like [parse] but returns null instead of throwing.
  static ActivityUnit? tryParse(String text) {
    final trimmed = text.trim();
    // Case matters for SI prefixes (MBq vs mBq), so try exact symbols first.
    final exact = _symbols[trimmed.replaceAll('μ', 'µ')];
    if (exact != null) return exact;
    if (trimmed == 'MCi') return null; // megacurie or a mistyped mCi?
    return _aliases[_normalize(trimmed)];
  }

  static String _normalize(String text) => text
      .toLowerCase()
      .replaceAll(RegExp(r'[\s_.\-]'), '')
      .replaceAll('μ', 'u')
      .replaceAll('µ', 'u')
      .replaceAll('/', 'per');

  static final Map<String, ActivityUnit> _symbols = {
    for (final u in all) u.symbol: u,
    'uCi': microcurie,
  };

  static final Map<String, ActivityUnit> _aliases = () {
    final map = <String, ActivityUnit>{};
    void add(ActivityUnit unit, List<String> spellings) {
      for (final s in [...spellings, unit.name, '${unit.name}s']) {
        map[_normalize(s)] = unit;
      }
    }

    // Lower-case symbols that are unambiguous. 'mbq' is deliberately absent.
    add(becquerel, ['bq', 'becquerels', 'bequerel', 'bequerels']);
    add(kilobecquerel, ['kbq']);
    add(gigabecquerel, ['gbq']);
    add(terabecquerel, ['tbq']);
    add(petabecquerel, ['pbq']);
    add(megabecquerel, []);
    add(millibecquerel, []);
    add(curie, ['ci']);
    add(kilocurie, ['kci']);
    add(millicurie, ['mci', 'millicuries']);
    add(microcurie, ['uci']);
    add(nanocurie, ['nci']);
    add(picocurie, ['pci']);
    add(rutherford, ['rd', 'rutherfords']);
    add(disintegrationsPerSecond, [
      'dps',
      'd/s',
      'disintegrations per second',
      'decays per second',
      'decays/s',
    ]);
    add(disintegrationsPerMinute, [
      'dpm',
      'd/min',
      'disintegrations per minute',
      'decays per minute',
      'decays/min',
    ]);
    add(countsPerSecond, [
      'cps',
      'c/s',
      'counts per second',
      'counts/s',
      'counts/sec',
    ]);
    add(countsPerMinute, [
      'cpm',
      'c/min',
      'counts per minute',
      'counts/min',
    ]);
    return map;
  }();

  @override
  String toString() => symbol;
}
