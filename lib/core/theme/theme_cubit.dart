import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mealdraft/core/theme/theme_mode_store.dart';

class ThemeCubit extends Cubit<ThemeMode> {
  new(this._store) : super(_store.read());

  final ThemeModeStore _store;

  Future<void> select(ThemeMode mode) async {
    emit(mode);
    await _store.write(mode);
  }
}
