import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scandine/core/theme/app_spacing.dart';
import 'package:scandine/core/widgets/app_button.dart';
import 'package:scandine/core/widgets/price_row.dart';
import 'package:scandine/core/widgets/product_image.dart';
import 'package:scandine/core/widgets/quantity_stepper.dart';
import 'package:scandine/data/models/product.dart';
import 'package:scandine/features/cart/cart_notifier.dart';

class ProductCard extends ConsumerWidget {
  const ProductCard({super.key, required this.product, this.onTap});

  final Product product;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quantity = ref.watch(cartQuantityProvider(product.name));
    final colors = Theme.of(context).colorScheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 148,
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ProductImage(
                        imageUrl: product.imageUrl,
                        assetPath: product.assetPath,
                        semanticLabel: product.name,
                      ),
                      Positioned(
                        top: AppSpacing.sm,
                        left: AppSpacing.sm,
                        child: _DietaryBadge(isVeg: product.isVeg),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.md,
                    AppSpacing.xs,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Row(
                        children: [
                          Icon(
                            Icons.star_rounded,
                            size: 18,
                            color: colors.tertiary,
                          ),
                          const SizedBox(width: AppSpacing.xxs),
                          Text(
                            product.ratingCount > 0
                                ? '${product.rating.toStringAsFixed(1)} '
                                      '(${product.ratingCount})'
                                : 'New',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    PriceRow(amount: product.price, emphasized: true),
                    if (!product.inStock)
                      Text(
                        'Sold out',
                        style: Theme.of(
                          context,
                        ).textTheme.labelMedium?.copyWith(color: colors.error),
                      ),
                  ],
                ),
                if (product.inStock) ...[
                  const SizedBox(height: AppSpacing.xs),
                  if (quantity == 0)
                    AppButton(
                      label: 'Add',
                      icon: Icons.add,
                      onPressed: () => ref
                          .read(cartProvider.notifier)
                          .addItem(
                            product.name,
                            product.price,
                            product.imageUrl ?? product.assetPath ?? '',
                            1,
                          ),
                    )
                  else
                    Align(
                      alignment: Alignment.centerRight,
                      child: QuantityStepper(
                        quantity: quantity,
                        onDecrement: () => ref
                            .read(cartProvider.notifier)
                            .decrement(product.name),
                        onIncrement: () => ref
                            .read(cartProvider.notifier)
                            .increment(product.name),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DietaryBadge extends StatelessWidget {
  const _DietaryBadge({required this.isVeg});

  final bool isVeg;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final color = isVeg ? colors.primary : colors.error;

    return Semantics(
      label: isVeg ? 'Vegetarian' : 'Non-vegetarian',
      child: ExcludeSemantics(
        child: Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(AppSpacing.xxs),
          ),
          child: Center(
            child: Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
          ),
        ),
      ),
    );
  }
}
