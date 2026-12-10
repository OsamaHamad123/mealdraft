import 'package:material_ui/material_ui.dart';
import 'package:mealdraft/core/widgets/empty_message.dart';
import 'package:mealdraft/core/widgets/page_frame.dart';

class HistoryPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return const PageFrame(
      title: 'History',
      centered: true,
      child: EmptyMessage(
        title: 'No meals yet',
        body: 'Meals you save appear here, newest day first.',
      ),
    );
  }
}
