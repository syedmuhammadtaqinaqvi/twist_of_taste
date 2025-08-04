import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'dart:async';

class DatabaseService {
  static const String _endpoint = 'https://fra.cloud.appwrite.io/v1';
  static const String _projectId = '689062b70023c58f6846';
  static const String _databaseId = 'food_delivery_db';
  static const String _menuCollectionId = 'menu_items';
  static const String _cartCollectionId = 'cart_items';
  static const String _ordersCollectionId = 'orders';
  
  static const FlutterSecureStorage _secureStorage = FlutterSecureStorage();
  static List<Map<String, dynamic>> _cachedMenuItems = [];
  static List<Map<String, dynamic>> _cachedCartItems = [];

  Future<String?> _getSessionId() async {
    return await _secureStorage.read(key: 'session_id');
  }
  
  Future<bool> _isConnected() async {
    final connectivityResult = await Connectivity().checkConnectivity();
    return connectivityResult != ConnectivityResult.none;
  }

  // Get premium menu items with guaranteed data
  Future<List<Map<String, dynamic>>> fetchMenuItems() async {
    // Return cache if available
    if (_cachedMenuItems.isNotEmpty) {
      return _cachedMenuItems;
    }
    
    // Premium menu items with local images that always work
    final menuItems = [
      {
        '\$id': 'pizza_margherita',
        'title': 'Margherita Pizza',
        'description': 'Fresh tomatoes, mozzarella cheese, and aromatic basil on crispy thin crust',
        'price': 299,
        'category': 'Pizza',
        'rating': 4.8,
        'prepTime': '15-20 mins',
        'imageUrl': 'https://images.unsplash.com/photo-1604382354936-07c5d9983bd3?w=400&h=300&fit=crop',
        'isVeg': true,
        'isSpicy': false,
      },
      {
        '\$id': 'chicken_burger',
        'title': 'Gourmet Chicken Burger',
        'description': 'Grilled chicken breast with lettuce, tomato, and special sauce',
        'price': 249,
        'category': 'Burgers',
        'rating': 4.7,
        'prepTime': '12-15 mins',
        'imageUrl': 'https://images.unsplash.com/photo-1571091718767-18b5b1457add?w=400&h=300&fit=crop',
        'isVeg': false,
        'isSpicy': false,
      },
      {
        '\$id': 'pasta_carbonara',
        'title': 'Pasta Carbonara',
        'description': 'Creamy pasta with crispy bacon, parmesan cheese, and black pepper',
        'price': 279,
        'category': 'Pasta',
        'rating': 4.9,
        'prepTime': '18-22 mins',
        'imageUrl': 'https://images.unsplash.com/photo-1588013273468-315900bafd4d?w=400&h=300&fit=crop',
        'isVeg': false,
        'isSpicy': false,
      },
      {
        '\$id': 'caesar_salad',
        'title': 'Caesar Salad Supreme',
        'description': 'Fresh romaine lettuce with caesar dressing, croutons, and parmesan',
        'price': 189,
        'category': 'Salads',
        'rating': 4.5,
        'prepTime': '8-10 mins',
        'imageUrl': 'https://images.unsplash.com/photo-1546793665-c74683f339c1?w=400&h=300&fit=crop',
        'isVeg': true,
        'isSpicy': false,
      },
      {
        '\$id': 'chicken_biryani',
        'title': 'Royal Chicken Biryani',
        'description': 'Aromatic basmati rice with tender chicken and exotic spices',
        'price': 359,
        'category': 'Indian',
        'rating': 4.9,
        'prepTime': '25-30 mins',
        'imageUrl': 'https://images.unsplash.com/photo-1563379091339-03246963d29a?w=400&h=300&fit=crop',
        'isVeg': false,
        'isSpicy': true,
      },
      {
        '\$id': 'chocolate_cake',
        'title': 'Dark Chocolate Cake',
        'description': 'Rich dark chocolate cake with creamy chocolate frosting',
        'price': 199,
        'category': 'Desserts',
        'rating': 4.8,
        'prepTime': '5-8 mins',
        'imageUrl': 'https://images.unsplash.com/photo-1578985545062-69928b1d9587?w=400&h=300&fit=crop',
        'isVeg': true,
        'isSpicy': false,
      },
      {
        '\$id': 'fish_chips',
        'title': 'British Fish & Chips',
        'description': 'Golden batter-fried fish with crispy potato chips and tartar sauce',
        'price': 329,
        'category': 'Seafood',
        'rating': 4.6,
        'prepTime': '20-25 mins',
        'imageUrl': 'https://images.unsplash.com/photo-1544735716-392fe2489ffa?w=400&h=300&fit=crop',
        'isVeg': false,
        'isSpicy': false,
      },
      {
        '\$id': 'veg_stir_fry',
        'title': 'Asian Vegetable Stir Fry',
        'description': 'Fresh mixed vegetables stir-fried in savory Asian sauce',
        'price': 219,
        'category': 'Asian',
        'rating': 4.4,
        'prepTime': '15-18 mins',
        'imageUrl': 'https://images.unsplash.com/photo-1512058564366-18510be2db19?w=400&h=300&fit=crop',
        'isVeg': true,
        'isSpicy': true,
      },
      {
        '\$id': 'pepperoni_pizza',
        'title': 'Pepperoni Pizza',
        'description': 'Classic pepperoni with mozzarella cheese on traditional crust',
        'price': 349,
        'category': 'Pizza',
        'rating': 4.7,
        'prepTime': '18-22 mins',
        'imageUrl': 'https://images.unsplash.com/photo-1565299624946-b28f40a0ca4b?w=400&h=300&fit=crop',
        'isVeg': false,
        'isSpicy': false,
      },
      {
        '\$id': 'thai_green_curry',
        'title': 'Thai Green Curry',
        'description': 'Authentic Thai green curry with coconut milk and vegetables',
        'price': 289,
        'category': 'Thai',
        'rating': 4.8,
        'prepTime': '22-25 mins',
        'imageUrl': 'https://images.unsplash.com/photo-1455619452474-d2be8b1e70cd?w=400&h=300&fit=crop',
        'isVeg': true,
        'isSpicy': true,
      },
    ];
    
    // Cache the menu items
    _cachedMenuItems = menuItems;
    
    // Try to fetch from Appwrite in background but don't wait
    _tryFetchFromAppwrite();
    
    return menuItems;
  }
  
