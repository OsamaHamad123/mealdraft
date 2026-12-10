import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mealdraft/app/router.dart';
import 'package:mealdraft/core/widgets/empty_message.dart';

class NotFoundPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: EmptyMessage(
            title: 'This page does not exist',
            body: 'The link may be old or mistyped.',
            action: FilledButton(
              onPressed: () => context.go(AppRoutes.today),
              child: const Text('Go to Today'),
            ),
          ),
        ),
      ),
    );
  }
}
