class Category {
  const Category({
    required this.id,
    required this.title,
    required this.image,
    required this.order,
  });

  final String id;
  final String title;
  final String image;
  final int order;

  factory Category.fromMap(Map<String, dynamic> map, {String? id}) {
    final categoryId = id ?? map['id'];
    final title = map['title'];
    final image = map['image'];
    final order = map['order'];

    if (categoryId is! String || categoryId.trim().isEmpty) {
      throw const FormatException('Category id is missing or invalid.');
    }
    if (title is! String || title.trim().isEmpty) {
      throw const FormatException('Category title is missing or invalid.');
    }
    if (image is! String) {
      throw const FormatException('Category image is missing or invalid.');
    }
    if (order is! num || !order.isFinite || order % 1 != 0) {
      throw const FormatException('Category order must be an integer.');
    }

    return Category(
      id: categoryId,
      title: title,
      image: image,
      order: order.toInt(),
    );
  }

  Map<String, dynamic> toMap() {
    return {'id': id, 'title': title, 'image': image, 'order': order};
  }

  Category copyWith({String? id, String? title, String? image, int? order}) {
    return Category(
      id: id ?? this.id,
      title: title ?? this.title,
      image: image ?? this.image,
      order: order ?? this.order,
    );
  }
}
