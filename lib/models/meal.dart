class Meal {
  final String id;
  final String title;
  final String description;
  final double price;
  final int? itemId; // menu_items.item_id in the database
  final int? restaurantId;
  final String category;

  Meal({
    required this.id,
    required this.title,
    required this.description,
    required this.price,
    this.itemId,
    this.restaurantId,
    this.category = '',
  });

  factory Meal.fromJson(Map<String, dynamic> json) => Meal(
        id: '${json['item_id']}',
        itemId: json['item_id'] as int?,
        restaurantId: json['restaurant_id'] as int?,
        title: (json['name'] ?? '').toString(),
        description: (json['description'] ?? json['category'] ?? '').toString(),
        category: (json['category'] ?? '').toString(),
        price: (json['price'] as num?)?.toDouble() ?? 0,
      );
}
