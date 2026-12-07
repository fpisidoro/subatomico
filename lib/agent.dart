/// JSON-in, JSON-out versions of the subatomico calculations, for AI agents
/// and other programs. The CLI (`subatomico --json`) and the MCP server
/// (`subatomico mcp`) both use these.
///
/// Every result includes the inputs as understood, the answer at full
/// precision, rounded display text, the formula with numbers filled in, and
/// the half-life used with its source, so the working can be checked.
library;

import 'dart:math' as math;

import 'subatomico.dart';
import 'src/text.dart';

/// A problem with a tool's input. The message says how to fix it.
class ToolError implements Exception {
  final String message;
  ToolError(this.message);
  @override
  String toString() => message;
}

/// Describes one tool: its name, what it does, and its JSON Schema input.
class ToolDefinition {
  final String name;
  final String title;
  final String description;
  final Map<String, Object?> inputSchema;
  final Map<String, Object?> Function(Map<String, Object?> args) run;

  const ToolDefinition(
      this.name, this.title, this.description, this.inputSchema, this.run);

  Map<String, Object?> toJson() => {
        'name': name,
        'title': title,
        'description': description,
        'inputSchema': inputSchema,
        'annotations': {'readOnlyHint': true, 'openWorldHint': false},
      };
}

const _defaultUnits = [
  'Bq',
  'kBq',
  'MBq',
  'GBq',
  'Ci',
  'mCi',
  'µCi',
  'nCi',
  'dpm'
];

const _activityDescription =
    'Activity as text: a number and a unit, e.g. "12.4 mCi", "370 MBq", '
    '"2.5e6 dpm". Units: Bq, kBq, MBq, GBq, TBq, Ci, mCi, µCi (or uCi), nCi, '
    'pCi, dps, dpm, cps, cpm. Case matters only for MBq vs mBq.';

const _isotopeSchema = {
  'type': 'string',
  'description': 'Isotope, e.g. "F-18", "Tc-99m", "I-131", "gallium-68". '
      'Call list_isotopes to see the built-in ones. Omit if you give halflife.',
};

const _halflifeSchema = {
  'type': 'string',
  'description': 'Half-life for an isotope that is not built in, e.g. '
      '"6 h 30 min", "2.5 d", "PT45M". Use instead of isotope.',
};

const _calibrationTimeSchema = {
  'type': 'string',
  'description': 'ISO 8601 date-time when the activity was measured, e.g. '
      '"2026-12-06T08:00:00-10:00". Include a UTC offset to avoid time-zone '
      'mistakes.',
};

/// Every tool, in a stable order.
final List<ToolDefinition> tools = [
  ToolDefinition(
    'convert_activity',
    'Convert radioactivity units',
    'Convert an amount of radioactivity between units (curies, becquerels, '
        'dpm, ...). Note: cps/cpm are treated as dps/dpm, i.e. 100% counting '
        'efficiency.',
    {
      'type': 'object',
      'properties': {
        'activity': {'type': 'string', 'description': _activityDescription},
        'to_units': {
          'type': 'array',
          'items': {'type': 'string'},
          'description': 'Units to convert to. Defaults to '
              '${_defaultUnits.join(', ')}.',
        },
      },
      'required': ['activity'],
      'additionalProperties': false,
    },
    convertActivity,
  ),
  ToolDefinition(
    'get_halflife',
    'Look up a half-life',
    'Get the half-life of a built-in radioisotope (evaluated ENSDF data), in '
        'several units, with its decay constant and main decay mode.',
    {
      'type': 'object',
      'properties': {'isotope': _isotopeSchema},
      'required': ['isotope'],
      'additionalProperties': false,
    },
    getHalflife,
  ),
  ToolDefinition(
    'decay_activity',
    'Decay an activity forward or back in time',
    'Work out the activity of a radioactive source after (or before) some '
        'time, using A = A0 * 0.5^(t / T½). Give either elapsed, or both '
        'calibration_time and at_time.',
    {
      'type': 'object',
      'properties': {
        'isotope': _isotopeSchema,
        'halflife': _halflifeSchema,
        'activity': {
          'type': 'string',
          'description': 'Activity at calibration. $_activityDescription',
        },
        'elapsed': {
          'type': 'string',
          'description': 'Time after calibration, e.g. "3h", "90 min", '
              '"1h 30m", "2 days". Prefix with "-" for before calibration '
              '(decay back).',
        },
        'calibration_time': _calibrationTimeSchema,
        'at_time': {
          'type': 'string',
          'description': 'ISO 8601 date-time to find the activity at. '
              'Requires calibration_time.',
        },
        'output_unit': {
          'type': 'string',
          'description': 'Unit for the answer. Defaults to the input unit.',
        },
      },
      'required': ['activity'],
      'additionalProperties': false,
    },
    decayActivity,
  ),
  ToolDefinition(
    'time_to_activity',
    'Time until a source reaches an activity',
    'Work out how long a radioactive source takes to decay from one activity '
        'to another, using t = T½ * log2(A0 / A). A negative answer means the '
        'source had the target activity before calibration. Give '
        'calibration_time to also get the date-time it happens.',
    {
      'type': 'object',
      'properties': {
        'isotope': _isotopeSchema,
        'halflife': _halflifeSchema,
        'activity': {
          'type': 'string',
          'description': 'Activity at calibration. $_activityDescription',
        },
        'target_activity': {
          'type': 'string',
          'description': 'The activity to reach, e.g. "5 mCi".',
        },
        'calibration_time': _calibrationTimeSchema,
      },
      'required': ['activity', 'target_activity'],
      'additionalProperties': false,
    },
    timeToActivity,
  ),
  ToolDefinition(
    'list_isotopes',
    'List built-in isotopes',
    'List every isotope with a built-in half-life (symbol, name, half-life).',
    {'type': 'object', 'properties': {}, 'additionalProperties': false},
    listIsotopes,
  ),
];

