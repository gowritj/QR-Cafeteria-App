import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shimmer/shimmer.dart';
import 'package:scandine/core/widgets/product_image.dart';
import 'package:scandine/data/models/product.dart';
import 'package:scandine/data/repositories/product_repository.dart';
import 'package:scandine/features/staff/product_editor_page.dart';

class ProductManagementPage extends ConsumerWidget {
  const ProductManagementPage({super.key});

  void _openEditor(BuildContext context, [Product? product]) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProductEditorPage(product: product),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = ref.watch(productsStreamProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Manage Products')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(context),
        icon: const Icon(Icons.add),
        label: const Text('Add product'),
      ),
      body: products.when(
        loading: () => const _ProductsShimmer(),
        error: (error, stackTrace) => _MessageState(
          icon: Icons.cloud_off_outlined,
          message: 'Could not load products: $error',
          actionLabel: 'Retry',
          onAction: () => ref.invalidate(productsStreamProvider),
        ),
        data: (items) => items.isEmpty
            ? _MessageState(
                icon: Icons.inventory_2_outlined,
                message: 'No products yet. Add the first menu item.',
                actionLabel: 'Add product',
                onAction: () => _openEditor(context),
              )
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
                itemCount: items.length,
                itemBuilder: (context, index) =>
                    _ProductManagementTile(product: items[index]),
              ),
      ),
    );
  }
}

class _ProductManagementTile extends ConsumerWidget {
  const _ProductManagementTile({required this.product});

  final Product product;

  Future<void> _toggleAvailability(
    BuildContext context,
    WidgetRef ref,
    bool inStock,
  ) async {
    try {
      await ref
          .read(productRepositoryProvider)
          .setAvailability(product.id, inStock);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update availability: $error')),
      );
    }
  }

  Future<void> _deleteProduct(BuildContext context, WidgetRef ref) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete product?'),
        content: Text('Delete ${product.name} from the menu?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (!context.mounted || shouldDelete != true) return;

    try {
      await ref.read(productRepositoryProvider).deleteProduct(product.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('${product.name} deleted')));
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete product: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final image = product.imageUrl;
    final isNetworkImage = image != null && image.startsWith('http');

    return Card(
      child: Column(
        children: [
          ListTile(
            leading: ProductImage(
              imageUrl: isNetworkImage ? image : null,
              assetPath: isNetworkImage
                  ? product.assetPath
                  : product.assetPath ?? image,
              width: 64,
              height: 64,
              semanticLabel: product.name,
            ),
            title: Text(product.name),
            subtitle: Text('₹${product.price} · ${product.categoryId}'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Edit ${product.name}',
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ProductEditorPage(product: product),
                    ),
                  ),
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: 'Delete ${product.name}',
                  onPressed: () => _deleteProduct(context, ref),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
          ),
          SwitchListTile(
            title: const Text('In stock'),
            value: product.inStock,
            onChanged: (value) => _toggleAvailability(context, ref, value),
          ),
        ],
      ),
    );
  }
}

class _ProductsShimmer extends StatelessWidget {
  const _ProductsShimmer();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Shimmer.fromColors(
      baseColor: colors.surfaceContainerHighest,
      highlightColor: colors.surface,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: 6,
        itemBuilder: (context, index) =>
            const Card(child: SizedBox(height: 116, width: double.infinity)),
      ),
    );
  }
}

class _MessageState extends StatelessWidget {
  const _MessageState({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 12),
              OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}
