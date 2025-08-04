// Appwrite Client Configuration
// Note: Using HTTP requests directly instead of Appwrite SDK to avoid plugin conflicts

class AppwriteClient {
  static const String endpoint = 'https://fra.cloud.appwrite.io/v1';
  static const String projectId = '689062b70023c58f6846';
  static const String databaseId = 'food_delivery_db';
  
  // Collection IDs
  static const String menuItemsCollection = 'menu_items';
  static const String cartItemsCollection = 'cart_items';
  static const String ordersCollection = 'orders';
}

void initAppwrite() {
  // No initialization needed for HTTP-based approach
}
