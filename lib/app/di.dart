import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mealdraft/core/image/photo_processor.dart';
import 'package:mealdraft/core/theme/theme_cubit.dart';
import 'package:mealdraft/core/theme/theme_mode_store.dart';
import 'package:mealdraft/features/journal/data/in_memory_meal_repository.dart';
import 'package:mealdraft/features/journal/domain/meal_repository.dart';
import 'package:mealdraft/features/journal/presentation/cubit/today_cubit.dart';
import 'package:mealdraft/features/meal_draft/data/device_meal_photo_source.dart';
import 'package:mealdraft/features/meal_draft/data/sample_meal_analyzer.dart';
import 'package:mealdraft/features/meal_draft/domain/meal_analyzer.dart';
import 'package:mealdraft/features/meal_draft/domain/meal_photo.dart';
import 'package:mealdraft/features/meal_draft/presentation/cubit/draft_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

final GetIt getIt = GetIt.instance;

Future<void> configureDependencies() async {
  final preferences = await SharedPreferencesWithCache.create(
    cacheOptions: const SharedPreferencesWithCacheOptions(
      allowList: {PreferencesThemeModeStore.key},
    ),
  );

  getIt
    ..registerSingleton<ThemeModeStore>(PreferencesThemeModeStore(preferences))
    ..registerLazySingleton<MealRepository>(InMemoryMealRepository.new)
    ..registerLazySingleton<MealAnalyzer>(SampleMealAnalyzer.new)
    ..registerLazySingleton<MealPhotoSource>(
      () => DeviceMealPhotoSource(
        ImagePicker(),
        const PhotoProcessor(),
        rootBundle,
      ),
    );
  registerCubits();
}

/// Separate, so tests use the real cubits with fake repositories.
void registerCubits() {
  getIt
    ..registerLazySingleton(() => ThemeCubit(getIt()))
    ..registerFactory(() => TodayCubit(getIt()))
    ..registerFactory(
      () => DraftCubit(
        photos: getIt(),
        analyzer: getIt(),
        meals: getIt(),
        newId: const Uuid().v4,
      ),
    );
}
