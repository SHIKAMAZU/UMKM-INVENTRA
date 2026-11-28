import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  Map<String, dynamic> toJson() => {
    'productId': productId,
    'name': name,
    'price': price,
    'stock': stock,
    'quantity': quantity,
    'imageUrl': imageUrl,
  };

  factory CartItem.fromJson(Map<String, dynamic> json) => CartItem(
    productId: (json['productId'] as num).toInt(),
    name: '${json['name']}',
    price: (json['price'] as num).toDouble(),
    stock: (json['stock'] as num).toInt(),
    quantity: (json['quantity'] as num).toInt(),
    imageUrl: json['imageUrl'] as String?,
  );
}

class Cart extends ChangeNotifier {
  static const _storageKey = 'cart_items_v1';

  final List<CartItem> _items = [];

  List<CartItem> get items => List.unmodifiable(_items);
  bool get isEmpty => _items.isEmpty;
  int get count => _items.fold(0, (sum, item) => sum + item.quantity);
  double get total =>
      _items.fold(0, (sum, item) => sum + item.subtotal);

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null || raw.isEmpty) return;

      final decoded = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
      _items
        ..clear()
        ..addAll(decoded.map(CartItem.fromJson));
      notifyListeners();
    } catch (_) {
      // data rusak/format lama diabaikan
    }
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _storageKey,
        jsonEncode(_items.map((item) => item.toJson()).toList()),
      );
    } catch (_) {
      // gagal menyimpan bukan kegagalan fatal
    }
  }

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
    _persist();
  }

  void setQuantity(int productId, int quantity) {
    for (final item in _items) {
      if (item.productId == productId) {
        item.quantity = quantity.clamp(1, item.stock);
        break;
      }
    }
    notifyListeners();
    _persist();
  }

  void remove(int productId) {
    _items.removeWhere((item) => item.productId == productId);
    notifyListeners();
    _persist();
  }

  void clear() {
    _items.clear();
    notifyListeners();
    _persist();
  }
}

final cart = Cart();
