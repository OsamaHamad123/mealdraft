import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/pump_app.dart';

void main() {
  testWidgets('phone uses a bottom bar, wider screens use a rail', (
    tester,
  ) async {
    await tester.pumpMealdraft();
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);

    await tester.pumpMealdraft(size: tablet);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byType(NavigationRail), findsOneWidget);
  });

  testWidgets('every tab opens its page', (tester) async {
    await tester.pumpMealdraft();
    expect(find.text('Your plate is empty'), findsOneWidget);

    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('No meals yet'), findsOneWidget);

    await tester.tap(find.text('Chat'));
    await tester.pumpAndSettle();
    expect(find.text('Nothing to talk about yet'), findsOneWidget);

    await tester.tap(find.text('About'));
    await tester.pumpAndSettle();
    expect(find.text('Calories are rough estimates'), findsOneWidget);
  });

  testWidgets('a shared link opens its page directly', (tester) async {
    await tester.pumpMealdraft(location: '/chat');
    expect(find.text('Nothing to talk about yet'), findsOneWidget);
  });

  testWidgets('Add a meal opens above the tabs and returns', (tester) async {
    await tester.pumpMealdraft();
    await tester.tap(find.text('Add a meal'));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsNothing);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Your plate is empty'), findsOneWidget);
  });

  testWidgets('an unknown link offers a way back', (tester) async {
    await tester.pumpMealdraft(location: '/nope');
    expect(find.text('This page does not exist'), findsOneWidget);

    await tester.tap(find.text('Go to Today'));
    await tester.pumpAndSettle();
    expect(find.text('Your plate is empty'), findsOneWidget);
  });
}
