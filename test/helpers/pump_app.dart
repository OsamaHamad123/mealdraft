import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mealdraft/app/app.dart';
import 'package:mealdraft/app/di.dart';
import 'package:mealdraft/app/router.dart';
import 'package:mealdraft/core/report/answer_reporter.dart';
import 'package:mealdraft/core/theme/theme_mode_store.dart';
import 'package:mealdraft/features/about/domain/ai_usage.dart';
import 'package:mealdraft/features/chat/domain/chat_repository.dart';
import 'package:mealdraft/features/chat/domain/meal_chat.dart';
import 'package:mealdraft/features/journal/domain/meal_repository.dart';
import 'package:mealdraft/features/meal_draft/domain/meal_analyzer.dart';
import 'package:mealdraft/features/meal_draft/domain/meal_photo.dart';

import 'chat_fakes.dart';
import 'fakes.dart';
import 'in_memory_meal_repository.dart';

const phone = Size(375, 812);
const smallPhone = Size(320, 568);
const tablet = Size(800, 1100);
const desktop = Size(1440, 900);

class FakeThemeModeStore implements ThemeModeStore {
  new([this.saved = ThemeMode.light]);

  ThemeMode saved;

  @override
  ThemeMode read() => saved;

  @override
  Future<void> write(ThemeMode mode) async => saved = mode;
}

extension PumpApp on WidgetTester {
  Future<FakeThemeModeStore> pumpMealdraft({
    Size size = phone,
    ThemeMode themeMode = ThemeMode.light,
    double textScale = 1,
    String location = AppRoutes.today,
    FakeMealAnalyzer? analyzer,
    FakePhotoSource? photos,
    MealRepository? meals,
    MealChat? chat,
    ChatRepository? savedChat,
    FakeAnswerReporter? reporter,
    FakeUsage? usage,
  }) async {
    view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(view.reset);
    addTearDown(platformDispatcher.clearAllTestValues);

    // A second start in the same test must not keep the first app.
    await pumpWidget(const SizedBox());
    await getIt.reset();
    final store = FakeThemeModeStore(themeMode);
    getIt
      ..registerSingleton<ThemeModeStore>(store)
      ..registerSingleton<MealRepository>(meals ?? InMemoryMealRepository())
      ..registerSingleton<MealChat>(chat ?? FakeMealChat())
      ..registerSingleton<ChatRepository>(savedChat ?? InMemoryChatRepository())
      ..registerSingleton<AnswerReporter>(reporter ?? FakeAnswerReporter())
      ..registerSingleton<UsageRepository>(usage ?? FakeUsage())
      ..registerSingleton<MealAnalyzer>(analyzer ?? FakeMealAnalyzer())
      ..registerSingleton<MealPhotoSource>(photos ?? FakePhotoSource());
    registerCubits();

    await pumpWidget(MealdraftApp(initialLocation: location));
    await pumpAndSettle();
    return store;
  }
}
