class ShopItem {
  final String id;
  final String name;
  final String? description;
  final int price;
  final String category;
  final String? imageUrl;
  final int? maxPurchases;

  ShopItem({
    required this.id,
    required this.name,
    this.description,
    required this.price,
    required this.category,
    this.imageUrl,
    this.maxPurchases,
  });

  factory ShopItem.fromJson(Map<String, dynamic> json) {
    return ShopItem(
      id: json['id'],
      name: json['name'],
      description: json['description'],
      price: json['price'],
      category: json['category'],
      imageUrl: json['image_url'],
      maxPurchases: json['max_purchases'],
    );
  }
}

class InventoryItem {
  final String id;
  final String userId;
  final String itemId;
  final int quantity;
  final bool isEquipped;
  final String name;
  final String category;
  final String? imageUrl;

  InventoryItem({
    required this.id,
    required this.userId,
    required this.itemId,
    required this.quantity,
    required this.isEquipped,
    required this.name,
    required this.category,
    this.imageUrl,
  });

  factory InventoryItem.fromJson(Map<String, dynamic> json) {
    return InventoryItem(
      id: json['id'],
      userId: json['user_id'],
      itemId: json['item_id'],
      quantity: json['quantity'],
      isEquipped: json['is_equipped'],
      name: json['name'],
      category: json['category'],
      imageUrl: json['image_url'],
    );
  }
}
