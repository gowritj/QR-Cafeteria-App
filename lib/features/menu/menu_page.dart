import 'personal.dart';
import 'package:scandine/data/repositories/category_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../orders/board.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shimmer/shimmer.dart';
import 'package:scandine/features/cart/cart_notifier.dart';
import 'package:scandine/features/cart/cart_page.dart';
import 'package:scandine/features/profile/profile_page.dart';
import 'package:scandine/core/widgets/product_image.dart';
import 'package:scandine/data/models/product.dart';
import 'package:scandine/data/repositories/product_repository.dart';
import 'package:scandine/features/menu/category_page.dart';
import 'package:scandine/features/menu/product_detail_page.dart';

class MenuPage extends ConsumerStatefulWidget {
  final String tableId;
  const MenuPage({super.key, required this.tableId});

  @override
  ConsumerState<MenuPage> createState() => _MenuPageState();
}

class _MenuPageState extends ConsumerState<MenuPage> {
  final int _currentIndex = 0;
  String searchText = "";
  String selectedFilter = "All";

  final TextEditingController _searchController = TextEditingController();

  /* ================= CATEGORY DATA ================= */

  bool veg = false;
  String sort = 'Featured';
  List<Map<String, dynamic>> get categories =>
      ref
          .watch(categoriesStreamProvider)
          .asData
          ?.value
          .map(
            (c) => <String, dynamic>{
              'title': c.title,
              'id': c.id,
              'image': c.image,
            },
          )
          .toList() ??
      [];
  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Product> _filteredProducts(List<Product> products) {
    final query = searchText.trim().toLowerCase();
    final visibleCategories = categories;
    final matches = products.where((product) {
      final categoryId = product.categoryId.toLowerCase();
      final categoryMatches = visibleCategories.any(
        (category) =>
            category["id"].toString().toLowerCase() == categoryId &&
            category["title"].toString().toLowerCase().contains(query),
      );
      final matchesSearch =
          query.isEmpty ||
          product.name.toLowerCase().contains(query) ||
          product.description.toLowerCase().contains(query) ||
          product.tags.any((tag) => tag.toLowerCase().contains(query)) ||
          categoryMatches;
      final matchesFilter =
          selectedFilter == "All" || categoryId == selectedFilter.toLowerCase();

      return (matchesSearch || categoryId.contains(query)) &&
          matchesFilter &&
          (!veg || product.isVeg);
    }).toList();
    matches.sort(
      (a, b) => sort == 'Price'
          ? a.price.compareTo(b.price)
          : sort == 'Rating'
          ? b.rating.compareTo(a.rating)
          : (b.isPopular ? 1 : 0) - (a.isPopular ? 1 : 0),
    );
    return matches;
  }

