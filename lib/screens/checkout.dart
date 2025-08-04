import 'package:flutter/material.dart';
import 'package:twist_of_taste/services/database_service.dart';
import 'package:twist_of_taste/services/auth_service.dart';
import 'order_status.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _dbService = DatabaseService();
  final _authService = AuthService();

  bool _isLoading = false;

  Future<void> _placeOrder() async {
    setState(() => _isLoading = true);

    final user = await _authService.getUser();
    if (user != null) {
      final cartItems = await _dbService.getCartItems(user.$id);

      if (cartItems.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Cart is empty.")),
        );
        setState(() => _isLoading = false);
        return;
      }

      final total = cartItems.fold(0.0, (sum, item) => sum + (item['price'] as num));

      await _dbService.placeOrder(user.$id, cartItems, total);
      await _dbService.clearCart(user.$id);

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const OrderStatusScreen(),
        ),
      );
    }

    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Checkout")),
      body: Center(
        child: _isLoading
            ? const CircularProgressIndicator()
            : ElevatedButton(
          onPressed: _placeOrder,
          child: const Text("Place Order"),
        ),
      ),
    );
  }
}
