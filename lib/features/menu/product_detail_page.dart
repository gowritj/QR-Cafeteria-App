import 'personal.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scandine/features/cart/cart_notifier.dart';
import 'package:scandine/core/widgets/product_image.dart';
import 'package:scandine/data/models/product.dart';

class ProductDetailPage extends ConsumerStatefulWidget {
  const ProductDetailPage({super.key, required this.product});

  final Product product;

  @override
  ConsumerState<ProductDetailPage> createState() => _Detail();
}

class _Detail extends ConsumerState<ProductDetailPage> {
  Product get product => widget.product;
  String note = '';
  final extras = <String, int>{};
  int get price => extras.values.fold(product.price, (a, b) => a + b);
  String get _cartImage {
    final assetPath = product.assetPath?.trim();
    if (assetPath != null && assetPath.isNotEmpty) return assetPath;
    return product.imageUrl ?? '';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(product.name), actions: [Heart(product.id)]),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                children: [
                  ProductImage(
                    imageUrl: product.imageUrl,
                    assetPath: product.assetPath,
                    width: double.infinity,
                    height: 280,
                    semanticLabel: product.name,
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.name,
                          style: theme.textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '₹${product.price}',
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (product.description.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Text(
                            product.description,
                            style: theme.textTheme.bodyLarge,
                          ),
                        ],
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            if (product.isVeg)
                              const Chip(
                                avatar: Icon(Icons.eco_outlined),
                                label: Text('Vegetarian'),
                              ),
                            if (product.prepMinutes != null)
                              Chip(
                                avatar: const Icon(Icons.schedule),
                                label: Text('${product.prepMinutes} min'),
                              ),
                            if (product.calories != null)
                              Chip(
                                avatar: const Icon(Icons.local_fire_department),
                                label: Text('${product.calories} kcal'),
                              ),
                            if (product.ratingCount > 0)
                              Chip(
                                avatar: const Icon(Icons.star_outline),
                                label: Text(
                                  '${product.rating.toStringAsFixed(1)} '
                                  '(${product.ratingCount})',
                                ),
                              ),
                          ],
                        ),
                        for (final a in product.addOns)
                          if (a['name'] is String && a['price'] is int)
                            CheckboxListTile(
                              title: Text("${a['name']} + INR ${a['price']}"),
                              value: extras.containsKey(a['name']),
                              onChanged: (v) => setState(() {
                                if (v == true) {
                                  extras[a['name'] as String] =
                                      a['price'] as int;
                                } else {
                                  extras.remove(a['name']);
                                }
                              }),
                            ),
                        TextField(
                          maxLength: 200,
                          onChanged: (v) => note = v.trim(),
                          decoration: const InputDecoration(
                            labelText: 'Kitchen instructions',
                            hintText: 'For example, less spicy',
                          ),
                        ),
                        if (product.tags.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Text('Tags', style: theme.textTheme.titleMedium),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            children: product.tags
                                .map((tag) => Chip(label: Text(tag)))
                                .toList(),
                          ),
                        ],
                        if (product.allergens.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Text(
                            'Allergens: ${product.allergens.join(', ')}',
                            style: theme.textTheme.bodyMedium,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: product.inStock
                      ? () {
                          ref
                              .read(cartProvider.notifier)
                              .addItem(
                                product.name,
                                price,
                                _cartImage,
                                1,
                                productId: product.id,
                                note: note,
                                addOns: extras.keys.toList()..sort(),
                              );
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('${product.name} added to cart'),
                            ),
                          );
                        }
                      : null,
                  icon: const Icon(Icons.add_shopping_cart),
                  label: Text(
                    product.inStock
                        ? extras.isEmpty
                              ? 'Add to cart'
                              : 'Add to cart  INR $price'
                        : 'Out of stock',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
