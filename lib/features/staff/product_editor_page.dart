import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:scandine/core/widgets/product_image.dart';
import 'package:scandine/data/models/category.dart';
import 'package:scandine/data/models/product.dart';
import 'package:scandine/data/repositories/category_repository.dart';
import 'package:scandine/data/repositories/product_image_repository.dart';
import 'package:scandine/data/repositories/product_repository.dart';

class ProductEditorPage extends ConsumerStatefulWidget {
  const ProductEditorPage({super.key, this.product});

  final Product? product;

  @override
  ConsumerState<ProductEditorPage> createState() => _ProductEditorPageState();
}

class _ProductEditorPageState extends ConsumerState<ProductEditorPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _prepMinutesController = TextEditingController();
  final _imagePicker = ImagePicker();

  String? _selectedCategoryId;
  XFile? _selectedImage;
  Uint8List? _selectedImageBytes;
  bool _isVeg = false;
  bool _inStock = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final product = widget.product;
    _nameController.text = product?.name ?? '';
    _priceController.text = product?.price.toString() ?? '';
    _descriptionController.text = product?.description ?? '';
    _prepMinutesController.text = product?.prepMinutes?.toString() ?? '';
    _selectedCategoryId = product?.categoryId;
    _isVeg = product?.isVeg ?? false;
    _inStock = product?.inStock ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    _prepMinutesController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );
      if (image == null) return;
      final bytes = await image.readAsBytes();
      if (!mounted) return;

      if (bytes.length >= 10 * 1024 * 1024) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Choose an image smaller than 10 MB.')),
        );
        return;
      }

      setState(() {
        _selectedImage = image;
        _selectedImageBytes = bytes;
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not select image: $error')));
    }
  }

  Future<void> _saveProduct(List<Category> categories) async {
    if (!_formKey.currentState!.validate()) return;

    final categoryId = _resolveCategoryId(categories);
    if (categoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose a valid product category.')),
      );
      return;
    }

    if (_selectedImageBytes == null &&
        widget.product?.imageUrl == null &&
        widget.product?.assetPath == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose a product image to upload.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final existing = widget.product;
      final imageUrl = _selectedImageBytes == null
          ? existing?.imageUrl
          : await ref
                .read(productImageRepositoryProvider)
                .uploadProductImage(
                  bytes: _selectedImageBytes!,
                  fileName: _selectedImage!.name,
                  contentType: _contentType(_selectedImage!),
                );
      final repository = ref.read(productRepositoryProvider);
      final product = Product(
        id: existing?.id ?? repository.newProductId(),
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim(),
        price: int.parse(_priceController.text.trim()),
        imageUrl: imageUrl,
        assetPath: _selectedImageBytes == null ? existing?.assetPath : null,
        categoryId: categoryId,
        isVeg: _isVeg,
        spiceLevel: existing?.spiceLevel,
        prepMinutes: _prepMinutesController.text.trim().isEmpty
            ? null
            : int.parse(_prepMinutesController.text.trim()),
        calories: existing?.calories,
        allergens: existing?.allergens ?? const [],
        tags: existing?.tags ?? const [],
        rating: existing?.rating ?? 0,
        ratingCount: existing?.ratingCount ?? 0,
        inStock: _inStock,
        isPopular: existing?.isPopular ?? false,
        addOns: existing?.addOns ?? const [],
        createdAt: existing?.createdAt ?? DateTime.now(),
      );

      if (existing == null) {
        await repository.createProduct(product);
      } else {
        await repository.updateProduct(product);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            existing == null ? 'Product added.' : 'Product updated.',
          ),
        ),
      );
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not save product: $error')));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  String? _resolveCategoryId(List<Category> categories) {
    final selected = _selectedCategoryId;
    if (selected == null) return null;
    for (final category in categories) {
      if (category.id == selected ||
          category.title.toLowerCase() == selected.toLowerCase()) {
        return category.id;
      }
    }
    return null;
  }

  String _contentType(XFile image) {
    final mimeType = image.mimeType;
    if (mimeType != null) return mimeType;
    final extension = image.name.split('.').last.toLowerCase();
    return switch (extension) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      'gif' => 'image/gif',
      _ => 'image/jpeg',
    };
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(categoriesStreamProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.product == null ? 'Add Product' : 'Edit Product'),
      ),
      body: categories.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Could not load categories: $error'),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => ref.invalidate(categoriesStreamProvider),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
        data: (items) => _buildForm(context, items),
      ),
    );
  }

  Widget _buildForm(BuildContext context, List<Category> categories) {
    final theme = Theme.of(context);
    final categoryId = _resolveCategoryId(categories);

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Semantics(
            button: true,
            label: 'Choose product image',
            child: InkWell(
              onTap: _isSaving ? null : _pickImage,
              borderRadius: BorderRadius.circular(16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  height: 190,
                  child: _selectedImageBytes != null
                      ? Image.memory(
                          _selectedImageBytes!,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              ProductImage(height: 190),
                        )
                      : ProductImage(
                          imageUrl: widget.product?.imageUrl,
                          assetPath: widget.product?.assetPath,
                          height: 190,
                          semanticLabel: 'Current product image',
                        ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _selectedImage == null
                ? 'Tap to upload an image (max 10 MB)'
                : _selectedImage!.name,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _nameController,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Product name',
              border: OutlineInputBorder(),
            ),
            validator: (value) =>
                value == null || value.trim().isEmpty ? 'Enter a name' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _priceController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Price (₹)',
              border: OutlineInputBorder(),
            ),
            validator: (value) {
              final price = int.tryParse(value ?? '');
              return price == null ? 'Enter a whole-rupee price' : null;
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _descriptionController,
            minLines: 2,
            maxLines: 4,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Description',
              border: OutlineInputBorder(),
            ),
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Enter a description'
                : null,
          ),
          const SizedBox(height: 12),
          if (categories.isEmpty)
            const Text('No categories found. Add categories before products.')
          else
            DropdownButtonFormField<String>(
              initialValue: categoryId,
              decoration: const InputDecoration(
                labelText: 'Category',
                border: OutlineInputBorder(),
              ),
              items: categories
                  .map(
                    (category) => DropdownMenuItem(
                      value: category.id,
                      child: Text(category.title),
                    ),
                  )
                  .toList(),
              onChanged: _isSaving
                  ? null
                  : (value) => setState(() => _selectedCategoryId = value),
              validator: (value) => value == null ? 'Select a category' : null,
            ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _prepMinutesController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: 'Preparation time (minutes, optional)',
              border: OutlineInputBorder(),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) return null;
              return int.tryParse(value) == null
                  ? 'Enter a whole number'
                  : null;
            },
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Vegetarian'),
            value: _isVeg,
            onChanged: _isSaving
                ? null
                : (value) => setState(() => _isVeg = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('In stock'),
            value: _inStock,
            onChanged: _isSaving
                ? null
                : (value) => setState(() => _inStock = value),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _isSaving || categories.isEmpty
                ? null
                : () => _saveProduct(categories),
            icon: _isSaving
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_outlined),
            label: Text(
              widget.product == null ? 'Add product' : 'Save changes',
            ),
          ),
        ],
      ),
    );
  }
}
