import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mealdraft/core/theme/theme_mode_store.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  Future<PreferencesThemeModeStore> open(Map<String, Object> saved) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData(saved);
    return PreferencesThemeModeStore(
      await SharedPreferencesWithCache.create(
        cacheOptions: const SharedPreferencesWithCacheOptions(),
      ),
    );
  }

  test('follows the system until the user chooses', () async {
    expect((await open({})).read(), ThemeMode.system);
  });

  test('remembers the choice', () async {
    final store = await open({});
    await store.write(ThemeMode.dark);
    expect(store.read(), ThemeMode.dark);
  });

  test('ignores a value it does not know', () async {
    final store = await open({PreferencesThemeModeStore.key: 'sepia'});
    expect(store.read(), ThemeMode.system);
  });
}
