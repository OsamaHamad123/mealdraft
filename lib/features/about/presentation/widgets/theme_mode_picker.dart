import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mealdraft/core/theme/theme_cubit.dart';

class ThemeModePicker extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<ThemeMode>(
      segments: const [
        ButtonSegment(value: ThemeMode.system, label: Text('Auto')),
        ButtonSegment(value: ThemeMode.light, label: Text('Light')),
        ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
      ],
      selected: {context.watch<ThemeCubit>().state},
      onSelectionChanged: (selection) =>
          context.read<ThemeCubit>().select(selection.single),
    );
  }
}
