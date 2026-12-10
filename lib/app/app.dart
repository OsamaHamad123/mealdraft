import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mealdraft/app/di.dart';
import 'package:mealdraft/app/router.dart';
import 'package:mealdraft/core/theme/app_theme.dart';
import 'package:mealdraft/core/theme/theme_cubit.dart';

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
