import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:mealdraft/app/app_shell.dart';
import 'package:mealdraft/app/di.dart';
import 'package:mealdraft/app/not_found_page.dart';
import 'package:mealdraft/features/about/presentation/cubit/usage_cubit.dart';
import 'package:mealdraft/features/about/presentation/pages/about_page.dart';
import 'package:mealdraft/features/chat/presentation/cubit/chat_cubit.dart';
import 'package:mealdraft/features/chat/presentation/pages/chat_page.dart';
import 'package:mealdraft/features/journal/presentation/cubit/history_cubit.dart';
import 'package:mealdraft/features/journal/presentation/cubit/today_cubit.dart';
import 'package:mealdraft/features/journal/presentation/pages/history_page.dart';
import 'package:mealdraft/features/journal/presentation/pages/today_page.dart';
import 'package:mealdraft/features/meal_draft/domain/meal_photo.dart';
import 'package:mealdraft/features/meal_draft/presentation/cubit/draft_cubit.dart';
import 'package:mealdraft/features/meal_draft/presentation/pages/meal_form_page.dart';

abstract final class AppRoutes {
  static const today = '/';
  static const history = '/history';
  static const chat = '/chat';
  static const about = '/about';
  static const addMeal = '/add';

  static String meal(String id) => '/meal/$id';
}

GoRouter createRouter(String initialLocation) {
  // In a browser, opening a meal changes the address, so the back button
  // closes the meal instead of leaving the page behind it.
  GoRouter.optionURLReflectsImperativeAPIs = true;
  return GoRouter(
    initialLocation: initialLocation,
    errorBuilder: (context, state) => const NotFoundPage(),
    routes: [
      // Each tab keeps its own state and scroll position.
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          _tab(
            AppRoutes.today,
            (context) => BlocProvider(
              create: (_) => getIt<TodayCubit>(),
              child: TodayPage(
                onAddMeal: () => context.push(AppRoutes.addMeal),
                onOpenMeal: (id) => context.push(AppRoutes.meal(id)),
              ),
            ),
          ),
          _tab(
            AppRoutes.history,
            (context) => BlocProvider(
              create: (_) => getIt<HistoryCubit>(),
              child: HistoryPage(
                onOpenMeal: (id) => context.push(AppRoutes.meal(id)),
              ),
            ),
          ),
          _tab(
            AppRoutes.chat,
            (context) => BlocProvider(
              create: (_) => getIt<ChatCubit>(),
              child: ChatPage(onAddMeal: () => context.push(AppRoutes.addMeal)),
            ),
          ),
          _tab(
            AppRoutes.about,
            (_) => BlocProvider(
              create: (_) => getIt<UsageCubit>(),
              child: const AboutPage(),
            ),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.addMeal,
        builder: (context, state) => BlocProvider(
          create: (_) {
            final cubit = getIt<DraftCubit>();
            // Set when a photo survived the app being closed by Android.
            if (state.extra case final MealPhoto photo) {
              unawaited(cubit.analyze(photo));
            }
            return cubit;
          },
          child: MealFormPage(
            title: 'Add a meal',
            onClose: () => _close(context, AppRoutes.today),
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.meal(':id'),
        builder: (context, state) => BlocProvider(
          create: (_) {
            final cubit = getIt<DraftCubit>();
            unawaited(cubit.openMeal(state.pathParameters['id']!));
            return cubit;
          },
          child: MealFormPage(
            title: 'Edit meal',
            onClose: () => _close(context, AppRoutes.history),
          ),
        ),
      ),
    ],
  );
}

/// A shared link has no page behind it, so it goes to [fallback].
void _close(BuildContext context, String fallback) =>
    context.canPop() ? context.pop() : context.go(fallback);

StatefulShellBranch _tab(String path, WidgetBuilder builder) {
  return StatefulShellBranch(
    routes: [
      GoRoute(path: path, builder: (context, state) => builder(context)),
    ],
  );
}
