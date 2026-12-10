import 'package:material_ui/material_ui.dart';
import 'package:mealdraft/core/widgets/empty_message.dart';

class LoadFailed extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => const EmptyMessage(
    title: 'Your meals did not load',
    body:
        'This device or browser did not open the saved data. '
        'Close Mealdraft and open it again.',
  );
}
