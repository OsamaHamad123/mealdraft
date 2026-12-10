import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:mealdraft/core/error/failure.dart';
import 'package:mealdraft/core/error/result.dart';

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

  Future<Result<Json>> postJpeg(String path, Uint8List jpeg) async {
    try {
      final response = await _http
          .post(
            Uri.parse('$_baseUrl$path'),
            headers: {
              'apikey': _publicKey,
              'x-install-id': _installId,
              'content-type': 'image/jpeg',
            },
            body: jpeg,
          )
          .timeout(_timeout);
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

  static Failure _failureFrom(Json body) => switch (body) {
    {'code': 'limit_reached', 'resetsAt': final String time} => LimitReached(
      DateTime.parse(time),
    ),
    {'code': 'photo_rejected'} => const PhotoRejected(),
    {'code': 'ai_unavailable'} => const ServiceDown(),
    _ => const Unexpected(),
  };
}