  Widget _buildSearchResults(AsyncValue<List<Product>> products) {
    return products.when(
      loading: () => const _SearchResultsShimmer(),
      error: (error, stackTrace) => Column(
        children: [
          Text('Could not search menu items: $error'),
          OutlinedButton(
            onPressed: () => ref.invalidate(productsStreamProvider),
            child: const Text('Retry'),
          ),
        ],
      ),
      data: (items) {
        final results = _filteredProducts(items);
        if (results.isEmpty) {
          return Column(
            children: [
              const Text('No matching menu items.'),
              TextButton(
                onPressed: () {
                  _searchController.clear();
                  setState(() {
                    searchText = "";
                    selectedFilter = "All";
                    veg = false;
                    sort = "Featured";
                  });
                },
                child: const Text('Clear search'),
              ),
            ],
          );
        }

        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: results.length,
          separatorBuilder: (context, index) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final product = results[index];
            return Card(
              child: ListTile(
                leading: ProductImage(
                  imageUrl: product.imageUrl,
                  assetPath: product.assetPath,
                  width: 56,
                  height: 56,
                  semanticLabel: product.name,
                ),
                title: Text(product.name),
                subtitle: Text(product.description),
                trailing: Text('₹${product.price}'),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => ProductDetailPage(product: product),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  /* ================= UI ================= */

  @override
  Widget build(BuildContext context) {
    final cartCount = ref.watch(cartCountProvider);
    final products = ref.watch(productsStreamProvider);
    final categories = this.categories;
    final filters = ['All', for (final c in categories) c['id'] as String];
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      /* ================= APPBAR ================= */
      appBar: AppBar(
        title: Text("Menu • Table ${widget.tableId}"),

        elevation: 0,
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Table service',
            icon: const Icon(Icons.room_service_outlined),
            onSelected: (kind) => runAction(context, () async {
              await FirebaseFirestore.instance
                  .collection('serviceRequests')
                  .add({
                    'tableId': widget.tableId,
                    'uid': FirebaseAuth.instance.currentUser!.uid,
                    'kind': kind,
                    'timestamp': FieldValue.serverTimestamp(),
                  });
              if (context.mounted) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text('$kind requested')));
              }
            }),
            itemBuilder: (_) => [
              for (final k in ['Waiter', 'Water', 'Bill'])
                PopupMenuItem(value: k, child: Text('Request $k')),
            ],
          ),
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.shopping_cart_outlined),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CartPage(tableId: widget.tableId),
                    ),
                  );
                },
              ),
              if (cartCount > 0)
                Positioned(
                  right: 6,
                  top: 6,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.green,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      cartCount.toString(),
                      style: const TextStyle(color: Colors.white, fontSize: 10),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),

      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
          children: [
            /* ================= SEARCH ================= */
            Container(
              decoration: BoxDecoration(
                color: colors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: .05),
                    blurRadius: 12,
                  ),
                ],
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (v) => setState(() => searchText = v),
                decoration: InputDecoration(
                  hintText: "Search dishes, descriptions, or tags...",
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: searchText.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {
                              searchText = "";
                              selectedFilter = "All";
                              veg = false;
                              sort = "Featured";
                            });
                          },
                        )
                      : null,
                  border: InputBorder.none,
                ),
              ),
            ),

            const SizedBox(height: 18),

            /* ================= HERO BANNER ================= */
            Specials(
              ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: ColoredBox(
                  color: colors.primaryContainer,
                  child: Row(
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'SCAN DINE',
                                style: Theme.of(context).textTheme.labelLarge
                                    ?.copyWith(
                                      letterSpacing: 3,
                                      color: colors.onPrimaryContainer,
                                    ),
                              ),
                              Text(
                                'What looks good today?',
                                style: Theme.of(context).textTheme.headlineSmall
                                    ?.copyWith(
                                      color: colors.onPrimaryContainer,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Image.asset(
                        'assets/images/biriyani.jpg',
                        width: 120,
                        height: 160,
                        fit: BoxFit.cover,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Wrap(
              spacing: 8,
              children: [
                FilterChip(
                  label: const Text('Veg only'),
                  selected: veg,
                  onSelected: (v) => setState(() => veg = v),
                ),
                DropdownButton<String>(
                  value: sort,
                  items: [
                    for (final v in ['Featured', 'Price', 'Rating'])
                      DropdownMenuItem(value: v, child: Text(v)),
                  ],
                  onChanged: (v) => setState(() => sort = v!),
                ),
              ],
            ),
            /* ================= FILTER CHIPS ================= */
            SizedBox(
              height: 52,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: filters.length,
                itemBuilder: (context, i) {
                  final label = filters[i];
                  final selected = selectedFilter == label;

                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(i == 0 ? label : categories[i - 1]["title"]),
                      selected: selected,
                      onSelected: (_) {
                        setState(() => selectedFilter = label);
                      },
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 18),

            /* ================= CATEGORY GRID ================= */
            if (searchText.trim().isNotEmpty ||
                veg ||
                sort != "Featured" ||
                selectedFilter != "All" ||
                categories.isEmpty)
              _buildSearchResults(products)
            else
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: categories.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 0.78,
                ),
                itemBuilder: (context, index) {
                  final category = categories[index];

                  return _CategoryCard(
                    title: category["title"],
                    image: category["image"],
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CategoryPage(
                            categoryId: category["id"] as String,
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
          ],
        ),
      ),

      /* ================= BOTTOM NAV ================= */
      floatingActionButton: cartCount == 0
          ? null
          : FloatingActionButton.extended(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CartPage(tableId: widget.tableId),
                ),
              ),
              icon: const Icon(Icons.shopping_bag_outlined),
              label: Text(
                'View cart  ·  $cartCount  ·  INR ${ref.watch(cartTotalProvider)}',
              ),
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          if (index == _currentIndex) return;

          if (index == 1) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => CartPage(tableId: widget.tableId),
              ),
            );
          } else if (index == 2) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ProfilePage(tableId: widget.tableId),
              ),
            );
          }
        },
        destinations: [
          const NavigationDestination(icon: Icon(Icons.home), label: "Home"),
          NavigationDestination(
            icon: cartCount > 0
                ? Badge(
                    label: Text(cartCount.toString()),
                    child: const Icon(Icons.shopping_cart),
                  )
                : const Icon(Icons.shopping_cart),
            label: "Cart",
          ),
          const NavigationDestination(
            icon: Icon(Icons.person),
            label: "Profile",
          ),
        ],
      ),
    );
  }
}

class _SearchResultsShimmer extends StatelessWidget {
  const _SearchResultsShimmer();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Shimmer.fromColors(
      baseColor: colors.surfaceContainerHighest,
      highlightColor: colors.surface,
      child: Column(
        children: List.generate(
          3,
          (index) =>
              const Card(child: SizedBox(height: 72, width: double.infinity)),
        ),
      ),
    );
  }
}

/* ================= CATEGORY CARD ================= */

class _CategoryCard extends StatelessWidget {
  final String title;
  final String image;
  final VoidCallback onTap;

  const _CategoryCard({
    required this.title,
    required this.image,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Material(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        elevation: 1,
        borderRadius: BorderRadius.circular(22),
        child: Column(
          children: [
            Expanded(
              flex: 7,
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(22),
                ),
                child: ProductImage(
                  assetPath: image.startsWith('http') ? null : image,
                  imageUrl: image.startsWith('http') ? image : null,
                  width: double.infinity,
                  height: double.infinity,
                  semanticLabel: title,
                ),
              ),
            ),
            Expanded(
              flex: 3,
              child: Center(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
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
