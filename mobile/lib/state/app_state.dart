import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/localization/app_strings.dart';
import '../data/models/address.dart';
import '../data/models/cart_item.dart';
import '../data/models/category.dart';
import '../data/models/product.dart';
import '../data/models/product_review.dart';
import '../data/models/user_profile.dart';
import '../data/repositories/catalog_repository.dart';
import '../data/services/api_client.dart';

enum CatalogSort { popular, priceLow, priceHigh, rating }

enum PriceFilter { all, under150, mid150To300, above300 }

class QrisCheckoutSession {
  final String orderId;
  final String orderNumber;
  final int amount;
  final String qrisPayload;
  final DateTime expiresAt;
  final String status;
  final bool isMock;
  final String courierCode;
  final List<String> productIds;

  const QrisCheckoutSession({
    required this.orderId,
    required this.orderNumber,
    required this.amount,
    required this.qrisPayload,
    required this.expiresAt,
    required this.status,
    required this.isMock,
    required this.courierCode,
    this.productIds = const [],
  });
}

/// Central application state managing language, auth, catalog filters,
/// wishlist, addresses, and persistent shopping cart.
class AppState extends ChangeNotifier {
  static const _keyLang = 'rw_language';
  static const _keyCart = 'rw_cart_items';
  static const _keyWishlist = 'rw_wishlist_ids';
  static const _keyAddresses = 'rw_addresses';
  static const _keyOnboarded = 'rw_onboarded';
  static const _keyLoggedIn = 'rw_logged_in';
  static const _keyPurchasedProducts = 'rw_purchased_products';
  static const _keyProductReviews = 'rw_product_reviews';
  static const double maxReviewVideoDurationSeconds = 10.0;

  final ApiClient api = ApiClient();
  SharedPreferences? _prefs;

  AppLanguage _language = AppLanguage.id;
  bool _hasCompletedOnboarding = false;
  UserProfile _user = UserProfile.demoCustomer;
  bool _isLoggedIn = false;
  int _currentTabIndex = 0;

  // Catalog state
  String _searchQuery = '';
  String _selectedCategoryId = 'all';
  PriceFilter _priceFilter = PriceFilter.all;
  CatalogSort _sortOrder = CatalogSort.popular;
  final Set<String> _wishlistIds = {'rw-edp-01', 'rw-set-01'};
  bool _isCatalogLoading = false;
  String? _catalogError;

  // Cart state
  List<CartItem> _cartItems = [];
  String? _appliedVoucherCode;
  int _voucherDiscountAmount = 0;
  bool _useRewardPoints = false;
  bool _notificationsEnabled = true;

  // Purchases & Product Reviews state
  final Set<String> _purchasedProductIds = {};
  final Map<String, List<ProductReview>> _reviewsByProduct = {};
  final Map<String, int> _extraReviewCountByProduct = {};
  final Map<String, double> _ratingOverrideByProduct = {};

  // Addresses state
  List<UserAddress> _addresses = [
    const UserAddress(
      id: 'addr-demo-1',
      recipientName: 'Nadia Putri',
      phone: '+62 812-8490-3210',
      province: 'DKI Jakarta',
      city: 'Jakarta Selatan',
      district: 'Mampang Prapatan',
      subdistrict: 'Bangka',
      postalCode: '12730',
      addressDetail: 'Jl. Kemang Raya No. 28',
      landmark: 'Dekat Taman Kemang',
      isPrimary: true,
    ),
  ];

  AppLanguage get language => _language;
  AppStrings get strings => AppStrings(_language);
  bool get isId => _language == AppLanguage.id;
  bool get hasCompletedOnboarding => _hasCompletedOnboarding;
  UserProfile get user => _user;
  bool get isLoggedIn => _isLoggedIn;
  int get currentTabIndex => _currentTabIndex;

  List<ProductCategory> get categories => CatalogRepository.categories;
  List<Product> get allProducts => CatalogRepository.products;
  String get searchQuery => _searchQuery;
  String get selectedCategoryId => _selectedCategoryId;
  PriceFilter get priceFilter => _priceFilter;
  CatalogSort get sortOrder => _sortOrder;
  Set<String> get wishlistIds => Set.unmodifiable(_wishlistIds);
  bool get isCatalogLoading => _isCatalogLoading;
  String? get catalogError => _catalogError;