/// Runs a tool by name. Throws [ToolError] for bad input.
Map<String, Object?> callTool(String name, Map<String, Object?> args) {
  final tool = tools.where((t) => t.name == name).firstOrNull;
  if (tool == null) {
    throw ToolError('Unknown tool "$name". Tools: '
        '${tools.map((t) => t.name).join(', ')}.');
  }
  try {
    return tool.run(args);
  } on ToolError {
    rethrow;
  } on FormatException catch (e) {
    throw ToolError(e.message);
  } on ArgumentError catch (e) {
    // Includes RangeError.
    throw ToolError('${e.message}');
  }
}

// --- tools ---------------------------------------------------------------

Map<String, Object?> convertActivity(Map<String, Object?> args) {
  final activity = _activity(args, 'activity');
  final units = args['to_units'] == null
      ? _defaultUnits
      : [for (final u in _list(args, 'to_units')) u.toString()];
  return {
    'input': _activityJson(activity),
    'conversions': [
      for (final u in units) _activityJson(activity.to(u)),
    ],
    if (_isCounts(activity))
      'note': 'Counts were treated as decays (100% counting efficiency).',
  };
}

Map<String, Object?> getHalflife(Map<String, Object?> args) {
  final nuclide = Radionuclide(_string(args, 'isotope'));
  return _nuclideJson(nuclide);
}

Map<String, Object?> decayActivity(Map<String, Object?> args) {
  final nuclide = _nuclide(args);
  final initial = _activity(args, 'activity');
  final output = args['output_unit'] == null
      ? initial.unit
      : ActivityUnit.parse(_string(args, 'output_unit'));

  double seconds;
  DateTime? calibration, at;
  if (args['elapsed'] != null) {
    if (args['at_time'] != null) {
      throw ToolError('Give either elapsed or at_time, not both.');
    }
    seconds = parseDurationSeconds(_string(args, 'elapsed'));
  } else if (args['at_time'] != null) {
    if (args['calibration_time'] == null) {
      throw ToolError('at_time needs calibration_time too.');
    }
    calibration = _time(args, 'calibration_time');
    at = _time(args, 'at_time');
    seconds = at.difference(calibration).inMicroseconds / 1e6;
  } else {
    throw ToolError('Give elapsed (e.g. "3h") or calibration_time and '
        'at_time.');
  }
  if (calibration == null && args['calibration_time'] != null) {
    calibration = _time(args, 'calibration_time');
    at = calibration.add(secondsToDuration(seconds));
  }

  final factor = nuclide.decayFactorAfterSeconds(seconds);
  final result = (initial * factor).to(output);
  final halflives = seconds / nuclide.halflifeInSeconds;
  return {
    'isotope': _nuclideSummary(nuclide),
    'initial_activity': _activityJson(initial),
    if (calibration != null) 'calibration_time': calibration.toIso8601String(),
    'elapsed': {
      'seconds': seconds,
      'display': formatSeconds(seconds),
      'halflives': halflives,
    },
    if (at != null) 'at_time': at.toIso8601String(),
    'decay_factor': factor,
    'activity': _activityJson(result),
    'also': [
      for (final u in ['MBq', 'mCi'])
        if (u != output.symbol) _activityJson(result.to(u)),
    ],
    'formula':
        'A = A0 × 0.5^(t / T½) = ${initial.format(significantFigures: 6)} × '
            '0.5^(${formatSeconds(seconds, significantFigures: 6)} / '
            '${nuclide.halflifeText}) = ${result.format(significantFigures: 6)}',
    if (seconds < 0)
      'note': 'Negative elapsed time: this is decay back to '
          'before calibration.',
  };
}

