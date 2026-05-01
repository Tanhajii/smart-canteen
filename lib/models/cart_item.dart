import 'food_item.dart';

class CartItem {
  final FoodItem foodItem;
  int quantity;
  final bool isReward;

  CartItem({
    required this.foodItem,
    this.quantity = 1,
    this.isReward = false,
  });
  
  double get totalPrice => isReward ? 0 : (foodItem.price * quantity);
}