  List<CartItem> get cartItems => List.unmodifiable(_cartItems);
  int get totalCartItemCount =>
      _cartItems.fold(0, (sum, item) => sum + item.quantity);
  String? get appliedVoucherCode => _appliedVoucherCode;
  int get voucherDiscountAmount => _voucherDiscountAmount;
  bool get useRewardPoints => _useRewardPoints;
  bool get notificationsEnabled => _notificationsEnabled;
  List<UserAddress> get addresses => List.unmodifiable(_addresses);
  UserAddress? get primaryAddress {
    if (_addresses.isEmpty) return null;
    return _addresses.firstWhere(
      (a) => a.isPrimary,
      orElse: () => _addresses.first,
    );
  }

  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();

    final savedLang = _prefs?.getString(_keyLang);
    if (savedLang == 'en') {
      _language = AppLanguage.en;
    } else {
      _language = AppLanguage.id;
    }

    _hasCompletedOnboarding = _prefs?.getBool(_keyOnboarded) ?? false;
    _isLoggedIn = _prefs?.getBool(_keyLoggedIn) ?? false;
    if (!_isLoggedIn) {
      _user = UserProfile.demoCustomer;
    }

    final savedWishlist = _prefs?.getStringList(_keyWishlist);
    if (savedWishlist != null) {
      _wishlistIds
        ..clear()
        ..addAll(savedWishlist);
    }

    final savedCartRaw = _prefs?.getString(_keyCart);
    if (savedCartRaw != null && savedCartRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(savedCartRaw) as List<dynamic>;
        _cartItems = decoded
            .map((e) => CartItem.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        _cartItems = [];
      }
    }

