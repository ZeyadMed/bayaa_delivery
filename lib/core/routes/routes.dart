class Routes {
  // Talabat driver app (lib/feature). `login` and `home` below are shared.
  static const String otp = '/otp';
  static String orderDetails(int orderId) => '/order/$orderId';

  /// Entry screen: "مندوب تبع محل" or "دليفري حر".
  static const String start = '/start';

  // Freelance driver (دليفري حر)
  static const String freelanceRegister = '/freelance/register';

  /// Routes a freelance account by status: Pending / Rejected screens, or
  /// home when Approved. Also the app start screen in freelance mode.
  static const String freelanceStatus = '/freelance/status';
  static const String freelanceDocuments = '/freelance/documents';
  static const String freelanceSuspended = '/freelance/suspended';

  /// Freelance wallet (Approved accounts).
  static const String freelanceWallet = '/freelance/wallet';

  // Initial routes
  static const String splash = '/';
  static const String welcome = '/welcome';
  static const String cash = '/cash';
  static const String modeSelector = '/mode';

  // Auth routes
  static const String createAccount = '/create-account';
  static const String login = '/login';
  static const String newUserRegistration = '/new-user-registration';
  static const String location = '/location';
  static const String checkMobileNumber = 'check-mobile-number';
  static const String continueRegister = 'continue-register';

  // Main app routes
  static const String bottomNav = '/bottom-nav';
  static const String home = '/home';
  static const String suppliers = '/suppliers';
  static const String wallet = '/wallet';
  static const String cart = '/cart';
  static const String myPurchases = '/my-purchases';
  static const String profile = '/profile';

  // Home routes
  static const String category = '/category';
  static const String itemsOfCategory = '/items-of-category';

  // Cart routes
  static const String payment = '/payment';
  static const String summary = '/summary';

  // Branch routes
  static const String branches = '/branches';
  static const String nowBranch = '/now-branch';

  // Supplier routes
  static const String productionDistribution = '/production-distribution';
  static const String offers = '/offers';

  // Profile drawer routes
  static const String myRequests = '/my-requests';
  static const String salvationists = '/salvationists';
  static const String myProfile = '/my-profile';
  static const String orderBalance = '/bayaaaclient-balance';
  static const String callScreen = '/call-screen';
  static const String facilityType = '/facility-type';
  static const String imageEstablishment = '/image-establishment';

  // Contact routes
  static const String contactUs = '/contact-us';
  static const String productScreen = '/product-screen';
  static const String supplierProducts = '/supplier-products-screen';

  // Talabat (طلبات) routes: TalabatClient account, separate from the Buyer.
  static const String talabatLogin = '/talabat-auth/login';
  static const String talabatOtp = '/talabat-auth/otp';
  static const String talabatWelcome = '/talabat-welcome';
  static const String talabatHome = '/talabat';
  static const String talabatOrders = '/talabat/orders';
  static const String talabatCart = '/talabat/cart';
  static const String talabatAccount = '/talabat/account';
  static const String talabatLocationGate = '/talabat-location';
  static const String talabatAddresses = '/talabat-addresses';
  static const String talabatAddressForm = '/talabat-address-form';
  static const String talabatWallet = '/talabat-wallet';
  static const String talabatCheckout = '/talabat-checkout';
  static String talabatStores(int mainCategoryId) =>
      '/talabat-stores/$mainCategoryId';
  static String talabatStore(int storeId) => '/talabat-store/$storeId';
  static String talabatOrder(int orderId) => '/talabat-order/$orderId';
}
