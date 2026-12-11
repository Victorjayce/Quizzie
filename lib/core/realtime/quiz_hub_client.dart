import 'dart:async';

import 'package:signalr_netcore/signalr_client.dart';

import '../constants.dart';
import '../storage/token_store.dart';

class QuizHubClient {
  QuizHubClient(this._tokens);
  final TokenStore _tokens;
  HubConnection? _connection;
  String? _joinedQuiz;
  final Map<String, void Function(List<Object?>?)> _handlers = {};
  Future<void>? _starting;

  void on(String event, void Function(List<Object?>?) handler) {
    _handlers[event] = handler;
    _connection?.on(event, handler);
  }

  Future<void> connect() async {
    if (_connection?.state == HubConnectionState.Connected) return;
    if (_starting != null) return _starting;
    _starting = _connect();
    try {
      await _starting;
    } finally {
      _starting = null;
    }
  }

  Future<void> _connect() async {
    final c = HubConnectionBuilder()
        .withUrl(
          '${AppConfig.apiBaseUrl}/hubs/quiz',
          options: HttpConnectionOptions(
            accessTokenFactory: () async => await _tokens.accessToken ?? '',
          ),
        )
        .withAutomaticReconnect()
        .build();
    _connection = c;
    c.onreconnected(({connectionId}) {
      final id = _joinedQuiz;
      if (id != null) unawaited(c.invoke('JoinQuiz', args: [id, true]));
    });
    for (final e in _handlers.entries) {
      c.on(e.key, e.value);
    }
    await c.start();
  }

  Future<void> join(String quizId, {bool isRejoin = false}) async {
    _joinedQuiz = quizId;
    await connect();
    await _connection!.invoke('JoinQuiz', args: [quizId, isRejoin]);
  }

  /// Leaves the current quiz, clears all handlers, and stops the connection.
  /// The next `join()` will build a fresh connection from scratch.
  Future<void> leave() async {
    final id = _joinedQuiz;
    _joinedQuiz = null;
    _handlers.clear();
    if (id != null && _connection?.state == HubConnectionState.Connected) {
      try {
        await _connection!.invoke('LeaveQuiz', args: [id]);
      } catch (_) {}
    }
    final c = _connection;
    _connection = null;
    if (c != null) {
      try {
        await c.stop();
      } catch (_) {}
    }
  }

  Future<void> dispose() async {
    _joinedQuiz = null;
    _handlers.clear();
    final c = _connection;
    _connection = null;
    if (c != null) {
      try {
        await c.stop();
      } catch (_) {}
    }
  }
}
