import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mealdraft/app/router.dart';
import 'package:mealdraft/core/error/failure.dart';
import 'package:mealdraft/core/error/result.dart';
import 'package:mealdraft/core/network/api_client.dart';
import 'package:mealdraft/features/about/data/remote_usage_repository.dart';
import 'package:mealdraft/features/about/domain/ai_usage.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

void main() {
  Future<Result<AiUsage?>> read(String body) => RemoteUsageRepository(
    ApiClient(
      MockClient((_) async => http.Response(body, 200)),
      baseUrl: 'https://server.example/api',
      publicKey: 'public',
      installId: 'install',
    ),
  ).read();

  test('reads the agreed format', () async {
    final result = await read(File('contracts/status.json').readAsStringSync());
    expect(
      (result as Ok<AiUsage?>).value,
      AiUsage(
        isAiOn: true,
        photosLeft: 5,
        chatsLeft: 15,
        resetsAt: DateTime.utc(2026, 12, 11),
      ),
    );
  });

  test('another format is a failure, not a wrong number', () async {
    expect(await read('{"ai": true}'), isA<Err<AiUsage?>>());
  });

  final states = <String, (Result<AiUsage?>, String)>{
    'known': (FakeUsage().answer, 'New ones come at 2:00 AM'),
    'switched off': (
      Ok(
        AiUsage(
          isAiOn: false,
          photosLeft: 0,
          chatsLeft: 0,
          resetsAt: DateTime(2026),
        ),
      ),
      'The live AI is switched off now',
    ),
    'without a server': (const Ok(null), 'no live AI'),
    'failed': (const Err(Offline()), 'We cannot reach the server to count'),
  };
  for (final MapEntry(key: name, value: (answer, words)) in states.entries) {
    testWidgets('uses left, $name', (tester) async {
      final usage = FakeUsage()..answer = answer;
      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        await tester.pumpMealdraft(
          usage: usage,
          location: AppRoutes.about,
          themeMode: mode,
          size: const Size(420, 2000),
        );
        expect(find.textContaining(words), findsOneWidget);
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      }
      await tester.pumpMealdraft(
        usage: usage,
        location: AppRoutes.about,
        size: smallPhone,
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the numbers are read again on each visit', (tester) async {
    final usage = FakeUsage();
    await tester.pumpMealdraft(usage: usage);
    expect(usage.reads, 0);

    await tester.tap(find.text('About'));
    await tester.pumpAndSettle();
    expect(usage.reads, 1);

    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    expect(usage.reads, 1);
    usage.answer = const Err(Offline());
    await tester.tap(find.text('About'));
    await tester.pumpAndSettle();
    expect(usage.reads, 2);

    usage.answer = FakeUsage().answer;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.textContaining('15 questions'), findsOneWidget);
  });
}
