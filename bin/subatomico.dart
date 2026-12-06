import 'dart:convert';
import 'dart:io';

import 'package:subatomico/agent.dart';
import 'package:subatomico/mcp.dart';

const usage = '''
subatomico — radioactivity calculations

Usage:
  subatomico convert <activity> [unit ...]          12.4mCi MBq GBq
  subatomico halflife <isotope>                     Tc-99m
  subatomico decay <isotope> <activity> <elapsed>   F-18 "12.4 mCi" 3h
  subatomico decay <isotope> <activity> --from <ISO time> --at <ISO time>
  subatomico time <isotope> <activity> <target> [--from <ISO time>]
  subatomico list
  subatomico mcp                                    run the MCP server (stdio)
  subatomico tools                                  print tool schemas (JSON)
  subatomico call <tool> '<json arguments>'         run any tool, JSON out

Options:
  --json            print JSON instead of text
  --halflife <T½>   use a custom half-life (e.g. "6 h") instead of <isotope>
  --to <unit>       output unit for decay

Activities: "12.4 mCi", 370MBq, "2.5e6 dpm". Elapsed: 3h, "1h 30m", -2d, PT90M.''';

void main(List<String> argv) async {
  final options = <String, String>{};
  final positional = <String>[];
  var json = false;
  var endOfOptions = false;
  for (var i = 0; i < argv.length; i++) {
    final a = argv[i];
    if (endOfOptions) {
      positional.add(a);
    } else if (a == '--') {
      endOfOptions = true;
    } else if (a == '--json') {
      json = true;
    } else if (a == '-h' || a == '--help') {
      positional.insert(0, 'help');
    } else if (a.startsWith('--') && a.length > 2) {
      final eq = a.indexOf('=');
      if (eq > 0) {
        options[a.substring(2, eq)] = a.substring(eq + 1);
      } else if (i + 1 < argv.length) {
        options[a.substring(2)] = argv[++i];
      } else {
        _fail('Option $a needs a value.');
      }
    } else {
      positional.add(a);
    }
  }

  if (positional.isEmpty || positional.first == 'help') {
    stdout.writeln(usage);
    return;
  }

  final command = positional.removeAt(0);
  final rest = positional;

  try {
    switch (command) {
      case 'mcp':
        await serveMcp();
        return;
      case 'tools':
        _printJson([for (final t in tools) t.toJson()]);
        return;
      case 'call':
        _need(rest, 1, 'call <tool> \'{"arg": "value"}\'');
        final args =
            rest.length > 1 ? jsonDecode(rest[1]) : <String, Object?>{};
        if (args is! Map<String, Object?>) {
          _fail('Arguments must be a JSON object.');
        }
        _printJson(callTool(rest[0], args));
        return;
      case 'convert':
        _need(rest, 1, 'convert <activity> [unit ...]');
        final result = callTool('convert_activity', {
          'activity': rest[0],
          if (rest.length > 1) 'to_units': rest.sublist(1),
        });
        if (json) return _printJson(result);
        for (final c in result['conversions'] as List) {
          stdout.writeln((c as Map)['display']);
        }
        if (result['note'] != null) stdout.writeln('(${result['note']})');
        return;
      case 'halflife':
        _need(rest, 1, 'halflife <isotope>');
        final r = callTool('get_halflife', {'isotope': rest.join(' ')});
        if (json) return _printJson(r);
        stdout.writeln('${r['symbol']} (${r['name']}): T½ = ${r['halflife']}');
        stdout
            .writeln('Decay mode: ${r['decay_mode']}. Source: ${r['source']}.');
        return;
      case 'decay':
        final args = _nuclideArgs(rest, options);
        _need(rest, 1, 'decay <isotope> <activity> <elapsed>');
        final r = callTool('decay_activity', {
          ...args,
          'activity': rest[0],
          if (rest.length > 1) 'elapsed': rest[1],
          if (options['from'] != null) 'calibration_time': options['from'],
          if (options['at'] != null) 'at_time': options['at'],
          if (options['to'] != null) 'output_unit': options['to'],
        });
        if (json) return _printJson(r);
        stdout.writeln((r['activity'] as Map)['display']);
        stdout.writeln(r['formula']);
        if (r['at_time'] != null) stdout.writeln('At ${r['at_time']}');
        return;
      case 'time':
        final args = _nuclideArgs(rest, options);
        _need(rest, 2, 'time <isotope> <activity> <target>');
        final r = callTool('time_to_activity', {
          ...args,
          'activity': rest[0],
          'target_activity': rest[1],
          if (options['from'] != null) 'calibration_time': options['from'],
        });
        if (json) return _printJson(r);
        stdout.writeln((r['time'] as Map)['display']);
        stdout.writeln(r['formula']);
        if (r['reached_at'] != null) {
          stdout.writeln('Reached at ${r['reached_at']}');
        }
        if (r['note'] != null) stdout.writeln('(${r['note']})');
        return;
      case 'list':
        final r = callTool('list_isotopes', {});
        if (json) return _printJson(r);
        for (final n in r['isotopes'] as List) {
          final m = n as Map;
          stdout.writeln('${(m['symbol'] as String).padRight(8)} '
              '${(m['name'] as String).padRight(18)} ${m['halflife']}');
        }
        return;
      default:
        _fail('Unknown command "$command".\n\n$usage');
    }
  } on ToolError catch (e) {
    _fail(e.message, json: json);
  } on FormatException catch (e) {
    _fail(e.message, json: json);
  }
}

/// Takes the isotope off the front of [rest], unless --halflife was given.
Map<String, Object?> _nuclideArgs(
    List<String> rest, Map<String, String> options) {
  if (options['halflife'] != null) return {'halflife': options['halflife']};
  _need(rest, 1, '<isotope> or --halflife');
  return {'isotope': rest.removeAt(0)};
}

void _need(List<String> rest, int count, String form) {
  if (rest.length < count) _fail('Usage: subatomico $form');
}

void _printJson(Object? value) =>
    stdout.writeln(const JsonEncoder.withIndent('  ').convert(value));

Never _fail(String message, {bool json = false}) {
  if (json) {
    stdout.writeln(jsonEncode({'error': message}));
  } else {
    stderr.writeln(message);
  }
  exit(1);
}
