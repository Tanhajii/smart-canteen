class FoodItem {
  final String id;
  final String name;
  final double price;
  final String category;
  final String? imageUrl;
  final String? description;
  final bool available;
  final int preparationTime;

  FoodItem({
    required this.id,
    required this.name,
    required this.price,
    required this.category,
    this.imageUrl,
    this.description,
    this.available = true,
    this.preparationTime = 10,
  });
}

// Dummy data for the UI
final List<FoodItem> dummyMenu = [
  FoodItem(id: '1', name: 'Masala Dosa', price: 60, category: 'Breakfast'),
  FoodItem(id: '2', name: 'Idli Vada', price: 40, category: 'Breakfast'),
  FoodItem(id: '3', name: 'Veg Thali', price: 100, category: 'Lunch'),
  FoodItem(id: '4', name: 'Chicken Biryani', price: 150, category: 'Lunch'),
  FoodItem(id: '5', name: 'Samosa', price: 15, category: 'Snacks'),
  FoodItem(id: '6', name: 'Cold Coffee', price: 50, category: 'Snacks'),
  FoodItem(id: '7', name: 'Paneer Sandwich', price: 70, category: 'Breakfast'),
  FoodItem(id: '8', name: 'Aloo Paratha', price: 50, category: 'Breakfast'),
];
