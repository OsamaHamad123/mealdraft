import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mealdraft/core/error/failure.dart';
import 'package:mealdraft/core/error/result.dart';
import 'package:mealdraft/core/network/api_client.dart';
import 'package:mealdraft/features/chat/data/remote_meal_chat.dart';
import 'package:mealdraft/features/chat/data/sample_meal_chat.dart';
import 'package:mealdraft/features/chat/domain/chat_exchange.dart';
import 'package:mealdraft/features/chat/domain/journal_summary.dart';
import 'package:mealdraft/features/chat/domain/meal_chat.dart';
import 'package:mealdraft/features/chat/domain/suggested_question.dart';

import '../../helpers/meals.dart';

typedef Handler = Future<http.StreamedResponse> Function(http.BaseRequest);

void main() {
  final now = DateTime(2026, 12, 10, 12);
  final journal = JournalSummary([aMeal('Apple pie', at: now)], now: now);

  /// The same files that the server tests read.
  http.StreamedResponse contract(String name, [int status = 200]) =>
      http.StreamedResponse(
        Stream.value(File('contracts/$name').readAsBytesSync()),
        status,
      );

  RemoteMealChat chat(Handler handler) => RemoteMealChat(
    ApiClient(
      MockClient.streaming((request, body) => handler(request)),
      baseUrl: 'https://server.example/api',
      publicKey: 'public',
      installId: 'install',
      timeout: const Duration(milliseconds: 50),
    ),
  );

  ChatExchange exchange(int number, {String answer = 'Yes.'}) => ChatExchange(
    id: '$number',
    question: 'Question $number',
    answer: answer,
    status: AnswerStatus.done,
    askedAt: now,
  );

  /// The words, then the name of the failure if there was one.
  Future<List<Object>> read(MealChat chat, [String question = 'Why?']) => chat
      .ask(question, journal: journal)
      .map(
        (result) => switch (result) {
          Ok(value: final piece) => piece.text,
          Err(:final failure) => failure.runtimeType,
        },
      )
      .toList();

  test('reads the answer piece by piece', () async {
    expect(await read(chat((_) async => contract('chat_stream.txt'))), [
      'The lentil ',
      'soup, at 180–260 kcal.',
    ]);
  });

  test('sends the question, the meals and the last answers', () async {
    late http.Request sent;
    await chat((request) async {
          sent = request as http.Request;
          return contract('chat_stream.txt');
        })
        .ask(
          'And now?',
          journal: journal,
          history: [
            for (var i = 1; i <= 5; i++) exchange(i),
            exchange(6, answer: ''),
          ],
        )
        .drain<void>();

    expect(sent.url.toString(), 'https://server.example/api/v1/chat');
    expect(sent.headers['apikey'], 'public');
    expect(sent.headers['content-type'], startsWith('application/json'));
    final body = jsonDecode(sent.body) as Map<String, dynamic>;
    expect(body['question'], 'And now?');
    expect(body['journal'], contains('Apple pie'));
    final history = body['history'] as List;
    // The server refuses more than six messages, and empty ones.
    expect(history, hasLength(6));
    expect(history.first, {'role': 'user', 'text': 'Question 3'});
    expect(history.last, {'role': 'assistant', 'text': 'Yes.'});

    // Same shape as the example that the server tests use.
    final example = jsonDecode(
      File('contracts/chat_request.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    expect(body.keys, unorderedEquals(example.keys));
  });

  test('each problem has its own name', () async {
    expect(
      await read(chat((_) async => contract('error_limit_reached.json', 429))),
      [LimitReached],
    );
    expect(
      await read(chat((_) async => contract('error_ai_unavailable.json', 503))),
      [ServiceDown],
    );
    expect(await read(chat((_) async => throw http.ClientException('no'))), [
      Offline,
    ]);
    expect(await read(chat((_) => Completer<http.StreamedResponse>().future)), [
      TimedOut,
    ]);
    expect(
      await read(
        chat(
          (_) async =>
              http.StreamedResponse(Stream.value(utf8.encode('<html>')), 502),
        ),
      ),
      [ServiceDown],
    );
  });

  test('a break keeps the words that came before it', () async {
    expect(await read(chat((_) async => contract('chat_stream_broken.txt'))), [
      'The lentil ',
      ServiceDown,
    ]);
    const half = 'event: delta\ndata: {"text":"The "}\n\n';
    // The line ends without our "done".
    expect(
      await read(
        chat(
          (_) async =>
              http.StreamedResponse(Stream.value(utf8.encode(half)), 200),
        ),
      ),
      ['The ', ServiceDown],
    );
    // The line stays open, but nothing comes any more.
    final silent = StreamController<List<int>>()..add(utf8.encode(half));
    expect(
      await read(chat((_) async => http.StreamedResponse(silent.stream, 200))),
      ['The ', TimedOut],
    );
  });

  test('stopping closes the connection at once', () async {
    late Future<void> aborted;
    final bytes = StreamController<List<int>>()
      ..add(utf8.encode('event: delta\ndata: {"text":"The "}\n\n'));
    final first = Completer<void>();
    final answer = chat((request) async {
      aborted = (request as http.AbortableRequest).abortTrigger!;
      return http.StreamedResponse(bytes.stream, 200);
    }).ask('Why?', journal: journal).listen((_) => first.complete());

    await first.future;
    await answer.cancel();
    await aborted.timeout(const Duration(milliseconds: 10));
  });

  group('without the live AI', () {
    MealChat backup(Handler handler) =>
        SampleBackupChat(chat(handler), const SampleMealChat());
    final suggested = SuggestedQuestion.today.text;

    test('the app answers a suggested question and marks it', () async {
      final answer = await backup(
        (_) async => contract('error_limit_reached.json', 429),
      ).ask(suggested, journal: journal).toList();
      final piece = (answer.single as Ok<AnswerPiece>).value;
      expect(piece.isSample, isTrue);
      expect(piece.text, contains('Apple pie'));
    });

    test('a typed question keeps its honest error', () async {
      expect(
        await read(
          backup((_) async => contract('error_limit_reached.json', 429)),
        ),
        [LimitReached],
      );
      expect(await read(const SampleMealChat()), [ServiceDown]);
    });

    test('a live answer that breaks is not mixed with a sample', () async {
      expect(
        await read(
          backup((_) async => contract('chat_stream_broken.txt')),
          suggested,
        ),
        ['The lentil ', ServiceDown],
      );
    });
  });
}