    final savedAddressesRaw = _prefs?.getString(_keyAddresses);
    if (savedAddressesRaw != null && savedAddressesRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(savedAddressesRaw) as List<dynamic>;
        final parsed = decoded
            .map((e) => UserAddress.fromJson(e as Map<String, dynamic>))
            .toList();
        if (parsed.isNotEmpty) {
          _addresses = parsed;
        }
      } catch (_) {}
    }

    final savedPurchased = _prefs?.getStringList(_keyPurchasedProducts);
    if (savedPurchased != null) {
      _purchasedProductIds
        ..clear()
        ..addAll(savedPurchased);
    } else if (_isLoggedIn) {
      _purchasedProductIds.addAll(['rw-edp-01', 'rw-dif-01']);
    }

    _seedDefaultReviews();
    final savedReviewsRaw = _prefs?.getString(_keyProductReviews);
    if (savedReviewsRaw != null && savedReviewsRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(savedReviewsRaw) as Map<String, dynamic>;
        for (final entry in decoded.entries) {
          final list = (entry.value as List<dynamic>)
              .map((e) => ProductReview.fromJson(e as Map<String, dynamic>))
              .toList();
          if (list.isNotEmpty) {
            final existingIds =
                (_reviewsByProduct[entry.key] ?? const <ProductReview>[])
                    .map((r) => r.id)
                    .toSet();
            final merged = <ProductReview>[
              ...list.where((r) => !existingIds.contains(r.id)),
              ...(_reviewsByProduct[entry.key] ?? const <ProductReview>[]),
            ];
            merged.sort((a, b) => b.createdAt.compareTo(a.createdAt));
            _reviewsByProduct[entry.key] = merged;
            final userAddedCount =
                list.where((r) => !r.id.startsWith('seed-')).length;
            if (userAddedCount > 0) {
              _extraReviewCountByProduct[entry.key] = userAddedCount;
            }
          }
        }
      } catch (_) {}
    }

    notifyListeners();
  }

  // Language
  Future<void> setLanguage(AppLanguage lang) async {
    if (_language == lang) return;
    _language = lang;
    await _prefs?.setString(_keyLang, lang == AppLanguage.en ? 'en' : 'id');
    notifyListeners();
  }

  // Navigation
  void setTab(int index) {
    if (_currentTabIndex == index) return;
    _currentTabIndex = index;
    notifyListeners();
  }

  // Auth & Onboarding
  Future<void> completeOnboarding() async {
    _hasCompletedOnboarding = true;
    await _prefs?.setBool(_keyOnboarded, true);
    notifyListeners();
  }

  Future<void> signInDemo({String? name, String? email, String? phone}) async {
    _isLoggedIn = true;
    _hasCompletedOnboarding = true;
    _user = UserProfile(
      name: (name != null && name.trim().isNotEmpty)
          ? name.trim()
          : UserProfile.demoCustomer.name,
      email: (email != null && email.trim().isNotEmpty)
          ? email.trim()
          : UserProfile.demoCustomer.email,
      phone: (phone != null && phone.trim().isNotEmpty)
          ? phone.trim()
          : UserProfile.demoCustomer.phone,
      membershipId: UserProfile.demoCustomer.membershipId,
      membershipTier: UserProfile.demoCustomer.membershipTier,
      rewardPoints: UserProfile.demoCustomer.rewardPoints,
      totalOrders: UserProfile.demoCustomer.totalOrders,
    );
    await _prefs?.setBool(_keyOnboarded, true);
    await _prefs?.setBool(_keyLoggedIn, true);
    if (_purchasedProductIds.isEmpty) {
      _purchasedProductIds.addAll(['rw-edp-01', 'rw-dif-01']);
      await _prefs?.setStringList(
        _keyPurchasedProducts,
        _purchasedProductIds.toList(),
      );
    }
    notifyListeners();
  }

  Future<void> continueAsGuest() async {
    _isLoggedIn = false;
    _hasCompletedOnboarding = true;
    _user = UserProfile.guestCustomer;
    await _prefs?.setBool(_keyOnboarded, true);
    await _prefs?.setBool(_keyLoggedIn, false);
    notifyListeners();
  }

  Future<void> logout() async {
    _isLoggedIn = false;
    _user = UserProfile.guestCustomer;
    _currentTabIndex = 0;
    await _prefs?.setBool(_keyLoggedIn, false);
    notifyListeners();
  }

  void toggleNotifications(bool value) {
    _notificationsEnabled = value;
    notifyListeners();
  }

  // Catalog filtering
  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void selectCategory(String categoryId) {
    _selectedCategoryId = categoryId;
    notifyListeners();
  }

  void setPriceFilter(PriceFilter filter) {
    _priceFilter = filter;
    notifyListeners();
  }

  void setSortOrder(CatalogSort sort) {
    _sortOrder = sort;
    notifyListeners();
  }

  void resetFilters() {
    _searchQuery = '';
    _selectedCategoryId = 'all';
    _priceFilter = PriceFilter.all;
    _sortOrder = CatalogSort.popular;
    notifyListeners();
  }

  Future<void> refreshCatalog() async {
    _isCatalogLoading = true;
    _catalogError = null;
    notifyListeners();
    await Future<void>.delayed(const Duration(milliseconds: 350));
    _isCatalogLoading = false;
    notifyListeners();
  }

  List<Product> get filteredProducts {
    final query = _searchQuery.trim().toLowerCase();
    final items = CatalogRepository.products.where((p) {
      if (_selectedCategoryId != 'all' && p.categoryId != _selectedCategoryId) {
        return false;
      }
      if (query.isNotEmpty) {
        final matchId = p.nameId.toLowerCase().contains(query) ||
            p.subtitleId.toLowerCase().contains(query);
        final matchEn = p.nameEn.toLowerCase().contains(query) ||
            p.subtitleEn.toLowerCase().contains(query);
        if (!matchId && !matchEn) return false;
      }
      switch (_priceFilter) {
        case PriceFilter.all:
          break;
        case PriceFilter.under150:
          if (p.price >= 150000) return false;
        case PriceFilter.mid150To300:
          if (p.price < 150000 || p.price > 300000) return false;
        case PriceFilter.above300:
          if (p.price <= 300000) return false;
      }
      return true;
    }).toList();

    switch (_sortOrder) {
      case CatalogSort.popular:
        items.sort((a, b) => b.reviewCount.compareTo(a.reviewCount));
      case CatalogSort.priceLow:
        items.sort((a, b) => a.price.compareTo(b.price));
      case CatalogSort.priceHigh:
        items.sort((a, b) => b.price.compareTo(a.price));
      case CatalogSort.rating:
        items.sort((a, b) => b.rating.compareTo(a.rating));
    }
    return items;
  }

  List<Product> get popularProducts =>
      CatalogRepository.products.where((p) => p.isPopular).toList();

  List<Product> get bestSellerProducts =>
      CatalogRepository.products.where((p) => p.isBestSeller).toList();

  List<Product> get newArrivalProducts =>
      CatalogRepository.products.where((p) => p.isNewArrival).toList();

  List<Product> get recommendedProducts =>
      CatalogRepository.products.where((p) => p.isRecommended).toList();

  List<Product> relatedProductsFor(Product product) {
    return CatalogRepository.products
        .where((p) => p.id != product.id)
        .take(4)
        .toList();
  }

  // Wishlist
  bool isWishlisted(String productId) => _wishlistIds.contains(productId);

  Future<void> toggleWishlist(String productId) async {
    if (_wishlistIds.contains(productId)) {
      _wishlistIds.remove(productId);
    } else {
      _wishlistIds.add(productId);
    }
    await _prefs?.setStringList(_keyWishlist, _wishlistIds.toList());
    notifyListeners();
  }

  // Shopping Cart
  Future<void> addToCart(
    Product product,
    ProductVariant variant, {
    int quantity = 1,
  }) async {
    final index = _cartItems.indexWhere(
      (item) => item.productId == product.id && item.variantId == variant.id,
    );

    if (index >= 0) {
      final existing = _cartItems[index];
      final nextQty = (existing.quantity + quantity).clamp(1, variant.stock);
      _cartItems[index] = existing.copyWith(quantity: nextQty, isSelected: true);
    } else {
      _cartItems.add(
        CartItem(
          productId: product.id,
          variantId: variant.id,
          variantLabel: variant.label,
          titleId: product.nameId,
          titleEn: product.nameEn,
          imageAsset: product.imageAssets.first,
          unitPrice: variant.price,
          originalUnitPrice: variant.originalPrice,
          rewardPointsPerUnit: product.rewardPoints,
          quantity: quantity.clamp(1, variant.stock),
          isSelected: true,
        ),
      );
    }
    _recalculateVoucher();
    await _persistCart();
    notifyListeners();
  }

  Future<void> updateCartQuantity(
    String productId,
    String variantId,
    int nextQuantity,
  ) async {
    final index = _cartItems.indexWhere(
      (item) => item.productId == productId && item.variantId == variantId,
    );
    if (index < 0) return;

    if (nextQuantity <= 0) {
      _cartItems.removeAt(index);
    } else {
      _cartItems[index] = _cartItems[index].copyWith(quantity: nextQuantity);
    }
    _recalculateVoucher();
    await _persistCart();
    notifyListeners();
  }

  Future<void> toggleCartItemSelected(String productId, String variantId) async {
    final index = _cartItems.indexWhere(
      (item) => item.productId == productId && item.variantId == variantId,
    );
    if (index < 0) return;
    _cartItems[index] = _cartItems[index].copyWith(
      isSelected: !_cartItems[index].isSelected,
    );
    _recalculateVoucher();
    await _persistCart();
    notifyListeners();
  }

  bool get areAllCartItemsSelected =>
      _cartItems.isNotEmpty && _cartItems.every((i) => i.isSelected);

  Future<void> toggleSelectAllCart(bool selectAll) async {
    _cartItems = _cartItems
        .map((item) => item.copyWith(isSelected: selectAll))
        .toList();
    _recalculateVoucher();
    await _persistCart();
    notifyListeners();
  }

  Future<void> removeCartItem(String productId, String variantId) async {
    _cartItems.removeWhere(
      (item) => item.productId == productId && item.variantId == variantId,
    );
    _recalculateVoucher();
    await _persistCart();
    notifyListeners();
  }

  Future<void> clearSelectedCartItems() async {
    _cartItems.removeWhere((item) => item.isSelected);
    _recalculateVoucher();
    await _persistCart();
    notifyListeners();
  }

  // Cart Calculations
  List<CartItem> get selectedCartItems =>
      _cartItems.where((item) => item.isSelected).toList();

  int get cartSubtotal =>
      selectedCartItems.fold(0, (sum, item) => sum + item.lineTotal);

  int get estimatedShippingCost {
    if (selectedCartItems.isEmpty) return 0;
    // Free delivery over Rp 250.000
    if (cartSubtotal >= 250000) return 0;
    return 18000;
  }

  int get maxRedeemablePointsValue {
    if (user.isGuest || user.rewardPoints <= 0) return 0;
    // 1 point = Rp 50, capped at 30% of subtotal
    final rawValue = user.rewardPoints * 50;
    final cap = (cartSubtotal * 0.3).round();
    return rawValue > cap ? cap : rawValue;
  }

  int get appliedPointsDiscount =>
      _useRewardPoints ? maxRedeemablePointsValue : 0;

  int get cartTotal {
    final total =
        cartSubtotal - _voucherDiscountAmount - appliedPointsDiscount + estimatedShippingCost;
    return total < 0 ? 0 : total;
  }

  int get estimatedEarnedPoints => selectedCartItems.fold(
        0,
        (sum, item) => sum + (item.rewardPointsPerUnit * item.quantity),
      );

  bool applyVoucher(String code) {
    final normalized = code.trim().toUpperCase();
    if (normalized == 'WANGI15') {
      _appliedVoucherCode = normalized;
      _recalculateVoucher();
      notifyListeners();
      return true;
    }
    if (normalized == 'HEMAT25K' && cartSubtotal >= 150000) {
      _appliedVoucherCode = normalized;
      _recalculateVoucher();
      notifyListeners();
      return true;
    }
    return false;
  }

  void removeVoucher() {
    _appliedVoucherCode = null;
    _voucherDiscountAmount = 0;
    notifyListeners();
  }

  void toggleUseRewardPoints(bool enabled) {
    _useRewardPoints = enabled;
    notifyListeners();
  }

  void _recalculateVoucher() {
    if (_appliedVoucherCode == 'WANGI15') {
      _voucherDiscountAmount = (cartSubtotal * 0.15).round();
    } else if (_appliedVoucherCode == 'HEMAT25K' && cartSubtotal >= 150000) {
      _voucherDiscountAmount = 25000;
    } else {
      _appliedVoucherCode = null;
      _voucherDiscountAmount = 0;
    }
  }

  Future<void> _persistCart() async {
    final encoded = jsonEncode(_cartItems.map((e) => e.toJson()).toList());
    await _prefs?.setString(_keyCart, encoded);
  }

  // Address Management
  Future<void> addOrUpdateAddress(UserAddress address) async {
    final idx = _addresses.indexWhere((a) => a.id == address.id);
    if (address.isPrimary || _addresses.isEmpty) {
      _addresses = _addresses.map((a) => a.copyWith(isPrimary: false)).toList();
    }
    if (idx >= 0) {
      _addresses[idx] = address;
    } else {
      _addresses.add(
        address.copyWith(isPrimary: address.isPrimary || _addresses.isEmpty),
      );
    }
    await _persistAddresses();
    notifyListeners();
  }

  Future<void> setPrimaryAddress(String id) async {
    _addresses = _addresses
        .map((a) => a.copyWith(isPrimary: a.id == id))
        .toList();
    await _persistAddresses();
    notifyListeners();
  }

  Future<void> deleteAddress(String id) async {
    _addresses.removeWhere((a) => a.id == id);
    if (_addresses.isNotEmpty && !_addresses.any((a) => a.isPrimary)) {
      _addresses[0] = _addresses[0].copyWith(isPrimary: true);
    }
    await _persistAddresses();
    notifyListeners();
  }

  Future<void> _persistAddresses() async {
    final encoded = jsonEncode(_addresses.map((e) => e.toJson()).toList());
    await _prefs?.setString(_keyAddresses, encoded);
  }

  // Checkout & QRIS Session (Live API when configured + authenticated, else Development Mock Preview)
  Future<QrisCheckoutSession> createQrisCheckout({
    required String addressId,
    required String courierCode,
  }) async {
    final purchasedIds =
        selectedCartItems.map((item) => item.productId).toSet().toList();

    if (api.isEnabled && api.accessToken != null) {
      final orderRes = await api.post(
        '/api/v1/orders',
        idempotencyKey: 'rw-mob-${DateTime.now().millisecondsSinceEpoch}',
        body: {
          'addressId': addressId,
          'courierCode': courierCode,
          'voucherCode': _appliedVoucherCode,
          'useRewardPoints': _useRewardPoints,
        },
      );
      final order = orderRes['order'] as Map<String, dynamic>;
      final orderId = order['id'].toString();
      final qrisRes = await api.post(
        '/api/v1/payments/qris',
        body: {'orderId': orderId},
      );
      final payment = qrisRes['payment'] as Map<String, dynamic>;
      return QrisCheckoutSession(
        orderId: orderId,
        orderNumber: order['order_number'].toString(),
        amount: (payment['amount'] as num).toInt(),
        qrisPayload: payment['qris_payload'].toString(),
        expiresAt: DateTime.parse(payment['expires_at'].toString()),
        status: payment['status'].toString(),
        isMock: payment['is_mock'] == true,
        courierCode: courierCode,
        productIds: purchasedIds,
      );
    }

    final now = DateTime.now();
    final orderNumber = 'RW-${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}-${now.millisecondsSinceEpoch % 9000 + 1000}';
    final amount = cartTotal;
    return QrisCheckoutSession(
      orderId: 'mock-$orderNumber',
      orderNumber: orderNumber,
      amount: amount,
      qrisPayload:
          '00020101021226580014ID.CO.QRIS.DEV0118RIANA-WANGI-MOCK520459995303360540${amount}5802ID5911RIANA WANGI6007JAKARTA62180114${orderNumber}6304MOCK',
      expiresAt: now.add(const Duration(minutes: 15)),
      status: 'PENDING',
      isMock: true,
      courierCode: courierCode,
      productIds: purchasedIds,
    );
  }

  // Product Reviews & Verified Purchases
  bool hasPurchasedProduct(String productId) =>
      _purchasedProductIds.contains(productId);

  bool hasReviewedProduct(String productId) {
    final reviews = _reviewsByProduct[productId] ?? const [];
    return reviews.any((r) => !r.id.startsWith('seed-') && r.authorName == user.name);
  }

  bool canReviewProduct(String productId) =>
      hasPurchasedProduct(productId) && !hasReviewedProduct(productId);

  List<ProductReview> reviewsForProduct(String productId) =>
      List.unmodifiable(_reviewsByProduct[productId] ?? const []);

  double averageRatingFor(Product product) {
    final override = _ratingOverrideByProduct[product.id];
    if (override != null) return override;
    final list = _reviewsByProduct[product.id] ?? const [];
    final userAdded = list.where((r) => !r.id.startsWith('seed-')).toList();
    if (userAdded.isEmpty) return product.rating;
    final baseTotal = product.rating * product.reviewCount;
    final extraSum = userAdded.fold<int>(0, (s, r) => s + r.rating);
    return double.parse(
      ((baseTotal + extraSum) / (product.reviewCount + userAdded.length))
          .toStringAsFixed(1),
    );
  }

  int reviewCountFor(Product product) {
    final extra = _extraReviewCountByProduct[product.id] ?? 0;
    return product.reviewCount + extra;
  }

  Future<void> recordPurchasedProducts(List<String> productIds) async {
    if (productIds.isEmpty) return;
    _purchasedProductIds.addAll(productIds);
    await _prefs?.setStringList(
      _keyPurchasedProducts,
      _purchasedProductIds.toList(),
    );
    notifyListeners();
  }

  Future<void> fetchProductReviews(String productId) async {
    if (!api.isEnabled) return;
    try {
      final res = await api.get('/api/v1/products/$productId/reviews');
      final rawList = res['reviews'] as List<dynamic>? ?? const [];
      final remote = rawList
          .map((e) => ProductReview.fromJson(e as Map<String, dynamic>))
          .toList();
      if (remote.isNotEmpty) {
        _reviewsByProduct[productId] = remote;
      }
      final avg = (res['averageRating'] as num?)?.toDouble();
      if (avg != null) {
        _ratingOverrideByProduct[productId] = avg;
      }
      if (api.accessToken != null) {
        final elig =
            await api.get('/api/v1/products/$productId/reviews/eligibility');
        if (elig['hasPurchased'] == true) {
          _purchasedProductIds.add(productId);
        }
      }
      notifyListeners();
    } catch (_) {
      // Keep local reviews gracefully if backend is unreachable
    }
  }

  Future<void> submitProductReview({
    required String productId,
    required int rating,
    required String comment,
    List<ReviewMediaItem> media = const [],
  }) async {
    if (!hasPurchasedProduct(productId)) {
      throw StateError('PURCHASE_REQUIRED');
    }
    for (final item in media) {
      if (item.isVideo &&
          (item.durationSeconds == null ||
              item.durationSeconds! <= 0 ||
              item.durationSeconds! > maxReviewVideoDurationSeconds)) {
        throw ArgumentError('VIDEO_DURATION_EXCEEDED');
      }
    }

    if (api.isEnabled && api.accessToken != null) {
      final uploadedMedia = <Map<String, dynamic>>[];
      for (final item in media) {
        if (item.base64Data != null && item.base64Data!.isNotEmpty) {
          final uploadRes = await api.post(
            '/api/v1/reviews/media',
            body: {
              'fileName': '${item.id}.${item.isVideo ? 'mp4' : 'jpg'}',
              'mimeType':
                  item.mimeType ?? (item.isVideo ? 'video/mp4' : 'image/jpeg'),
              'dataBase64': item.base64Data,
              if (item.isVideo) 'durationSeconds': item.durationSeconds,
            },
          );
          uploadedMedia.add(uploadRes['media'] as Map<String, dynamic>);
        } else {
          uploadedMedia.add(item.toJson());
        }
      }

      final res = await api.post(
        '/api/v1/products/$productId/reviews',
        body: {
          'rating': rating,
          'comment': comment.trim(),
          'media': uploadedMedia,
        },
      );
      final created =
          ProductReview.fromJson(res['review'] as Map<String, dynamic>);
      final list = List<ProductReview>.from(_reviewsByProduct[productId] ?? []);
      list.insert(0, created);
      _reviewsByProduct[productId] = list;
      final avg = (res['productRating'] as num?)?.toDouble();
      if (avg != null) _ratingOverrideByProduct[productId] = avg;
      notifyListeners();
      return;
    }

    final review = ProductReview(
      id: 'rev-${DateTime.now().millisecondsSinceEpoch}',
      productId: productId,
      authorName: user.name,
      rating: rating.clamp(1, 5),
      comment: comment.trim(),
      verifiedPurchase: true,
      media: media,
      createdAt: DateTime.now(),
    );

    final list = List<ProductReview>.from(_reviewsByProduct[productId] ?? []);
    list.insert(0, review);
    _reviewsByProduct[productId] = list;
    _extraReviewCountByProduct[productId] =
        (_extraReviewCountByProduct[productId] ?? 0) + 1;

    await _persistReviews();
    notifyListeners();
  }

  Future<void> _persistReviews() async {
    final payload = <String, dynamic>{};
    for (final entry in _reviewsByProduct.entries) {
      final userAdded =
          entry.value.where((r) => !r.id.startsWith('seed-')).toList();
      if (userAdded.isNotEmpty) {
        payload[entry.key] = userAdded.map((r) => r.toJson()).toList();
      }
    }
    await _prefs?.setString(_keyProductReviews, jsonEncode(payload));
  }

  void _seedDefaultReviews() {
    if (_reviewsByProduct.isNotEmpty) return;
    final now = DateTime(2026, 12, 1);
    final defaults = <String, List<ProductReview>>{
      'rw-edp-01': [
        ProductReview(
          id: 'seed-edp01-1',
          productId: 'rw-edp-01',
          authorName: 'Sari Lestari',
          rating: 5,
          comment:
              'Wangi melati dan teh hijaunya elegan banget! Tahan dari pagi sampai sore di cuaca lembap.',
          media: const [
            ReviewMediaItem(
              id: 'seed-m1',
              type: ReviewMediaType.image,
              source: 'assets/images/perfume_emerald.png',
            ),
          ],
          createdAt: now.subtract(const Duration(days: 2)),
        ),
        ProductReview(
          id: 'seed-edp01-2',
          productId: 'rw-edp-01',
          authorName: 'Dian Pratiwi',
          rating: 5,
          comment:
              'Botolnya mewah, packing sangat aman dan cepat sampai pakai GoSend.',
          createdAt: now.subtract(const Duration(days: 5)),
        ),
      ],
      'rw-dif-01': [
        ProductReview(
          id: 'seed-dif01-1',
          productId: 'rw-dif-01',
          authorName: 'Raka Mahendra',
          rating: 5,
          comment:
              'Aroma teh hijaunya menenangkan untuk ruang kerja. 6 batang rotannya menyebar wangi merata.',
          media: const [
            ReviewMediaItem(
              id: 'seed-m2',
              type: ReviewMediaType.image,
              source: 'assets/images/reed_diffuser.png',
            ),
          ],
          createdAt: now.subtract(const Duration(days: 3)),
        ),
      ],
      'rw-mist-01': [
        ProductReview(
          id: 'seed-mist01-1',
          productId: 'rw-mist-01',
          authorName: 'Alya Kusuma',
          rating: 5,
          comment:
              'Ringan di kulit, segar banget habis mandi. Wanginya lembut tidak menyengat.',
          createdAt: now.subtract(const Duration(days: 4)),
        ),
      ],
      'rw-cnd-01': [
        ProductReview(
          id: 'seed-cnd01-1',
          productId: 'rw-cnd-01',
          authorName: 'Nanda Wijaya',
          rating: 5,
          comment:
              'Lilin kedelainya bersih tanpa asap hitam. Aroma kayu manis & vanilanya hangat banget!',
          media: const [
            ReviewMediaItem(
              id: 'seed-m3',
              type: ReviewMediaType.image,
              source: 'assets/images/scented_candle.png',
            ),
          ],
          createdAt: now.subtract(const Duration(days: 6)),
        ),
      ],
      'rw-oil-01': [
        ProductReview(
          id: 'seed-oil01-1',
          productId: 'rw-oil-01',
          authorName: 'Bima Santoso',
          rating: 5,
          comment:
              'Teteskan 3 tetes di diffuser sebelum tidur, langsung rileks.',
          createdAt: now.subtract(const Duration(days: 7)),
        ),
      ],
      'rw-crm-01': [
        ProductReview(
          id: 'seed-crm01-1',
          productId: 'rw-crm-01',
          authorName: 'Tari Maharani',
          rating: 5,
          comment:
              'Cepat meresap dan tidak lengket. Aroma vetivernya lembut dan berkelas.',
          createdAt: now.subtract(const Duration(days: 8)),
        ),
      ],
      'rw-set-01': [
        ProductReview(
          id: 'seed-set01-1',
          productId: 'rw-set-01',
          authorName: 'Putri Anggraini',
          rating: 5,
          comment:
              'Kado ulang tahun terbaik! Kotak hijaunya eksklusif dan isinya lengkap.',
          media: const [
            ReviewMediaItem(
              id: 'seed-m4',
              type: ReviewMediaType.image,
              source: 'assets/images/gift_set.jpg',
            ),
          ],
          createdAt: now.subtract(const Duration(days: 1)),
        ),
      ],
      'rw-edp-02': [
        ProductReview(
          id: 'seed-edp02-1',
          productId: 'rw-edp-02',
          authorName: 'Farhan Hakim',
          rating: 5,
          comment:
              'Extrait cendananya sangat tahan lama! Dipakai acara malam masih tercium sampai besok pagi.',
          createdAt: now.subtract(const Duration(days: 2)),
        ),
      ],
    };
    _reviewsByProduct.addAll(defaults);
  }
}
