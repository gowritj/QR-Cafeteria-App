import 'package:material_ui/material_ui.dart';
import 'package:scandine/data/models/order_status.dart';

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final presentation = status.presentation(colors);

    return Chip(
      label: Text(presentation.label),
      labelStyle: Theme.of(
        context,
      ).textTheme.labelLarge?.copyWith(color: presentation.color),
      backgroundColor: presentation.color.withValues(alpha: 0.14),
      side: BorderSide.none,
    );
  }
}
