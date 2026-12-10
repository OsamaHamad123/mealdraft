import 'package:material_ui/material_ui.dart';
import 'package:mealdraft/core/widgets/empty_message.dart';
import 'package:mealdraft/core/widgets/page_frame.dart';

class ChatPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return const PageFrame(
      title: 'Chat',
      centered: true,
      child: EmptyMessage(
        title: 'Nothing to talk about yet',
        body: 'Save a meal first, then ask questions about what you ate.',
      ),
    );
  }
}
