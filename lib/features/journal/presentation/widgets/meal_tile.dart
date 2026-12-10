import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:mealdraft/core/widgets/calorie_text.dart';
import 'package:mealdraft/features/journal/domain/meal.dart';

class MealTile extends StatefulWidget {
  const new({
    required this.meal,
    required this.loadPhoto,
    required this.onTap,
    super.key,
  });

  final Meal meal;
  final Future<Uint8List?> Function() loadPhoto;
  final VoidCallback onTap;

  @override
  State<MealTile> createState() => _MealTileState();
}

class _MealTileState extends State<MealTile> {
  // Kept in state, so a rebuild doesn't read the photo again.
  late final Future<Uint8List?> _photo = widget.loadPhoto();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final meal = widget.meal;
    final time = MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(meal.eatenAt));
    final quiet = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    return InkWell(
      onTap: widget.onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FutureBuilder(
              future: _photo,
              builder: (context, snapshot) => _Thumbnail(snapshot.data),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(meal.name, style: theme.textTheme.titleLarge),
                  Text(
                    meal.origin == MealOrigin.sample
                        ? '${meal.type.label}, $time (sample)'
                        : '${meal.type.label}, $time',
                    style: quiet,
                  ),
                  CalorieText(meal.calories.low, meal.calories.high),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Thumbnail extends StatelessWidget {
  const new(this.jpeg);

  static const _size = 72.0;

  final Uint8List? jpeg;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox.square(
        dimension: _size,
        child: switch (jpeg) {
          final jpeg? => Image.memory(
            jpeg,
            fit: BoxFit.cover,
            // Decode small: a list of full photos would waste memory.
            cacheHeight: (_size * MediaQuery.devicePixelRatioOf(context))
                .round(),
            excludeFromSemantics: true,
          ),
          null => ColoredBox(
            color: scheme.primaryContainer,
            child: Icon(Icons.restaurant, color: scheme.onPrimaryContainer),
          ),
        },
      ),
    );
  }
}
