/// A Model Context Protocol (MCP) server for the subatomico tools.
///
/// It speaks JSON-RPC 2.0 over stdio, one message per line, so any MCP
/// client (Claude Code, Claude Desktop, IDE agents...) can call the
/// calculations in `agent.dart`. Start it with `subatomico mcp`.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'agent.dart';

const _supportedVersions = [
  '2025-11-25',
  '2025-06-18',
  '2025-03-26',
  '2024-11-05'
];
const serverVersion = '1.0.0';

const _instructions = '''
subatomico does radioactivity calculations with built-in, sourced half-lives.
Use get_halflife instead of recalling half-lives from memory, convert_activity
for unit conversions, decay_activity to decay forward or back in time, and
time_to_activity to find when a source reaches a given activity. Activities
are text like "12.4 mCi"; times are text like "3h" or ISO 8601 date-times.
Each result includes the formula and the half-life source; show them when
the answer matters (for example, a patient dose).''';

/// Serves MCP over [input]/[output] until [input] closes.
Future<void> serveMcp({Stream<List<int>>? input, IOSink? output}) async {
  final out = output ?? stdout;
  final lines =
      (input ?? stdin).transform(utf8.decoder).transform(const LineSplitter());
  await for (final line in lines) {
    if (line.trim().isEmpty) continue;
    final response = handleMcpMessage(line);
    if (response != null) {
      out.writeln(response);
      await out.flush();
    }
  }
}

/// Handles one JSON-RPC message and returns the JSON response line, or null
/// for notifications.
String? handleMcpMessage(String line) {
  Object? id;
  try {
    final decoded = jsonDecode(line);
    if (decoded is! Map<String, Object?>) {
      return _error(null, -32600, 'Expected a JSON-RPC object.');
    }
    id = decoded['id'];
    final method = decoded['method'];
    final params = decoded['params'] is Map<String, Object?>
        ? decoded['params'] as Map<String, Object?>
        : const <String, Object?>{};
    if (method is! String) {
      return id == null ? null : _error(id, -32600, 'Missing method.');
    }
    final isNotification = !decoded.containsKey('id');
    final result = _dispatch(method, params);
    if (isNotification) return null;
    if (result == null) return _error(id, -32601, 'Method not found: $method');
    return jsonEncode({'jsonrpc': '2.0', 'id': id, 'result': result});
  } on FormatException catch (e) {
    return _error(null, -32700, 'Parse error: ${e.message}');
  } on _RpcError catch (e) {
    return _error(id, e.code, e.message);
  }
}

Map<String, Object?>? _dispatch(String method, Map<String, Object?> params) {
  switch (method) {
    case 'initialize':
      final requested = params['protocolVersion'];
      return {
        'protocolVersion': _supportedVersions.contains(requested)
            ? requested
            : _supportedVersions.first,
        'capabilities': {
          'tools': {'listChanged': false},
        },
        'serverInfo': {
          'name': 'subatomico',
          'title': 'subatomico radioactivity calculator',
          'version': serverVersion,
        },
        'instructions': _instructions,
      };
    case 'ping':
      return {};
    case 'tools/list':
      return {
        'tools': [for (final t in tools) t.toJson()]
      };
    case 'tools/call':
      final name = params['name'];
      if (name is! String) throw _RpcError(-32602, 'tools/call needs a name.');
      if (!tools.any((t) => t.name == name)) {
        throw _RpcError(-32602, 'Unknown tool: $name');
      }
      final args = params['arguments'] is Map<String, Object?>
          ? params['arguments'] as Map<String, Object?>
          : <String, Object?>{};
      try {
        final result = callTool(name, args);
        return {
          'content': [
            {
              'type': 'text',
              'text': const JsonEncoder.withIndent('  ').convert(result)
            }
          ],
          'structuredContent': result,
          'isError': false,
        };
      } on ToolError catch (e) {
        return {
          'content': [
            {'type': 'text', 'text': e.message}
          ],
          'isError': true,
        };
      }
    default:
      // Notifications such as notifications/initialized need no reply.
      return method.startsWith('notifications/') ? {} : null;
  }
}

String _error(Object? id, int code, String message) => jsonEncode({
      'jsonrpc': '2.0',
      'id': id,
      'error': {'code': code, 'message': message},
    });

class _RpcError implements Exception {
  final int code;
  final String message;
  _RpcError(this.code, this.message);
}
