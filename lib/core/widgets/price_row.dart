import 'package:material_ui/material_ui.dart';
import 'package:scandine/core/theme/app_spacing.dart';

class PriceRow extends StatelessWidget {
  const PriceRow({
    super.key,
    required this.amount,
    this.label,
    this.emphasized = false,
    this.color,
  });

  final int amount;
  final String? label;
  final bool emphasized;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final textStyle = emphasized
        ? Theme.of(context).textTheme.titleMedium
        : Theme.of(context).textTheme.bodyMedium;
    final formattedAmount = amount < 0 ? '-₹${-amount}' : '₹$amount';

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null) ...[
          Flexible(
            child: Text(
              label!,
              style: Theme.of(context).textTheme.bodyMedium,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
        Text(
          formattedAmount,
          style: textStyle?.copyWith(
            color: color ?? textStyle.color,
            fontWeight: emphasized ? FontWeight.w600 : textStyle.fontWeight,
          ),
        ),
      ],
    );
  }
}
