import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mealdraft/core/error/failure.dart';
import 'package:mealdraft/core/error/result.dart';
import 'package:mealdraft/core/network/api_client.dart';
import 'package:mealdraft/core/report/answer_reporter.dart';
import 'package:mealdraft/core/report/remote_answer_reporter.dart';

void main() {
  Future<Result<void>> send(String answer, MockClientHandler handler) =>
      RemoteAnswerReporter(
        ApiClient(
          MockClient(handler),
          baseUrl: 'https://server.example/api',
          publicKey: 'public',
          installId: 'install',
        ),
      ).report(
        kind: ReportedKind.chat,
        reason: ReportReason.wrong,
        answer: answer,
      );

  test('sends the agreed format', () async {
    late http.Request sent;
    final result = await send('The lentil soup, at 180–260 kcal.', (
      request,
    ) async {
      sent = request;
      return http.Response('', 204);
    });
    expect(result, isA<Ok<void>>());
    expect(sent.url.path, '/api/v1/report');
    expect(
      jsonDecode(sent.body),
      jsonDecode(File('contracts/report_request.json').readAsStringSync()),
    );
  });

  test('a very long answer is cut to what the server accepts', () async {
    late Map<String, dynamic> sent;
    await send('a' * 5000, (request) async {
      sent = jsonDecode(request.body) as Map<String, dynamic>;
      return http.Response('', 204);
    });
    expect(sent['answer'], 'a' * 4000);
  });

  test('a full limit is a failure', () async {
    final result = await send(
      'x',
      (_) async => http.Response(
        File('contracts/error_limit_reached.json').readAsStringSync(),
        429,
      ),
    );
    expect((result as Err).failure, isA<LimitReached>());
  });
}
