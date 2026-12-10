import 'package:material_ui/material_ui.dart';
import 'package:mealdraft/core/widgets/empty_message.dart';

/// Placeholder until the photo feature is built.
class AddMealPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add a meal')),
      body: const Center(
        child: EmptyMessage(
          title: 'Photos are coming next',
          body: 'This screen is built in the next step.',
        ),
      ),
    );
  }
}
