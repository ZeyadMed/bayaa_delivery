abstract interface class Endpoints {
  static const String baseUrl =
      "http://78.89.159.126:9393/TheOneAPIBayyaa/api/";
  static const String imageBaseUrl =
      "http://78.89.159.126:9393/TheOneAPIBayyaa";
  //auth
  static const String login = "Buyer/login";
  static const String register = "Buyer/register";
  static const String profile = "Buyer/profile";
  static const String categories = "Buyer/categories";
  static const String companies = "Buyer/companies";
  static const String advertisements = "Buyer/advertisements";
  static const String products = "Buyer/search";
  static const String catagoryItem = "Buyer/searchByCategory";
  static const String product = "Buyer/searchByCategory";
  static const String productSupplier = "Buyer/productWithSuppliers";
  static const String addToCart = "Buyer/addToCart";
  static const String getCart = "Buyer/cart";
  static String updateDeviceToken(int buyerId) =>
      "Buyer/updateDeviceToken/$buyerId";
  static const String updateCartQuantity = "Buyer/cart/update-quantity";
  static const String clearCart = "Buyer/clearCart";
  static const String wallet = "Buyer/GetMyWallet";
  static const String checkout = "Buyer/confirmOrder";
  static const String suppliers = "Buyer/getSuppliers";
  static const String sendNotification = "Notification/send";
  static const String myOrders = "Buyer/myOrders";
  static const String stations = "Buyer/getAllDeliveryStation";
  static const String saveOtp = "Otp/save";
  static const String verifyOtp = "Otp/verify";
  static String rateSupplier(int id) => "Buyer/rateSupplier/$id";
  static String removeCartItem(int id) => "Buyer/removeFromCart/$id";
  static String getSupplierById(int id) => "Buyer/supplier/$id";
  static String getSupplierOffers(int id) =>
      "Buyer/supplier/$id/products/offersV2";
  static String getSupplierProducts(int id) => "Buyer/supplier/$id/productsV2";
  static String getSupplierCategories(int id) =>
      "Buyer/supplier/$id/categories";
  static String getSupplierSubCategories(int id) =>
      "Buyer/supplier/$id/subCategories";
  static String cancelOrder(int orderId) => "Buyer/my-orders/$orderId/cancel";
  static String updateQuantities(num myOrderId) =>
      "Buyer/my-orders/$myOrderId/update-item-quantities";
}
