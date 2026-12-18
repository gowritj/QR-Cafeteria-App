import 'package:cloud_firestore/cloud_firestore.dart';

class Product {
  Product({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    this.imageUrl,
    this.assetPath,
    required this.categoryId,
    this.isVeg = false,
    this.spiceLevel,
    this.prepMinutes,
    this.calories,
    List<String> allergens = const [],
    List<String> tags = const [],
    this.rating = 0,
    this.ratingCount = 0,
    this.inStock = true,
    this.isPopular = false,
    List<Map<String, Object?>> addOns = const [],
    this.createdAt,
  }) : allergens = List.unmodifiable(allergens),
       tags = List.unmodifiable(tags),
       addOns = List.unmodifiable(
         addOns.map((addOn) => Map<String, Object?>.unmodifiable(addOn)),
       );

  final String id;
  final String name;
  final String description;
  final int price;
  final String? imageUrl;
  final String? assetPath;
  final String categoryId;
  final bool isVeg;
  final int? spiceLevel;
  final int? prepMinutes;
  final int? calories;
  final List<String> allergens;
  final List<String> tags;
  final double rating;
  final int ratingCount;
  final bool inStock;
  final bool isPopular;
  final List<Map<String, Object?>> addOns;
  final DateTime? createdAt;

  factory Product.fromMap(Map<String, dynamic> map, {String? id}) {
    final productId = id ?? map['id'];
    if (productId is! String || productId.trim().isEmpty) {
      throw const FormatException('Product id is missing or invalid.');
    }

    final categoryId = map['categoryId'] ?? map['category'];
    if (categoryId is! String || categoryId.trim().isEmpty) {
      throw const FormatException('Product categoryId is missing or invalid.');
    }

    return Product(
      id: productId,
      name: _requiredString(map, 'name'),
      description: _optionalString(map, 'description') ?? '',
      price: _integer(map, 'price'),
      imageUrl: _optionalString(map, 'imageUrl'),
      assetPath: _optionalString(map, 'assetPath'),
      categoryId: categoryId,
      isVeg: _boolean(map, 'isVeg', defaultValue: false),
      spiceLevel: _optionalInteger(map, 'spiceLevel'),
      prepMinutes: _optionalInteger(map, 'prepMinutes'),
      calories: _optionalInteger(map, 'calories'),
      allergens: _stringList(map, 'allergens'),
      tags: _stringList(map, 'tags'),
      rating: _number(map, 'rating', defaultValue: 0),
      ratingCount: _integer(map, 'ratingCount', defaultValue: 0),
      inStock: _boolean(map, 'inStock', defaultValue: true),
      isPopular: _boolean(map, 'isPopular', defaultValue: false),
      addOns: _addOnList(map, 'addOns'),
      createdAt: _dateTime(map, 'createdAt'),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'price': price,
      'imageUrl': imageUrl,
      'assetPath': assetPath,
      'categoryId': categoryId,
      'isVeg': isVeg,
      'spiceLevel': spiceLevel,
      'prepMinutes': prepMinutes,
      'calories': calories,
      'allergens': allergens,
      'tags': tags,
      'rating': rating,
      'ratingCount': ratingCount,
      'inStock': inStock,
      'isPopular': isPopular,
      'addOns': addOns
          .map((addOn) => Map<String, Object?>.from(addOn))
          .toList(),
      'createdAt': createdAt == null ? null : Timestamp.fromDate(createdAt!),
    };
  }

  Product copyWith({
    String? id,
    String? name,
    String? description,
    int? price,
    String? imageUrl,
    String? assetPath,
    String? categoryId,
    bool? isVeg,
    int? spiceLevel,
    int? prepMinutes,
    int? calories,
    List<String>? allergens,
    List<String>? tags,
    double? rating,
    int? ratingCount,
    bool? inStock,
    bool? isPopular,
    List<Map<String, Object?>>? addOns,
    DateTime? createdAt,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      imageUrl: imageUrl ?? this.imageUrl,
      assetPath: assetPath ?? this.assetPath,
      categoryId: categoryId ?? this.categoryId,
      isVeg: isVeg ?? this.isVeg,
      spiceLevel: spiceLevel ?? this.spiceLevel,
      prepMinutes: prepMinutes ?? this.prepMinutes,
      calories: calories ?? this.calories,
      allergens: allergens ?? this.allergens,
      tags: tags ?? this.tags,
      rating: rating ?? this.rating,
      ratingCount: ratingCount ?? this.ratingCount,
      inStock: inStock ?? this.inStock,
      isPopular: isPopular ?? this.isPopular,
      addOns: addOns ?? this.addOns,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  static String _requiredString(Map<String, dynamic> map, String field) {
    final value = map[field];
    if (value is String && value.trim().isNotEmpty) return value;
    throw FormatException('Product $field is missing or invalid.');
  }

  static String? _optionalString(Map<String, dynamic> map, String field) {
    final value = map[field];
    if (value == null) return null;
    if (value is String) return value;
    throw FormatException('Product $field must be a string.');
  }

  static int _integer(
    Map<String, dynamic> map,
    String field, {
    int? defaultValue,
  }) {
    final value = map[field];
    if (value == null && defaultValue != null) return defaultValue;
    if (value is num && value.isFinite && value % 1 == 0) return value.toInt();
    throw FormatException('Product $field must be an integer.');
  }

  static int? _optionalInteger(Map<String, dynamic> map, String field) {
    if (map[field] == null) return null;
    return _integer(map, field);
  }

  static double _number(
    Map<String, dynamic> map,
    String field, {
    required double defaultValue,
  }) {
    final value = map[field];
    if (value == null) return defaultValue;
    if (value is num && value.isFinite) return value.toDouble();
    throw FormatException('Product $field must be a number.');
  }

  static bool _boolean(
    Map<String, dynamic> map,
    String field, {
    required bool defaultValue,
  }) {
    final value = map[field];
    if (value == null) return defaultValue;
    if (value is bool) return value;
    throw FormatException('Product $field must be a boolean.');
  }

  static List<String> _stringList(Map<String, dynamic> map, String field) {
    final value = map[field];
    if (value == null) return const [];
    if (value is! List || value.any((item) => item is! String)) {
      throw FormatException('Product $field must be a list of strings.');
    }
    return value.cast<String>();
  }

  static List<Map<String, Object?>> _addOnList(
    Map<String, dynamic> map,
    String field,
  ) {
    final value = map[field];
    if (value == null) return const [];
    if (value is! List || value.any((item) => item is! Map)) {
      throw FormatException('Product $field must be a list of maps.');
    }
    return value
        .map<Map<String, Object?>>(
          (item) => (item as Map).map<String, Object?>(
            (key, value) => MapEntry(key.toString(), value),
          ),
        )
        .toList();
  }

  static DateTime? _dateTime(Map<String, dynamic> map, String field) {
    final value = map[field];
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    throw FormatException('Product $field must be a timestamp.');
  }
}
