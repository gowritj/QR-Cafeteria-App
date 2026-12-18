import 'dart:convert';

class CartItem {
  const CartItem({
    required this.name,
    required this.price,
    required this.image,
    this.productId = '',
    this.note = '',
    this.addOns = const [],
    this.quantity = 1,
  });

  final String name;
  final int price;
  final String image;
  final int quantity;
  final String productId, note;
  final List<String> addOns;
  String get key => productId.isEmpty
      ? name
      : note.isEmpty && addOns.isEmpty
      ? productId
      : jsonEncode([productId, note, addOns]);
  String get label => [name, ...addOns, if (note.isNotEmpty) note].join('\n');

  factory CartItem.fromMap(Map<String, dynamic> map) {
    final name = map['name'];
    final image = map['image'];
    if (name is! String || image is! String) {
      throw const FormatException('Cart item name and image must be strings.');
    }

    return CartItem(
      productId: map['productId'] ?? '',
      note: map['note'] ?? '',
      addOns: List<String>.from(map['addOns'] ?? []),
      name: name,
      price: _integer(map, 'price'),
      image: image,
      quantity: _integer(map, 'quantity'),
    );
  }

  Map<String, Object> toMap() => {
    if (productId.isNotEmpty) 'productId': productId,
    if (note.isNotEmpty) 'note': note,
    if (addOns.isNotEmpty) 'addOns': addOns,
    'name': name,
    'price': price,
    'image': image,
    'quantity': quantity,
  };

  CartItem copyWith({String? name, int? price, String? image, int? quantity}) {
    return CartItem(
      productId: productId,
      note: note,
      addOns: addOns,
      name: name ?? this.name,
      price: price ?? this.price,
      image: image ?? this.image,
      quantity: quantity ?? this.quantity,
    );
  }

  static int _integer(Map<String, dynamic> map, String field) {
    final value = map[field];
    if (value is num && value.isFinite && value % 1 == 0) {
      return value.toInt();
    }
    throw FormatException('Cart item $field must be an integer.');
  }
}
