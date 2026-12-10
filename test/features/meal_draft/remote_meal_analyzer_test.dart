import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mealdraft/core/error/failure.dart';
import 'package:mealdraft/core/error/result.dart';
import 'package:mealdraft/core/network/api_client.dart';
import 'package:mealdraft/features/journal/domain/calorie_range.dart';
import 'package:mealdraft/features/meal_draft/data/remote_meal_analyzer.dart';
import 'package:mealdraft/features/meal_draft/data/sample_backup_analyzer.dart';
import 'package:mealdraft/features/meal_draft/data/sample_meal_analyzer.dart';
import 'package:mealdraft/features/meal_draft/domain/meal_analyzer.dart';
import 'package:mealdraft/features/meal_draft/domain/meal_photo.dart';

import '../../helpers/fakes.dart';

void main() {
  final photo = MealPhoto(onePixel);

  /// The same files that the server tests read.
  http.Response contract(String name, int status) => http.Response.bytes(
    File('contracts/$name.json').readAsBytesSync(),
    status,
  );

  RemoteMealAnalyzer analyzer(MockClientHandler handler) => RemoteMealAnalyzer(
    ApiClient(
      MockClient(handler),
      baseUrl: 'https://server.example/api',
      publicKey: 'public',
      installId: 'install',
      timeout: const Duration(milliseconds: 50),
    ),
  );

  Future<Failure> failureOf(MockClientHandler handler) async =>
      (await analyzer(handler).analyze(photo) as Err).failure;

  test('sends the photo with the key and the install id', () async {
    late http.Request sent;
    await analyzer((request) async {
      sent = request;
      return contract('analyze_meal', 200);
    }).analyze(photo);
    expect(sent.method, 'POST');
    expect(sent.url.toString(), 'https://server.example/api/v1/analyze');
    expect(sent.headers['apikey'], 'public');
    expect(sent.headers['x-install-id'], 'install');
    expect(sent.bodyBytes, onePixel);
  });

  test('reads a meal', () async {
    final result = await analyzer((_) async => contract('analyze_meal', 200))
        .analyze(photo);
    final found = (result as Ok<MealAnalysis>).value as MealFound;
    expect(found.isSample, isFalse);
    expect(found.meal.name, 'Cheese toast');
    expect(found.meal.items, const [
      SuggestedItem(
        name: 'Toast',
        portion: '1 slice',
        calories: CalorieRange(80, 120),
      ),
      SuggestedItem(
        name: 'Melted cheese',
        portion: 'about 30 g',
        calories: CalorieRange(90, 150),
        doubt: 'The cheese may hide butter.',
      ),
    ]);
  });

  test('reads the two honest "no" answers', () async {
    Future<MealAnalysis> read(String name) async => (await analyzer(
      (_) async => contract(name, 200),
    ).analyze(photo) as Ok<MealAnalysis>).value;
    expect(await read('analyze_not_food'), isA<NotFood>());
    expect(await read('analyze_unclear'), isA<PhotoUnclear>());
  });

  group('each problem becomes the right failure', () {
    test('limit, with the time of new uses', () async {
      final failure = await failureOf(
        (_) async => contract('error_limit_reached', 429),
      );
      expect((failure as LimitReached).resetsAt, DateTime.utc(2026, 12, 11));
    });

    test('AI not available', () async {
      expect(
        await failureOf((_) async => contract('error_ai_unavailable', 503)),
        isA<ServiceDown>(),
      );
    });

    test('photo refused', () async {
      expect(
        await failureOf((_) async => contract('error_photo_rejected', 422)),
        isA<PhotoRejected>(),
      );
    });

    test('no connection', () async {
      expect(
        await failureOf((_) => throw http.ClientException('no route')),
        isA<Offline>(),
      );
    });

    test('no answer in time', () async {
      expect(
        await failureOf((_) => Completer<http.Response>().future),
        isA<TimedOut>(),
      );
    });

    test("the host's own error page", () async {
      expect(
        await failureOf((_) async => http.Response('<h1>502</h1>', 502)),
        isA<ServiceDown>(),
      );
    });

    test('an answer in another format', () async {
      for (final body in [
        '[]',
        '{}',
        '{"result":"meal"}',
        '{"result":"meal","meal":{"name":"x","items":[{"name":"y"}]}}',
      ]) {
        expect(
          await failureOf((_) async => http.Response(body, 200)),
          isA<Unexpected>(),
          reason: body,
        );
      }
    });
  });

  group('when the live AI fails', () {
    final withBackup = SampleBackupAnalyzer(
      analyzer((_) async => contract('error_limit_reached', 429)),
      const SampleMealAnalyzer(delay: Duration.zero),
    );

    test('our own photo shows its saved answer, marked as a sample', () async {
      final result = await withBackup.analyze(
        MealPhoto(onePixel, sample: SamplePhoto.curry),
      );
      final found = (result as Ok<MealAnalysis>).value as MealFound;
      expect(found.isSample, isTrue);
    });

    test("the user's photo never gets a made-up answer", () async {
      final result = await withBackup.analyze(photo);
      expect((result as Err).failure, isA<LimitReached>());
    });
  });

  test('the shared examples are valid JSON', () {
    for (final file in Directory('contracts').listSync().whereType<File>()) {
      if (!file.path.endsWith('.json')) continue;
      expect(jsonDecode(file.readAsStringSync()), isA<Json>());
    }
  });
}
