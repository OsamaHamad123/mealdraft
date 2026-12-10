import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:mealdraft/app/app_shell.dart';
import 'package:mealdraft/app/not_found_page.dart';
import 'package:mealdraft/features/about/presentation/pages/about_page.dart';
import 'package:mealdraft/features/chat/presentation/pages/chat_page.dart';
import 'package:mealdraft/features/journal/presentation/pages/history_page.dart';
import 'package:mealdraft/features/journal/presentation/pages/today_page.dart';
import 'package:mealdraft/features/meal_draft/presentation/pages/add_meal_page.dart';

abstract final class AppRoutes {
  static const today = '/';
  static const history = '/history';
  static const chat = '/chat';
  static const about = '/about';
  static const addMeal = '/add';
}

GoRouter createRouter(String initialLocation) {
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
            (context) =>
                TodayPage(onAddMeal: () => context.push(AppRoutes.addMeal)),
          ),
          _tab(AppRoutes.history, (_) => const HistoryPage()),
          _tab(AppRoutes.chat, (_) => const ChatPage()),
          _tab(AppRoutes.about, (_) => const AboutPage()),
        ],
      ),
      GoRoute(
        path: AppRoutes.addMeal,
        builder: (context, state) => const AddMealPage(),
      ),
    ],
  );
}

StatefulShellBranch _tab(String path, WidgetBuilder builder) {
  return StatefulShellBranch(
    routes: [
      GoRoute(path: path, builder: (context, state) => builder(context)),
    ],
  );
}
