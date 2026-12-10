import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mealdraft/core/error/failure.dart';
import 'package:mealdraft/core/error/result.dart';
import 'package:mealdraft/core/report/answer_reporter.dart';
import 'package:mealdraft/features/journal/domain/meal.dart';
import 'package:mealdraft/features/meal_draft/domain/meal_analyzer.dart';
import 'package:mealdraft/features/meal_draft/domain/meal_photo.dart';
import 'package:mealdraft/features/meal_draft/presentation/cubit/draft_cubit.dart';
import 'package:mealdraft/features/meal_draft/presentation/cubit/draft_state.dart';

import '../../helpers/fakes.dart';

void main() {
  late FakePhotoSource photos;
  late FakeMealAnalyzer analyzer;
  late RecordingMealRepository meals;
  late FakeAnswerReporter reporter;

  DraftCubit build() {
    var id = 0;
    return DraftCubit(
      photos: photos,
      analyzer: analyzer,
      meals: meals,
      reporter: reporter,
      newId: () => 'id${id++}',
      now: () => DateTime(2026, 12, 10, 13),
    );
  }

  setUp(() {
    photos = FakePhotoSource();
    analyzer = FakeMealAnalyzer()
      ..answer = const Ok(MealFound(soup, isSample: false));
    meals = RecordingMealRepository();
    reporter = FakeAnswerReporter();
  });

  EditingDraft editing(DraftCubit cubit) => cubit.state as EditingDraft;

  blocTest<DraftCubit, DraftState>(
    'a photo becomes an editable draft',
    build: build,
    act: (cubit) => cubit.takePhoto(),
    expect: () => [
      isA<PreparingPhoto>(),
      isA<AnalyzingPhoto>(),
      isA<EditingDraft>()
          .having((s) => s.draft.name, 'name', 'Lentil soup')
          .having((s) => s.draft.type, 'type', MealType.lunch)
          .having((s) => s.draft.origin, 'origin', MealOrigin.ai)
          .having((s) => s.isSample, 'isSample', false)
          .having((s) => s.isChanged, 'isChanged', false),
    ],
  );

  blocTest<DraftCubit, DraftState>(
    'a saved answer is marked as a sample',
    build: build,
    setUp: () => analyzer.answer = const Ok(MealFound(soup, isSample: true)),
    act: (cubit) => cubit.useSample(SamplePhoto.curry),
    skip: 2,
    expect: () => [
      isA<EditingDraft>()
          .having((s) => s.isSample, 'isSample', true)
          .having((s) => s.draft.origin, 'origin', MealOrigin.sample),
    ],
  );

  blocTest<DraftCubit, DraftState>(
    'closing the camera returns to the choice without an error',
    build: build,
    setUp: () => photos.next = const Ok(null),
    act: (cubit) => cubit.takePhoto(),
    expect: () => [isA<PreparingPhoto>(), const ChoosingPhoto()],
  );

  blocTest<DraftCubit, DraftState>(
    'an unreadable photo is explained',
    build: build,
    setUp: () => photos.next = const Err(PhotoRejected()),
    act: (cubit) => cubit.chooseFromGallery(),
    skip: 1,
    expect: () => [
      isA<ChoosingPhoto>().having(
        (s) => s.problem,
        'problem',
        isA<PhotoRejected>(),
      ),
    ],
  );

  group('without a draft, the reason is kept', () {
    for (final (answer, reason) in <(Result<MealAnalysis>, StopReason)>[
      (const Ok(NotFood()), StopReason.notFood),
      (const Ok(PhotoUnclear()), StopReason.unclear),
      (const Err(ServiceDown()), StopReason.aiUnavailable),
      (const Err(Offline()), StopReason.offline),
      (const Err(TimedOut()), StopReason.timedOut),
      (Err(LimitReached(DateTime(2026))), StopReason.limitReached),
      (const Err(Unexpected()), StopReason.unexpected),
    ]) {
      test(reason.name, () async {
        analyzer.answer = answer;
        final cubit = build();
        await cubit.takePhoto();
        expect((cubit.state as AnalysisStopped).reason, reason);

        // Every stop must lead to a form.
        cubit.fillByHand();
        expect(editing(cubit).draft.origin, MealOrigin.manual);
        expect(
          editing(cubit).photo,
          reason == StopReason.notFood ? isNull : isNotNull,
        );
      });
    }
  });

  test('a photo refused by the server leads to another choice', () async {
    analyzer.answer = const Err(PhotoRejected());
    final cubit = build();
    await cubit.takePhoto();
    expect((cubit.state as ChoosingPhoto).problem, isA<PhotoRejected>());
  });

  test('retry sends the same photo again', () async {
    analyzer.answer = const Err(ServiceDown());
    final cubit = build();
    await cubit.takePhoto();
    final photo = (cubit.state as AnalysisStopped).photo;
    analyzer.answer = const Ok(MealFound(soup, isSample: false));
    await cubit.analyze(photo);
    expect(editing(cubit).photo, photo);
    expect(analyzer.calls, hasLength(2));
  });

  test('a late answer does not replace what the user is typing', () async {
    analyzer.answer = null;
    final cubit = build();
    unawaited(cubit.takePhoto());
    await pumpEventQueue();
    cubit
      ..fillByHand()
      ..rename('My own meal');

    analyzer.calls.single.complete(const Ok(MealFound(soup, isSample: false)));
    await pumpEventQueue();
    expect(editing(cubit).draft.name, 'My own meal');
  });

  test('leaving the page while the AI works is safe', () async {
    analyzer.answer = null;
    final cubit = build();
    unawaited(cubit.takePhoto());
    await pumpEventQueue();
    await cubit.close();
    analyzer.calls.single.complete(const Ok(NotFood()));
    await pumpEventQueue();
  });

  test('items can be edited, removed and restored in place', () async {
    final cubit = build();
    await cubit.takePhoto();
    final first = editing(cubit).draft.items.first;

    cubit.updateItem(first.edit(name: 'Red lentil soup'));
    expect(editing(cubit).draft.items.first.name, 'Red lentil soup');
    expect(editing(cubit).draft.items.first.doubt, isNull);
    expect(editing(cubit).isChanged, isTrue);

    cubit.removeItem(first.id);
    expect(editing(cubit).draft.items.single.name, 'Bread');

    cubit.restoreItem(0, first);
    expect(editing(cubit).draft.items.first, first);

    cubit.addItem();
    expect(editing(cubit).draft.items, hasLength(3));
  });

  test('a valid draft is saved with its photo', () async {
    final cubit = build();
    await cubit.takePhoto();
    await cubit.save();
    expect(cubit.state, isA<DraftSaved>());
    expect(meals.saved.single.name, 'Lentil soup');
    expect(meals.savedPhoto, onePixel);
  });

  test('an incomplete draft is not saved and shows its errors', () async {
    final cubit = build()..fillByHand();
    expect(editing(cubit).showErrors, isFalse);
    await cubit.save();
    expect(editing(cubit).showErrors, isTrue);
    expect(meals.saved, isEmpty);
  });

  test('a double tap saves once', () async {
    meals.gate = Completer();
    final cubit = build();
    await cubit.takePhoto();
    final both = [cubit.save(), cubit.save()];
    meals.gate!.complete();
    await Future.wait(both);
    expect(meals.saved, hasLength(1));
  });

  test('a failed save keeps the draft and can be repeated', () async {
    meals.fails = true;
    final cubit = build();
    await cubit.takePhoto();
    await cubit.save();
    expect(editing(cubit).saveFailed, isTrue);
    expect(editing(cubit).draft.name, 'Lentil soup');

    meals.fails = false;
    await cubit.save();
    expect(cubit.state, isA<DraftSaved>());
  });

  test('a report sends what the AI wrote, not what the user typed', () async {
    final cubit = build();
    addTearDown(cubit.close);
    await cubit.takePhoto();
    cubit.rename('My secret lunch');

    final result = await cubit.report(ReportReason.wrong);
    expect(result, isA<Ok<void>>());
    expect(reporter.sent.single, (
      kind: ReportedKind.photo,
      reason: ReportReason.wrong,
      answer:
          'Lentil soup\n'
          '- Soup, 1 bowl, 180–260 kcal (The bowl hides how deep it is.)\n'
          '- Bread, 1 slice, 80–110 kcal',
    ));
    expect(editing(cubit).isReported, isTrue);
    expect(editing(cubit).draft.name, 'My secret lunch');
  });

  test('a report that was not sent can be sent again', () async {
    reporter.failure = const Offline();
    final cubit = build();
    addTearDown(cubit.close);
    await cubit.takePhoto();
    expect(await cubit.report(ReportReason.other), isA<Err<void>>());
    expect(editing(cubit).isReported, isFalse);
  });

  test('samples and forms filled by hand have nothing to report', () async {
    final cubit = build();
    addTearDown(cubit.close);
    cubit.fillByHand();
    expect(editing(cubit).aiAnswer, isNull);

    analyzer.answer = const Ok(MealFound(soup, isSample: true));
    await cubit.takePhoto();
    expect(editing(cubit).aiAnswer, isNull);
    await cubit.report(ReportReason.wrong);
    expect(reporter.sent, isEmpty);
  });
}
