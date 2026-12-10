import 'package:material_ui/material_ui.dart';
import 'package:mealdraft/core/widgets/page_frame.dart';
import 'package:mealdraft/features/about/presentation/widgets/theme_mode_picker.dart';
import 'package:mealdraft/features/about/presentation/widgets/usage_section.dart';

class AboutPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      title: 'About',
      maxWidth: 640,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _Section(
            title: 'A personal demo',
            body:
                'Mealdraft shows how AI can fill a form from a photo inside a '
                'Flutter app. It is not a product and was not made for a '
                'client.',
          ),
          const UsageSection(),
          const SizedBox(height: 28),
          const _Section(
            title: 'Calories are rough estimates',
            body:
                'A photo cannot show weight, oil or sugar. Check every number '
                'yourself. Nothing here is medical or diet advice.',
          ),
          const _Section(
            title: 'Your photos and meals',
            body:
                'Meals and chat stay on this device. On the web they stay in '
                'this browser, and clearing its data deletes them.\n\n'
                'When the live AI is on, two things go through our server to '
                'Google: a photo you choose, without its location and camera '
                'details, and a question you ask, with the names, times, '
                'notes and calories of your latest meals. We do not keep '
                'them. Google may keep short logs to detect abuse. The app '
                'is for adults, 18 and older.\n\n'
                'If you report an answer, we get the text that the AI wrote '
                'and your reason, and keep them for about 90 days.',
          ),
          Text('Appearance', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          const ThemeModePicker(),
          const SizedBox(height: 28),
          OutlinedButton(
            onPressed: () =>
                showLicensePage(context: context, applicationName: 'Mealdraft'),
            child: const Text('Open-source licences'),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const new({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: text.titleLarge),
          const SizedBox(height: 4),
          Text(body, style: text.bodyLarge),
        ],
      ),
    );
  }
}
