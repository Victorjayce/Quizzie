import 'dart:async';

import 'package:signalr_netcore/signalr_client.dart';

import '../constants.dart';
import '../storage/token_store.dart';

class ClassroomHubClient {
  ClassroomHubClient(this._tokens);

  final TokenStore _tokens;
  HubConnection? _connection;
  final Set<String> _joined = {};
  final Map<String, List<void Function(List<Object?>?)>> _handlers = {};
  Future<void>? _starting;
  bool _disposed = false;
  Future<void> Function()? onReconnected;

  void on(String event, void Function(List<Object?>?) handler) {
    final existing = _handlers[event];
    if (existing != null) {
      existing.add(handler);
      return;
    }
    _handlers[event] = [handler];
    _connection?.on(event, (args) => _dispatch(event, args));
  }

  void off(String event, void Function(List<Object?>?) handler) {
    _handlers[event]?.remove(handler);
  }

  void _dispatch(String event, List<Object?>? args) {
    for (final handler in List.of(_handlers[event] ?? const [])) {
      handler(args);
    }
  }

  Future<void> connect() async {
    if (_disposed) return;
    if (_connection?.state == HubConnectionState.Connected) return;
    if (_starting != null) return _starting;
    _starting = _connect();
    try { await _starting; } finally { _starting = null; }
  }

  Future<void> _connect() async {
    final connection = HubConnectionBuilder()
        .withUrl('${AppConfig.apiBaseUrl}/hubs/classroom', options: HttpConnectionOptions(
          accessTokenFactory: () async => await _tokens.accessToken ?? '',
        ))
        .withAutomaticReconnect()
        .build();
    _connection = connection;
    connection.onreconnected(({connectionId}) {
      if (_disposed || !identical(_connection, connection)) return;
      unawaited(_handleReconnect());
    });
    for (final event in _handlers.keys) {
      connection.on(event, (args) => _dispatch(event, args));
    }
    await connection.start();
    if (_disposed || !identical(_connection, connection)) {
      try { await connection.stop(); } catch (_) {}
    }
  }

  Future<void> syncClassrooms(Iterable<String> classroomIds) async {
    if (_disposed) return;
    final wanted = classroomIds.toSet();
    for (final id in _joined.difference(wanted).toList()) {
      if (_disposed) return;
      if (_connection?.state == HubConnectionState.Connected) {
        await _connection!.invoke('LeaveClassroomGroup', args: [id]);
      }
      _joined.remove(id);
    }
    if (_disposed) return;
    _joined.addAll(wanted);
    // Keep the personal connection available for join-request decisions.
    await connect();
    for (final id in wanted) {
      if (_disposed || !_joined.contains(id)) return;
      await _join(id);
    }
  }

  Future<void> _join(String id) async {
    if (_disposed || !_joined.contains(id)) return;
    final connection = _connection;
    if (connection?.state != HubConnectionState.Connected) return;
    await connection!.invoke('JoinClassroomGroup', args: [id]);
  }

  Future<void> _rejoinAll() async {
    for (final id in _joined.toList()) {
      if (_disposed) return;
      await _join(id);
    }
  }

  Future<void> _handleReconnect() async {
    try {
      await _rejoinAll();
      if (_disposed) return;
      final callback = onReconnected;
      if (callback != null) await callback();
    } catch (_) {
      // Reconnect recovery is best-effort; SignalR remains connected.
    }
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _joined.clear();
    _handlers.clear();
    onReconnected = null;
    final connection = _connection;
    _connection = null;
    if (connection != null) {
      try { await connection.stop(); } catch (_) {}
    }
  }

  Future<void> leaveClassroom(String classroomId) async {
    _joined.remove(classroomId);
    if (_connection?.state == HubConnectionState.Connected) {
      await _connection!.invoke('LeaveClassroomGroup', args: [classroomId]);
    }
  }
}