Map<String, Object?> timeToActivity(Map<String, Object?> args) {
  final nuclide = _nuclide(args);
  final initial = _activity(args, 'activity');
  final target = _activity(args, 'target_activity');
  if (!(initial.inBecquerel > 0) || !(target.inBecquerel > 0)) {
    throw ToolError('Both activities must be greater than zero.');
  }
  final ratio = initial.inBecquerel / target.inBecquerel;
  final seconds = nuclide.halflifeInSeconds * math.log(ratio) / math.ln2;
  final calibration =
      args['calibration_time'] == null ? null : _time(args, 'calibration_time');
  return {
    'isotope': _nuclideSummary(nuclide),
    'initial_activity': _activityJson(initial),
    'target_activity': _activityJson(target),
    'time': {
      'seconds': seconds,
      'hours': seconds / 3600,
      'days': seconds / 86400,
      'halflives': seconds / nuclide.halflifeInSeconds,
      'display': seconds.abs() < 9e12
          ? formatDuration(secondsToDuration(seconds))
          : formatSeconds(seconds),
    },
    if (calibration != null) ...{
      'calibration_time': calibration.toIso8601String(),
      'reached_at':
          calibration.add(secondsToDuration(seconds)).toIso8601String(),
    },
    'formula': 't = T½ × log2(A0 / A) = ${nuclide.halflifeText} × '
        'log2(${initial.format(significantFigures: 6)} / '
        '${target.format(significantFigures: 6)}) = '
        '${formatSeconds(seconds, significantFigures: 6)}',
    if (seconds < 0)
      'note': 'Negative: the target is higher than the starting activity, so '
          'the source had it before calibration.',
  };
}

Map<String, Object?> listIsotopes(Map<String, Object?> args) => {
      'count': Radionuclide.all.length,
      'isotopes': [
        for (final n in Radionuclide.all)
          {'symbol': n.symbol, 'name': n.name, 'halflife': n.halflifeText},
      ],
      'source': 'ENSDF via IAEA Nuclear Data Services',
    };

// --- helpers -------------------------------------------------------------

Map<String, Object?> _activityJson(Activity a) => {
      'value': a.value,
      'unit': a.unit.symbol,
      'display': a.format(),
    };

Map<String, Object?> _nuclideSummary(Radionuclide n) => {
      if (n.symbol != null) 'symbol': n.symbol,
      'halflife': n.halflifeText,
      'halflife_seconds': n.halflifeInSeconds,
      'source': n.source,
    };

Map<String, Object?> _nuclideJson(Radionuclide n) => {
      'symbol': n.symbol,
      'name': n.name,
      'halflife': n.halflifeText,
      'halflife_seconds': n.halflifeInSeconds,
      'halflife_hours': n.halflifeInHours,
      'halflife_days': n.halflifeInDays,
      'halflife_years': n.halflifeInYears,
      'decay_constant_per_second': n.decayConstant,
      'decay_mode': n.decayMode,
      'source': n.source,
    };

Radionuclide _nuclide(Map<String, Object?> args) {
  final isotope = args['isotope'];
  final halflife = args['halflife'];
  if (isotope != null && halflife != null) {
    throw ToolError('Give isotope or halflife, not both.');
  }
  if (isotope != null) return Radionuclide(_string(args, 'isotope'));
  if (halflife != null) {
    return Radionuclide.halflifeSeconds(
        parseDurationSeconds(_string(args, 'halflife')));
  }
  throw ToolError('Give isotope (e.g. "F-18") or halflife (e.g. "6 h").');
}

Activity _activity(Map<String, Object?> args, String key) =>
    Activity.parse(_string(args, key));

DateTime _time(Map<String, Object?> args, String key) {
  final text = _string(args, key);
  final time = DateTime.tryParse(text);
  if (time == null) {
    throw ToolError('$key "$text" is not an ISO 8601 date-time. Use e.g. '
        '"2026-12-06T08:00:00-10:00".');
  }
  return time;
}

String _string(Map<String, Object?> args, String key) {
  final value = args[key];
  if (value == null) throw ToolError('Missing "$key".');
  if (value is! String && value is! num) {
    throw ToolError('"$key" should be text, e.g. "12.4 mCi".');
  }
  return value.toString();
}

List<Object?> _list(Map<String, Object?> args, String key) {
  final value = args[key];
  if (value is List) return value;
  if (value is String) return value.split(',').map((s) => s.trim()).toList();
  throw ToolError('"$key" should be a list of units, e.g. ["MBq", "mCi"].');
}

bool _isCounts(Activity a) =>
    a.unit == ActivityUnit.countsPerSecond ||
    a.unit == ActivityUnit.countsPerMinute;
