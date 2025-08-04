import 'package:flutter/material.dart';
import 'package:twist_of_taste/services/database_service.dart';
import 'package:twist_of_taste/services/auth_service.dart';
import 'checkout.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final _dbService = DatabaseService();
  final _authService = AuthService();
  List<Map<String, dynamic>> _cartItems = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadCart();
  }

  Future<void> _loadCart() async {
    final user = await _authService.getUser();
    if (user != null) {
      final items = await _dbService.getCartItems(user.$id);
      setState(() {
        _cartItems = items;
        _loading = false;
      });
    }
  }

  double _getTotal() {
    return _cartItems.fold(0, (sum, item) => sum + (item['price'] as num));
  }

  Future<void> _removeItem(String itemId) async {
    await _dbService.removeFromCart(itemId);
    await _loadCart();
  }

  void _goToCheckout() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CheckoutScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(title: const Text("Your Cart")),
      body: _cartItems.isEmpty
          ? const Center(child: Text("Your cart is empty"))
          : Column(
        children: [
          Expanded(
            child: ListView.builder(
              itemCount: _cartItems.length,
              itemBuilder: (context, index) {
                final item = _cartItems[index];
                return ListTile(
                  leading: Image.network(item['imageUrl'], width: 50),
                  title: Text(item['title']),
                  subtitle: Text("Rs ${item['price']}"),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete),
                    onPressed: () => _removeItem(item['\$id']),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                Text(
                  "Total: Rs ${_getTotal().toStringAsFixed(2)}",
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                ElevatedButton(
                  onPressed: _goToCheckout,
                  child: const Text("Proceed to Checkout"),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }
}
