import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mealdraft/app/router.dart';

import '../helpers/pump_app.dart';

void main() {
  testWidgets('the chosen theme applies at once and is saved', (tester) async {
    final store = await tester.pumpMealdraft(location: AppRoutes.about);

    await tester.ensureVisible(find.text('Dark'));
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    final context = tester.element(find.text('Appearance'));
    expect(Theme.of(context).brightness, Brightness.dark);
    expect(store.saved, ThemeMode.dark);
    // Still on the same page: the router must survive a theme change.
    expect(find.text('Appearance'), findsOneWidget);
  });

  const pages = [
    AppRoutes.today,
    AppRoutes.history,
    AppRoutes.chat,
    AppRoutes.about,
    AppRoutes.addMeal,
  ];

  for (final page in pages) {
    for (final size in [smallPhone, tablet, desktop]) {
      // An overflow throws, so reaching the end means the layout fits.
      testWidgets('$page fits $size with double-size text', (tester) async {
        await tester.pumpMealdraft(size: size, textScale: 2, location: page);
        expect(tester.takeException(), isNull);
      });
    }

    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets('$page is readable and tappable in ${mode.name}', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await tester.pumpMealdraft(themeMode: mode, location: page);
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        semantics.dispose();
      });
    }
  }
}
