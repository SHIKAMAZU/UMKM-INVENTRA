import 'package:flutter/foundation.dart';

class CartItem {
  CartItem({
    required this.productId,
    required this.name,
    required this.price,
    required this.stock,
    required this.quantity,
    this.imageUrl,
  });

  final int productId;
  final String name;
  final double price;
  final int stock;
  final String? imageUrl;
  int quantity;

  double get subtotal => price * quantity;
}

class Cart extends ChangeNotifier {
  final List<CartItem> _items = [];

  List<CartItem> get items => List.unmodifiable(_items);
  bool get isEmpty => _items.isEmpty;
  int get count => _items.fold(0, (sum, item) => sum + item.quantity);
  double get total =>
      _items.fold(0, (sum, item) => sum + item.subtotal);

  void add(CartItem item) {
    final existing = _items
        .where((entry) => entry.productId == item.productId)
        .toList();
    if (existing.isEmpty) {
      _items.add(item);
    } else {
      final next = existing.first.quantity + item.quantity;
      existing.first.quantity =
          next > existing.first.stock ? existing.first.stock : next;
    }
    notifyListeners();
  }

  void setQuantity(int productId, int quantity) {
    for (final item in _items) {
      if (item.productId == productId) {
        item.quantity = quantity.clamp(1, item.stock);
        break;
      }
    }
    notifyListeners();
  }

  void remove(int productId) {
    _items.removeWhere((item) => item.productId == productId);
    notifyListeners();
  }

  void clear() {
    _items.clear();
    notifyListeners();
  }
}

final cart = Cart();
