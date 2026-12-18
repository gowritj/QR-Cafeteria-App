import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shimmer/shimmer.dart';
import 'package:scandine/features/cart/cart_notifier.dart';
import 'package:scandine/core/widgets/product_image.dart';
import 'package:scandine/data/models/product.dart';
import 'package:scandine/data/repositories/product_repository.dart';
import 'package:scandine/features/menu/product_detail_page.dart';

class CategoryPage extends ConsumerWidget {
  const CategoryPage({super.key, required this.categoryId});

  final String categoryId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = ref.watch(productsStreamProvider);

    return Scaffold(
      appBar: AppBar(title: Text(categoryId)),
      body: products.when(
        loading: () => const _ProductListShimmer(),
        error: (error, stackTrace) =>
            _LoadError(onRetry: () => ref.invalidate(productsStreamProvider)),
        data: (allProducts) {
          final categoryProducts = allProducts
              .where(
                (product) =>
                    product.categoryId.toLowerCase() ==
                    categoryId.toLowerCase(),
              )
              .toList();
          if (categoryProducts.isEmpty) {
            return _EmptyProducts(
              onRetry: () => ref.invalidate(productsStreamProvider),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: categoryProducts.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) =>
                _ProductTile(product: categoryProducts[index]),
          );
        },
      ),
    );
  }
}

class _ProductTile extends ConsumerWidget {
  const _ProductTile({required this.product});

  final Product product;

  String get _cartImage {
    final assetPath = product.assetPath?.trim();
    if (assetPath != null && assetPath.isNotEmpty) return assetPath;
    return product.imageUrl ?? '';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quantity = ref.watch(cartQuantityProvider(product.id));
    final colors = Theme.of(context).colorScheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          ProductImage(
            imageUrl: product.imageUrl,
            assetPath: product.assetPath,
            width: 112,
            height: 128,
            semanticLabel: product.name,
          ),
          Expanded(
            child: InkWell(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ProductDetailPage(product: product),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      product.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '₹${product.price}',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(
            width: 56,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Add ${product.name} to cart',
                  onPressed: product.inStock
                      ? () {
                          ref
                              .read(cartProvider.notifier)
                              .addItem(
                                product.name,
                                product.price,
                                _cartImage,
                                1,
                                productId: product.id,
                              );
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('${product.name} added to cart'),
                            ),
                          );
                        }
                      : null,
                  icon: const Icon(Icons.add_circle_outline),
                ),
                Text(quantity.toString()),
                IconButton(
                  tooltip: 'Remove one ${product.name} from cart',
                  onPressed: quantity == 0
                      ? null
                      : () => ref
                            .read(cartProvider.notifier)
                            .decrement(product.id),
                  icon: const Icon(Icons.remove_circle_outline),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductListShimmer extends StatelessWidget {
  const _ProductListShimmer();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Shimmer.fromColors(
      baseColor: colors.surfaceContainerHighest,
      highlightColor: colors.surface,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: 5,
        itemBuilder: (context, index) =>
            const Card(child: SizedBox(height: 128, width: double.infinity)),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, size: 48),
            const SizedBox(height: 12),
            const Text('Could not load products. Check your connection.'),
            const SizedBox(height: 12),
            FilledButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}

class _EmptyProducts extends StatelessWidget {
  const _EmptyProducts({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.restaurant_menu_outlined, size: 48),
            const SizedBox(height: 12),
            const Text('No products in this category yet.'),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('Refresh')),
          ],
        ),
      ),
    );
  }
}
