import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mealdraft/app/di.dart';
import 'package:mealdraft/app/router.dart';
import 'package:mealdraft/core/theme/app_theme.dart';
import 'package:mealdraft/core/theme/theme_cubit.dart';
import 'package:mealdraft/features/meal_draft/domain/meal_photo.dart';

class MealdraftApp extends StatefulWidget {
  const new({this.initialLocation = AppRoutes.today, super.key});

  final String initialLocation;

  @override
  State<MealdraftApp> createState() => _MealdraftAppState();
}

class _MealdraftAppState extends State<MealdraftApp> {
  // Kept in state so a theme change doesn't rebuild the router and lose
  // the current page.
  late final GoRouter _router = createRouter(widget.initialLocation);

  @override
  void initState() {
    super.initState();
    unawaited(_reopenLostPhoto());
  }

  Future<void> _reopenLostPhoto() async {
    final photo = await getIt<MealPhotoSource>().recoverLostPhoto();
    if (photo == null || !mounted) return;
    unawaited(_router.push(AppRoutes.addMeal, extra: photo));
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: getIt<ThemeCubit>(),
      child: BlocBuilder<ThemeCubit, ThemeMode>(
        builder: (context, themeMode) => MaterialApp.router(
          title: 'Mealdraft',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: themeMode,
          routerConfig: _router,
        ),
      ),
    );
  }
}
