import '../../core/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scandine/data/models/cart_item.dart';

class CartNotifier extends Notifier<List<CartItem>> {
  @override
  List<CartItem> build() => [];

  void addItem(
    String name,
    int price,
    String image,
    int qty, {
    String productId = "",
    String note = "",
    List<String> addOns = const [],
  }) {
    if (qty <= 0) return;
    logEvent('add_to_cart');
    final line = CartItem(
      productId: productId,
      note: note,
      addOns: List.unmodifiable(addOns),
      name: name,
      price: price,
      image: image,
      quantity: qty,
    );
    final index = state.indexWhere((item) => item.key == line.key);
    if (index == -1) {
      state = [...state, line];
      return;
    }

    final updated = [...state];
    updated[index] = updated[index].copyWith(
      quantity: updated[index].quantity + qty,
    );
    state = updated;
  }

  void removeItem(String name) {
    state = state.where((item) => item.key != name).toList();
  }

  void increment(String name) {
    final index = state.indexWhere((item) => item.key == name);
    if (index == -1) return;
    final updated = [...state];
    updated[index] = updated[index].copyWith(
      quantity: updated[index].quantity + 1,
    );
    state = updated;
  }

  void decrement(String name) {
    final index = state.indexWhere((item) => item.key == name);
    if (index == -1) return;
    final updated = [...state];
    if (updated[index].quantity <= 1) {
      updated.removeAt(index);
    } else {
      updated[index] = updated[index].copyWith(
        quantity: updated[index].quantity - 1,
      );
    }
    state = updated;
  }

  void clear() {
    state = [];
  }

  void restore(CartItem item, int index) {
    final updated = [...state];
    final existingIndex = updated.indexWhere(
      (existing) => existing.key == item.key,
    );
    if (existingIndex != -1) {
      updated[existingIndex] = updated[existingIndex].copyWith(
        quantity: updated[existingIndex].quantity + item.quantity,
      );
    } else {
      final safeIndex = index.clamp(0, updated.length);
      updated.insert(safeIndex, item);
    }
    state = updated;
  }

  int quantityFor(String name) {
    for (final item in state) {
      if (item.key == name) return item.quantity;
    }
    return 0;
  }

  int get total =>
      state.fold(0, (sum, item) => sum + item.price * item.quantity);

  int get count => state.fold(0, (sum, item) => sum + item.quantity);
}

final cartProvider = NotifierProvider<CartNotifier, List<CartItem>>(
  CartNotifier.new,
);

final cartCountProvider = Provider<int>((ref) {
  final items = ref.watch(cartProvider);
  return items.fold(0, (sum, item) => sum + item.quantity);
});

final cartQuantityProvider = Provider.family<int, String>((ref, name) {
  final items = ref.watch(cartProvider);
  for (final item in items) {
    if (item.key == name) return item.quantity;
  }
  return 0;
});

final cartTotalProvider = Provider<int>((ref) {
  final items = ref.watch(cartProvider);
  return items.fold(0, (sum, item) => sum + item.price * item.quantity);
});