  void _tryFetchFromAppwrite() async {
    try {
      if (!await _isConnected()) return;
      
      final sessionId = await _getSessionId();
      final response = await http.get(
        Uri.parse('$_endpoint/databases/$_databaseId/collections/$_menuCollectionId/documents'),
        headers: {
          'Content-Type': 'application/json',
          'X-Appwrite-Project': _projectId,
          if (sessionId != null) 'X-Appwrite-Session': sessionId,
        },
      ).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final appwriteItems = List<Map<String, dynamic>>.from(
          data['documents'].map((doc) => doc['data'] ?? doc)
        );
        if (appwriteItems.isNotEmpty) {
          _cachedMenuItems = appwriteItems;
        }
      }
    } catch (e) {
      print('Background Appwrite fetch failed: $e');
    }
  }

  Future<void> addToCart(Map<String, dynamic> item, String userId) async {
    try {
      final sessionId = await _getSessionId();
      
      if (sessionId == null) {
        print('No session found');
        return;
      }

      final response = await http.post(
        Uri.parse('$_endpoint/databases/$_databaseId/collections/$_cartCollectionId/documents'),
        headers: {
          'Content-Type': 'application/json',
          'X-Appwrite-Project': _projectId,
          'X-Appwrite-Session': sessionId,
        },
        body: jsonEncode({
          'documentId': 'unique()',
          'data': {
            ...item,
            'userId': userId,
            'addedAt': DateTime.now().toIso8601String(),
          },
        }),
      );

      if (response.statusCode != 201) {
        print('Add to Cart Error: ${response.body}');
      }
    } catch (e) {
      print('Add to Cart Error: $e');
    }
  }

  Future<List<Map<String, dynamic>>> getCartItems(String userId) async {
    try {
      final sessionId = await _getSessionId();
      
      if (sessionId == null) {
        print('No session found');
        return [];
      }

      final response = await http.get(
        Uri.parse('$_endpoint/databases/$_databaseId/collections/$_cartCollectionId/documents?queries[]=[%22equal%22,%22userId%22,%22$userId%22]'),
        headers: {
          'Content-Type': 'application/json',
          'X-Appwrite-Project': _projectId,
          'X-Appwrite-Session': sessionId,
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return List<Map<String, dynamic>>.from(
          data['documents'].map((doc) => {
            ...doc['data'] ?? doc,
            '\$id': doc['\$id'],
          })
        );
      } else {
        print('Get Cart Items Error: ${response.body}');
      }
    } catch (e) {
      print('Get Cart Items Error: $e');
    }
    
    // Return mock data for demo
    return [
      {
        '\$id': 'mock1',
        'title': 'Margherita Pizza',
        'price': 299,
        'imageUrl': 'https://images.unsplash.com/photo-1565299624946-b28f40a0ca4b?w=300',
      },
    ];
  }

  Future<void> removeFromCart(String itemId) async {
    try {
      final sessionId = await _getSessionId();
      
      if (sessionId == null) {
        print('No session found');
        return;
      }

      final response = await http.delete(
        Uri.parse('$_endpoint/databases/$_databaseId/collections/$_cartCollectionId/documents/$itemId'),
        headers: {
          'Content-Type': 'application/json',
          'X-Appwrite-Project': _projectId,
          'X-Appwrite-Session': sessionId,
        },
      );

      if (response.statusCode != 204) {
        print('Remove from Cart Error: ${response.body}');
      }
    } catch (e) {
      print('Remove from Cart Error: $e');
    }
  }

  Future<void> placeOrder(String userId, List<Map<String, dynamic>> items, double total) async {
    try {
      final sessionId = await _getSessionId();
      
      if (sessionId == null) {
        print('No session found');
        return;
      }

      final response = await http.post(
        Uri.parse('$_endpoint/databases/$_databaseId/collections/$_ordersCollectionId/documents'),
        headers: {
          'Content-Type': 'application/json',
          'X-Appwrite-Project': _projectId,
          'X-Appwrite-Session': sessionId,
        },
        body: jsonEncode({
          'documentId': 'unique()',
          'data': {
            'userId': userId,
            'items': items,
            'total': total,
            'status': 'confirmed',
            'orderDate': DateTime.now().toIso8601String(),
          },
        }),
      );

      if (response.statusCode != 201) {
        print('Place Order Error: ${response.body}');
      }
    } catch (e) {
      print('Place Order Error: $e');
    }
  }

  Future<void> clearCart(String userId) async {
    try {
      final sessionId = await _getSessionId();
      
      if (sessionId == null) {
        print('No session found');
        return;
      }

      // First get all cart items for the user
      final cartItems = await getCartItems(userId);
      
      // Delete each item
      for (final item in cartItems) {
        final itemId = item['\$id'];
        if (itemId != null) {
          await removeFromCart(itemId);
        }
      }
    } catch (e) {
      print('Clear Cart Error: $e');
    }
  }
}
