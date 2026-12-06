import 'dart:convert';

import 'package:subatomico/agent.dart';
import 'package:subatomico/mcp.dart';
import 'package:test/test.dart';

void main() {
  group('Agent tools', () {
    test('convert_activity', () {
      final r = callTool('convert_activity', {
        'activity': '10 mCi',
        'to_units': ['MBq', 'GBq']
      });
      final c = r['conversions'] as List;
      expect(c[0],
          {'value': closeTo(370, 1e-9), 'unit': 'MBq', 'display': '370 MBq'});
      expect((c[1] as Map)['display'], '0.37 GBq');
      expect(r.containsKey('note'), isFalse);
    });

    test('convert_activity notes counting efficiency', () {
      final r = callTool('convert_activity', {'activity': '600 cpm'});
      expect(r['note'], contains('efficiency'));
    });

    test('get_halflife', () {
      final r = callTool('get_halflife', {'isotope': 'tc99m'});
      expect(r['symbol'], 'Tc-99m');
      expect(r['halflife'], '6.0072 h');
      expect(r['halflife_hours'], closeTo(6.0072, 1e-9));
      expect(r['source'], contains('ENSDF'));
    });

    test('decay_activity with elapsed', () {
      final r = callTool('decay_activity',
          {'isotope': 'F-18', 'activity': '12.4 mCi', 'elapsed': '3h'});
      expect((r['activity'] as Map)['display'], '3.979 mCi');
      expect(r['decay_factor'], closeTo(0.32090, 1e-4));
      expect(r['formula'], contains('109.77 min'));
      expect(((r['also'] as List).first as Map)['unit'], 'MBq');
    });

    test('decay_activity with times and output unit', () {
      final r = callTool('decay_activity', {
        'isotope': 'Tc-99m',
        'activity': '740 MBq',
        'calibration_time': '2026-12-06T08:00:00Z',
        'at_time': '2026-12-06T14:00:24.27Z',
        'output_unit': 'mCi',
      });
      expect((r['activity'] as Map)['value'], closeTo(10, 0.01));
      expect((r['elapsed'] as Map)['halflives'], closeTo(1, 1e-3));
    });

    test('decay_activity back in time', () {
      final r = callTool('decay_activity',
          {'halflife': '6 h', 'activity': '10 mCi', 'elapsed': '-6h'});
      expect((r['activity'] as Map)['value'], closeTo(20, 1e-9));
      expect(r['note'], contains('back'));
    });

    test('time_to_activity', () {
      final r = callTool('time_to_activity', {
        'isotope': 'F-18',
        'activity': '12.4 mCi',
        'target_activity': '6.2 mCi',
        'calibration_time': '2026-12-06T08:00:00Z',
      });
      expect((r['time'] as Map)['seconds'], closeTo(6586.2, 1e-6));
      expect((r['time'] as Map)['halflives'], closeTo(1, 1e-12));
      expect(r['reached_at'], startsWith('2026-12-06T09:49:46'));
    });

    test('list_isotopes', () {
      final r = callTool('list_isotopes', {});
      expect(r['count'], 79);
    });

    test('errors explain how to fix them', () {
      expect(
          () => callTool(
              'decay_activity', {'activity': '1 mCi', 'elapsed': '1h'}),
          throwsA(isA<ToolError>()
              .having((e) => e.message, 'message', contains('isotope'))));
      expect(() => callTool('get_halflife', {'isotope': 'Zz-999'}),
          throwsA(isA<ToolError>()));
      expect(
          () => callTool('convert_activity', {'activity': '10 mbq'}),
          throwsA(isA<ToolError>()
              .having((e) => e.message, 'message', contains('ambiguous'))));
      expect(() => callTool('nope', {}), throwsA(isA<ToolError>()));
      expect(
          () => callTool('decay_activity', {
                'isotope': 'F-18',
                'activity': '1 mCi',
                'at_time': '2026-01-01'
              }),
          throwsA(isA<ToolError>()));
    });

    test('every result is JSON-encodable', () {
      for (final t in tools) {
        expect(jsonEncode(t.toJson()), isNotEmpty);
      }
      expect(
          jsonEncode(callTool('decay_activity',
              {'isotope': 'U-238', 'activity': '1 Ci', 'elapsed': '1000 y'})),
          isNotEmpty);
    });
  });

  group('MCP server', () {
    Map<String, Object?> send(Map<String, Object?> message) =>
        jsonDecode(handleMcpMessage(jsonEncode(message))!)
            as Map<String, Object?>;

    test('initialize', () {
      final r = send({
        'jsonrpc': '2.0',
        'id': 1,
        'method': 'initialize',
        'params': {
          'protocolVersion': '2025-06-18',
          'capabilities': {},
          'clientInfo': {'name': 'test', 'version': '0'},
        },
      });
      final result = r['result'] as Map;
      expect(result['protocolVersion'], '2025-06-18');
      expect((result['serverInfo'] as Map)['name'], 'subatomico');
      expect(result['capabilities'], contains('tools'));
    });

    test('unknown protocol version gets the latest', () {
      final r = send({
        'jsonrpc': '2.0',
        'id': 1,
        'method': 'initialize',
        'params': {'protocolVersion': '1999-01-01'},
      });
      expect((r['result'] as Map)['protocolVersion'], '2025-11-25');
    });

    test('notifications get no reply', () {
      expect(
          handleMcpMessage(jsonEncode(
              {'jsonrpc': '2.0', 'method': 'notifications/initialized'})),
          isNull);
    });

    test('tools/list', () {
      final r = send({'jsonrpc': '2.0', 'id': 2, 'method': 'tools/list'});
      final names = [
        for (final t in (r['result'] as Map)['tools'] as List)
          (t as Map)['name']
      ];
      expect(names, [
        'convert_activity',
        'get_halflife',
        'decay_activity',
        'time_to_activity',
        'list_isotopes'
      ]);
    });

    test('tools/call', () {
      final r = send({
        'jsonrpc': '2.0',
        'id': 3,
        'method': 'tools/call',
        'params': {
          'name': 'convert_activity',
          'arguments': {
            'activity': '1 mCi',
            'to_units': ['MBq']
          },
        },
      });
      final result = r['result'] as Map;
      expect(result['isError'], isFalse);
      final structured = result['structuredContent'] as Map;
      expect(((structured['conversions'] as List).first as Map)['display'],
          '37 MBq');
      expect(((result['content'] as List).first as Map)['text'],
          contains('37 MBq'));
    });

    test('tool errors are results, not protocol errors', () {
      final r = send({
        'jsonrpc': '2.0',
        'id': 4,
        'method': 'tools/call',
        'params': {
          'name': 'get_halflife',
          'arguments': {'isotope': 'iodine'}
        },
      });
      final result = r['result'] as Map;
      expect(result['isError'], isTrue);
      expect(((result['content'] as List).first as Map)['text'],
          contains('I-131'));
    });

    test('protocol errors', () {
      expect(
          (send({'jsonrpc': '2.0', 'id': 5, 'method': 'nope'})['error']
              as Map)['code'],
          -32601);
      expect(
          (send({
            'jsonrpc': '2.0',
            'id': 6,
            'method': 'tools/call',
            'params': {'name': 'nope'},
          })['error'] as Map)['code'],
          -32602);
      expect((jsonDecode(handleMcpMessage('not json')!) as Map)['error'],
          containsPair('code', -32700));
    });
  });
}
