import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:mealdraft/core/error/failure.dart';
import 'package:mealdraft/core/error/result.dart';
import 'package:mealdraft/core/network/server_events.dart';

typedef Json = Map<String, dynamic>;

/// Talks to our server and turns every problem into a [Failure].
///
/// It never tries again by itself: a repeated call could be paid twice, so
/// that is the user's choice.
class ApiClient {
  const new(
    this._http, {
    required this._baseUrl,
    required this._publicKey,
    required this._installId,
    this._timeout = const Duration(seconds: 30),
  });

  final http.Client _http;
  final String _baseUrl;

  /// Public by design. It names the project and gives no rights.
  final String _publicKey;
  final String _installId;
  final Duration _timeout;

  Future<Result<Json>> postJpeg(String path, Uint8List jpeg) => _read(
    () => _http.post(
      Uri.parse('$_baseUrl$path'),
      headers: _headers('image/jpeg'),
      body: jpeg,
    ),
  );

  Future<Result<Json>> postJson(String path, Json body) => _read(
    () => _http.post(
      Uri.parse('$_baseUrl$path'),
      headers: _headers('application/json'),
      body: jsonEncode(body),
    ),
  );

  Future<Result<Json>> getJson(String path) =>
      _read(() => _http.get(Uri.parse('$_baseUrl$path'), headers: _headers()));

  Future<Result<Json>> _read(Future<http.Response> Function() send) async {
    try {
      final response = await send().timeout(_timeout);
      if (response.statusCode == 204) return const Ok({});
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      if (body is! Json) return const Err(Unexpected());
      return response.statusCode == 200 ? Ok(body) : Err(_failureFrom(body));
    } on TimeoutException {
      return const Err(TimedOut());
    } on http.ClientException {
      return const Err(Offline());
    } on FormatException {
      // Not our JSON: for example an error page from the host.
      return const Err(ServiceDown());
    }
  }

  /// Sends [body] and gives the answer piece by piece. It ends with the
  /// stream or with one [Err].
  ///
  /// Cancelling the subscription closes the connection, and the server then
  /// stops the AI.
  Stream<Result<ServerEvent>> postForEvents(String path, Json body) {
    // Not async*: that would notice a cancel only at the next event.
    final stop = Completer<void>();
    late final StreamController<Result<ServerEvent>> events;
    void abort() {
      if (!stop.isCompleted) stop.complete();
    }

    Future<void> run() async {
      try {
        final request = http.AbortableRequest(
          'POST',
          Uri.parse('$_baseUrl$path'),
          abortTrigger: stop.future,
        );
        request.headers.addAll(_headers('application/json'));
        request.body = jsonEncode(body);
        final response = await _http.send(request).timeout(_timeout);
        // The limit is for each pause, not for the whole answer.
        final bytes = response.stream.timeout(_timeout);
        if (response.statusCode != 200) {
          final json = jsonDecode(await utf8.decodeStream(bytes));
          events.add(
            Err(json is Json ? _failureFrom(json) : const Unexpected()),
          );
          return;
        }
        await for (final event in readServerEvents(bytes)) {
          if (event.name == 'error') {
            events.add(Err(_failureFrom(event.data)));
            return;
          }
          events.add(Ok(event));
        }
      } on TimeoutException {
        events.add(const Err(TimedOut()));
      } on http.ClientException {
        // After a cancel nobody listens, so this reaches no one.
        events.add(const Err(Offline()));
      } on FormatException {
        events.add(const Err(ServiceDown()));
      } finally {
        abort();
        unawaited(events.close());
      }
    }

    events = StreamController(onListen: run, onCancel: abort);
    return events.stream;
  }

  Map<String, String> _headers([String? contentType]) => {
    'apikey': _publicKey,
    'x-install-id': _installId,
    'content-type': ?contentType,
  };

  static Failure _failureFrom(Json body) => switch (body) {
    {'code': 'limit_reached', 'resetsAt': final String time} => LimitReached(
      DateTime.parse(time),
    ),
    {'code': 'photo_rejected'} => const PhotoRejected(),
    {'code': 'ai_unavailable'} => const ServiceDown(),
    _ => const Unexpected(),
  };
}
