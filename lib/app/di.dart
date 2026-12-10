import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:mealdraft/core/database/app_database.dart';
import 'package:mealdraft/core/image/photo_processor.dart';
import 'package:mealdraft/core/network/api_client.dart';
import 'package:mealdraft/core/network/api_config.dart';
import 'package:mealdraft/core/network/install_id.dart';
import 'package:mealdraft/core/theme/theme_cubit.dart';
import 'package:mealdraft/core/theme/theme_mode_store.dart';
import 'package:mealdraft/features/journal/data/drift_meal_repository.dart';
import 'package:mealdraft/features/journal/domain/meal_repository.dart';
import 'package:mealdraft/features/journal/presentation/cubit/history_cubit.dart';
import 'package:mealdraft/features/journal/presentation/cubit/today_cubit.dart';
import 'package:mealdraft/features/meal_draft/data/device_meal_photo_source.dart';
import 'package:mealdraft/features/meal_draft/data/remote_meal_analyzer.dart';
import 'package:mealdraft/features/meal_draft/data/sample_backup_analyzer.dart';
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
      allowList: {PreferencesThemeModeStore.key, InstallId.key},
    ),
  );

  getIt
    ..registerSingleton<ThemeModeStore>(PreferencesThemeModeStore(preferences))
    ..registerLazySingleton(AppDatabase.open)
    ..registerLazySingleton<MealRepository>(() => DriftMealRepository(getIt()))
    ..registerLazySingleton(() => _mealAnalyzer(preferences))
    ..registerLazySingleton<MealPhotoSource>(
      () => DeviceMealPhotoSource(
        ImagePicker(),
        const PhotoProcessor(),
        rootBundle,
      ),
    );
  registerCubits();
}

MealAnalyzer _mealAnalyzer(SharedPreferencesWithCache preferences) {
  if (!ApiConfig.isSet) return const SampleMealAnalyzer();
  return SampleBackupAnalyzer(
    RemoteMealAnalyzer(
      ApiClient(
        http.Client(),
        baseUrl: ApiConfig.url,
        publicKey: ApiConfig.publicKey,
        installId: InstallId.readOrCreate(preferences),
      ),
    ),
    // The user already waited for the server.
    const SampleMealAnalyzer(delay: Duration.zero),
  );
}

/// Separate, so tests use the real cubits with fake repositories.
void registerCubits() {
  getIt
    ..registerLazySingleton(() => ThemeCubit(getIt()))
    ..registerFactory(() => TodayCubit(getIt()))
    ..registerFactory(() => HistoryCubit(getIt()))
    ..registerFactory(
      () => DraftCubit(
        photos: getIt(),
        analyzer: getIt(),
        meals: getIt(),
        newId: const Uuid().v4,
      ),
    );
}
