import 'package:flutter/material.dart';

import '../../services/cart.dart';
import '../../services/session.dart';
import '../profile_screen.dart';
import 'cart_screen.dart';
import 'catalog_screen.dart';
import 'orders_screen.dart';

const _dark = Color(0xFF0B5D4E);

class CustomerHomeScreen extends StatefulWidget {
  const CustomerHomeScreen({super.key, required this.session});

  final Session session;

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: cart,
      builder: (context, _) {
        return Scaffold(
          body: _tab == 1
              ? CartScreen(session: widget.session)
              : _tab == 2
              ? OrdersScreen(session: widget.session)
              : _tab == 3
              ? ProfileScreen(session: widget.session)
              : CatalogScreen(session: widget.session),
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: _tab,
            type: BottomNavigationBarType.fixed,
            selectedItemColor: _dark,
            unselectedItemColor: Colors.grey,
            onTap: (index) => setState(() => _tab = index),
            items: [
              const BottomNavigationBarItem(
                icon: Icon(Icons.storefront_outlined),
                label: 'Katalog',
              ),
              BottomNavigationBarItem(
                icon: _cartIcon(Icons.shopping_cart_outlined),
                label: 'Keranjang',
              ),
              const BottomNavigationBarItem(
                icon: Icon(Icons.receipt_long_outlined),
                label: 'Pesanan',
              ),
              const BottomNavigationBarItem(
                icon: Icon(Icons.person_outline),
                label: 'Profil',
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _cartIcon(IconData icon) {
    final count = cart.count;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Icon(icon),
        if (count > 0)
          Positioned(
            top: -6,
            right: -8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: Colors.red,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
