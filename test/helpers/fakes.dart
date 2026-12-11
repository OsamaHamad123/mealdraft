import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:mealdraft/core/error/failure.dart';
import 'package:mealdraft/core/error/result.dart';
import 'package:mealdraft/core/report/answer_reporter.dart';
import 'package:mealdraft/features/about/domain/ai_usage.dart';
import 'package:mealdraft/features/journal/domain/calorie_range.dart';
import 'package:mealdraft/features/journal/domain/meal.dart';
import 'package:mealdraft/features/journal/domain/meal_repository.dart';
import 'package:mealdraft/features/meal_draft/domain/meal_analyzer.dart';
import 'package:mealdraft/features/meal_draft/domain/meal_photo.dart';

import 'in_memory_meal_repository.dart';

/// The smallest real picture: one pixel.
final Uint8List onePixel = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8Dwn4EIAAgy'
  'Av+Y2Gg/AAAAAElFTkSuQmCC',
);

const soup = SuggestedMeal(
  name: 'Lentil soup',
  items: [
    SuggestedItem(
      name: 'Soup',
      portion: '1 bowl',
      calories: CalorieRange(180, 260),
      doubt: 'The bowl hides how deep it is.',
    ),
    SuggestedItem(
      name: 'Bread',
      portion: '1 slice',
      calories: CalorieRange(80, 110),
    ),
  ],
);

/// Answers only when the test says so, so a test can look at the wait.
class FakeMealAnalyzer implements MealAnalyzer {
  final calls = <Completer<Result<MealAnalysis>>>[];
  Result<MealAnalysis>? answer;

  @override
  bool sendsPhotos = false;

  @override
  Future<Result<MealAnalysis>> analyze(MealPhoto photo) {
    final call = Completer<Result<MealAnalysis>>();
    calls.add(call);
    if (answer case final answer?) call.complete(answer);
    return call.future;
  }
}

class FakePhotoSource implements MealPhotoSource {
  Result<MealPhoto?> next = Ok(MealPhoto(onePixel));
  MealPhoto? lost;

  @override
  bool hasCamera = true;

  @override
  Future<Result<MealPhoto?>> takePhoto() async => next;

  @override
  Future<Result<MealPhoto?>> chooseFromGallery() async => next;

  @override
  Future<MealPhoto?> recoverLostPhoto() async => lost;

  @override
  Future<Result<MealPhoto>> openSample(SamplePhoto sample) async =>
      Ok(MealPhoto(onePixel, sample: sample));
}

/// Also remembers what was saved, and can be slow or fail.
class RecordingMealRepository extends InMemoryMealRepository {
  final saved = <Meal>[];
  Uint8List? savedPhoto;
  bool fails = false;

  /// When set, saving waits for it. Used to tap twice while saving.
  Completer<void>? gate;

  @override
  Future<Result<void>> save(Meal meal, {Uint8List? photo}) async {
    await gate?.future;
    if (fails) return const Err(Unexpected());
    saved.add(meal);
    savedPhoto = photo;
    return await super.save(meal, photo: photo);
  }

  @override
  Future<Result<DeletedMeal?>> delete(String id) async =>
      fails ? const Err(Unexpected()) : await super.delete(id);
}

class FakeAnswerReporter implements AnswerReporter {
  final sent = <({ReportedKind kind, ReportReason reason, String answer})>[];
  Failure? failure;

  @override
  bool isAvailable = true;

  @override
  Future<Result<void>> report({
    required ReportedKind kind,
    required ReportReason reason,
    required String answer,
  }) async {
    if (failure case final failure?) return Err(failure);
    sent.add((kind: kind, reason: reason, answer: answer));
    return const Ok(null);
  }
}

/// What the server says while its owner has switched off the live AI.
final aiOff = AiUsage(
  isAiOn: false,
  photosLeft: 5,
  chatsLeft: 15,
  resetsAt: DateTime(2026, 12, 11, 2),
);

class FakeUsage implements UsageRepository {
  Result<AiUsage?> answer = Ok(
    AiUsage(
      isAiOn: true,
      photosLeft: 5,
      chatsLeft: 15,
      resetsAt: DateTime(2026, 12, 11, 2),
    ),
  );
  int reads = 0;

  @override
  Future<Result<AiUsage?>> read() async {
    reads++;
    return answer;
  }
}
