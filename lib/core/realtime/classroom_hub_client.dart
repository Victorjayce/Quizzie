import 'dart:async';

import 'package:signalr_netcore/signalr_client.dart';

import '../constants.dart';
import '../storage/token_store.dart';

class ClassroomHubClient {
  ClassroomHubClient(this._tokens);

  final TokenStore _tokens;
  HubConnection? _connection;
  final Set<String> _joined = {};
  final Map<String, void Function(List<Object?>?)> _handlers = {};
  Future<void>? _starting;
  Future<void> Function()? onReconnected;

  void on(String event, void Function(List<Object?>?) handler) {
    _handlers[event] = handler;
    _connection?.on(event, handler);
  }

  Future<void> connect() async {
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
      unawaited(_handleReconnect());
    });
    for (final entry in _handlers.entries) {
      connection.on(entry.key, entry.value);
    }
    await connection.start();
    for (final id in _joined.toList()) {
      await _join(id);
    }
  }

  Future<void> syncClassrooms(Iterable<String> classroomIds) async {
    final wanted = classroomIds.toSet();
    for (final id in _joined.difference(wanted).toList()) {
      if (_connection?.state == HubConnectionState.Connected) {
        await _connection!.invoke('LeaveClassroomGroup', args: [id]);
      }
      _joined.remove(id);
    }
    _joined.addAll(wanted);
    await connect();
    for (final id in wanted) { await _join(id); }
  }

  Future<void> _join(String id) async {
    final connection = _connection;
    if (connection?.state != HubConnectionState.Connected) return;
    await connection!.invoke('JoinClassroomGroup', args: [id]);
    await connection.invoke('JoinClassroomModeratorGroup', args: [id]);
    await connection.invoke('JoinClassroomStaffGroup', args: [id]);
  }

  Future<void> _rejoinAll() async {
    for (final id in _joined) { await _join(id); }
  }

  Future<void> _handleReconnect() async {
    try {
      await _rejoinAll();
      final callback = onReconnected;
      if (callback != null) await callback();
    } catch (_) {
      // Reconnect recovery is best-effort; SignalR remains connected.
    }
  }

  Future<void> dispose() async {
    _joined.clear();
    final connection = _connection;
    _connection = null;
    if (connection != null) await connection.stop();
  }

  Future<void> leaveClassroom(String classroomId) async {
    _joined.remove(classroomId);
    if (_connection?.state == HubConnectionState.Connected) {
      await _connection!.invoke('LeaveClassroomGroup', args: [classroomId]);
    }
  }
}
