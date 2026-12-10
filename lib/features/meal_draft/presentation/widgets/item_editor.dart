import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mealdraft/core/theme/enamel_colors.dart';
import 'package:mealdraft/features/meal_draft/domain/meal_draft.dart';

/// One line of the ticket.
class ItemEditor extends StatelessWidget {
  const new({
    required this.item,
    required this.showErrors,
    required this.onChanged,
    required this.onRemove,
    super.key,
  });

  final DraftItem item;
  final bool showErrors;
  final ValueChanged<DraftItem> onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scale = MediaQuery.textScalerOf(context).scale;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  initialValue: item.name,
                  onChanged: (name) => onChanged(item.edit(name: name)),
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: 'Item',
                    errorText: showErrors && !item.hasName
                        ? 'Name this item'
                        : null,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                onPressed: onRemove,
                tooltip: item.hasName ? 'Remove ${item.name}' : 'Remove item',
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 190,
                child: TextFormField(
                  initialValue: item.portion,
                  onChanged: (portion) =>
                      onChanged(item.edit(portion: portion)),
                  decoration: const InputDecoration(labelText: 'Portion'),
                ),
              ),
              // Shrinks on narrow screens instead of running off the edge.
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: scale(220)),
                child: Row(
                  children: [
                    Expanded(
                      child: _NumberField(
                        label: 'Low',
                        value: item.low,
                        onChanged: (low) =>
                            onChanged(item.edit(low: () => low)),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6),
                      child: Text('–', semanticsLabel: 'to'),
                    ),
                    Expanded(
                      child: _NumberField(
                        label: 'High',
                        value: item.high,
                        onChanged: (high) =>
                            onChanged(item.edit(high: () => high)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text('kcal'),
                  ],
                ),
              ),
            ],
          ),
          if (showErrors && item.calories == null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Enter two numbers up to ${DraftItem.maxCalories}, '
                'the lower one first.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ),
          if (item.doubt case final doubt?)
            _Doubt(doubt, onConfirm: () => onChanged(item.confirm())),
        ],
      ),
    );
  }
}

class _NumberField extends StatelessWidget {
  const new({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final int? value;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      initialValue: value?.toString(),
      onChanged: (text) => onChanged(int.tryParse(text)),
      keyboardType: TextInputType.number,
      textAlign: TextAlign.end,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(4),
      ],
      decoration: InputDecoration(labelText: label),
    );
  }
}

class _Doubt extends StatelessWidget {
  const new(this.reason, {required this.onConfirm});

  final String reason;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final enamel = EnamelColors.of(context);
    final text = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 6),
      decoration: BoxDecoration(
        color: enamel.yolk,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Check this',
            style: text.titleMedium?.copyWith(
              color: enamel.onYolk,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(reason, style: text.bodyMedium?.copyWith(color: enamel.onYolk)),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              style: TextButton.styleFrom(foregroundColor: enamel.onYolk),
              onPressed: onConfirm,
              child: const Text('Looks right'),
            ),
          ),
        ],
      ),
    );
  }
}
