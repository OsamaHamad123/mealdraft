import 'package:get_it/get_it.dart';
import 'package:mealdraft/core/theme/theme_cubit.dart';
import 'package:mealdraft/core/theme/theme_mode_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

final GetIt getIt = GetIt.instance;

Future<void> configureDependencies() async {
  final preferences = await SharedPreferencesWithCache.create(
    cacheOptions: const SharedPreferencesWithCacheOptions(
      allowList: {PreferencesThemeModeStore.key},
    ),
  );

  getIt
    ..registerSingleton<ThemeModeStore>(PreferencesThemeModeStore(preferences))
    ..registerLazySingleton(() => ThemeCubit(getIt()));
}
