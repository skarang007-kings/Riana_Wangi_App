import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riana_wangi/app.dart';
import 'package:riana_wangi/core/localization/app_strings.dart';
import 'package:riana_wangi/core/widgets/riana_logo.dart';
import 'package:riana_wangi/data/models/product_review.dart';
import 'package:riana_wangi/data/repositories/catalog_repository.dart';
import 'package:riana_wangi/features/account/addresses_screen.dart';
import 'package:riana_wangi/features/auth/auth_screen.dart';
import 'package:riana_wangi/features/cart/cart_screen.dart';
import 'package:riana_wangi/features/catalog/product_catalog_screen.dart';
import 'package:riana_wangi/features/categories/categories_screen.dart';
import 'package:riana_wangi/features/checkout/checkout_preview_screen.dart';
import 'package:riana_wangi/features/checkout/qris_payment_screen.dart';
import 'package:riana_wangi/features/onboarding/onboarding_screen.dart';
import 'package:riana_wangi/features/orders/order_detail_screen.dart';
import 'package:riana_wangi/features/product_detail/product_detail_screen.dart';
import 'package:riana_wangi/features/shell/main_shell.dart';
import 'package:riana_wangi/features/splash/splash_screen.dart';
import 'package:riana_wangi/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Onboarding renders brand intro and switches ID/EN language', (
    WidgetTester tester,
  ) async {
    final state = AppState();
    await state.initialize();

    await tester.pumpWidget(
      RianaWangiApp(
        appState: state,
        homeOverride: const OnboardingScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('RIANA WANGI'), findsOneWidget);
    expect(find.text('Buat Akun'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);

    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();

    expect(find.text('Create Account'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
  });

  testWidgets('MainShell shows 5 tabs on phone and NavigationRail on tablet', (
    WidgetTester tester,
  ) async {
    final state = AppState();
    await state.initialize();

    // Phone viewport (390x844)
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      RianaWangiApp(
        appState: state,
        homeOverride: const MainShell(),
      ),
    );
    await tester.pumpAndSettle();

    final navBar = find.byType(NavigationBar);
    expect(navBar, findsOneWidget);
    expect(find.descendant(of: navBar, matching: find.text('Beranda')), findsOneWidget);
    expect(find.descendant(of: navBar, matching: find.text('Belanja')), findsOneWidget);
    expect(find.descendant(of: navBar, matching: find.text('Pesanan')), findsOneWidget);
    expect(find.descendant(of: navBar, matching: find.text('Poin')), findsOneWidget);
    expect(find.descendant(of: navBar, matching: find.text('Akun')), findsOneWidget);

    // Tablet viewport (1024x768)
    tester.view.physicalSize = const Size(1024, 768);
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('Product detail add to cart, voucher, and cart persistence work', (
    WidgetTester tester,
  ) async {
    final state = AppState();
    await state.initialize();
    final product = CatalogRepository.products.first;

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      RianaWangiApp(
        appState: state,
        homeOverride: ProductDetailScreen(product: product),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(product.nameId), findsOneWidget);

    await tester.tap(find.text('Beli Sekarang'));
    await tester.pumpAndSettle();

    expect(find.text('Keranjang Saya'), findsOneWidget);
    expect(state.totalCartItemCount, 1);

    // Apply WANGI15 voucher
    await tester.enterText(find.byType(TextField).first, 'WANGI15');
    await tester.tap(find.text('Pakai'));
    await tester.pumpAndSettle();

    expect(state.appliedVoucherCode, 'WANGI15');
    expect(state.voucherDiscountAmount, greaterThan(0));

    // Reload AppState from SharedPreferences to verify cart persistence
    final reloaded = AppState();
    await reloaded.initialize();
    expect(reloaded.totalCartItemCount, 1);
    expect(reloaded.cartItems.first.productId, product.id);
  });

  test('Catalog search, category filter, and sorting produce expected order', () async {
    final state = AppState();
    await state.initialize();

    state.setSearchQuery('Melati');
    expect(state.filteredProducts.length, 1);
    expect(state.filteredProducts.first.id, 'rw-edp-01');

    state.resetFilters();
    state.setLanguage(AppLanguage.en);
    state.setSortOrder(CatalogSort.priceLow);
    final prices = state.filteredProducts.map((p) => p.price).toList();
    for (var i = 1; i < prices.length; i++) {
      expect(prices[i] >= prices[i - 1], isTrue);
    }
  });

  testWidgets('SplashScreen transitions to OnboardingScreen', (
    WidgetTester tester,
  ) async {
    final state = AppState();
    await state.initialize();

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      RianaWangiApp(
        appState: state,
        homeOverride: const SplashScreen(
          autoAdvanceDelay: Duration(milliseconds: 50),
        ),
      ),
    );

    expect(find.byType(RianaLogo), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();

    expect(find.byType(OnboardingScreen), findsOneWidget);
  });

  testWidgets('AuthScreen toggles register/login and navigates to MainShell', (
    WidgetTester tester,
  ) async {
    final state = AppState();
    await state.initialize();

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      RianaWangiApp(
        appState: state,
        homeOverride: const AuthScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Masuk ke Akun Anda'), findsOneWidget);

    await tester.tap(find.text('Buat Akun'));
    await tester.pumpAndSettle();

    expect(find.text('Daftar Akun Baru'), findsOneWidget);
    expect(find.text('Nama Lengkap'), findsOneWidget);

    await tester.tap(find.text('Lanjutkan Tanpa Masuk'));
    await tester.pumpAndSettle();

    expect(find.byType(MainShell), findsOneWidget);
  });

  testWidgets('All 5 MainShell tabs and CheckoutPreview render without overflow', (
    WidgetTester tester,
  ) async {
    final state = AppState();
    await state.initialize();

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      RianaWangiApp(
        appState: state,
        homeOverride: const MainShell(),
      ),
    );
    await tester.pumpAndSettle();

    final navBar = find.byType(NavigationBar);

    // Tab 1: Shop / Categories
    await tester.tap(find.descendant(of: navBar, matching: find.text('Belanja')));
    await tester.pumpAndSettle();
    expect(find.byType(CategoriesScreen), findsOneWidget);

    // Tab 2: Orders
    await tester.tap(find.descendant(of: navBar, matching: find.text('Pesanan')));
    await tester.pumpAndSettle();
    expect(find.text('Riwayat Pesanan'), findsOneWidget);

    // Tab 3: Rewards
    await tester.tap(find.descendant(of: navBar, matching: find.text('Poin')));
    await tester.pumpAndSettle();
    expect(find.text('Membership & Poin'), findsOneWidget);

    // Tab 4: Account & language switch
    await tester.tap(find.descendant(of: navBar, matching: find.text('Akun')));
    await tester.pumpAndSettle();
    expect(find.text('Bahasa Aplikasi'), findsOneWidget);

    // Checkout preview screen on phone
    await tester.pumpWidget(
      RianaWangiApp(
        appState: state,
        homeOverride: const CheckoutPreviewScreen(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('GoSend Instant'), findsOneWidget);
    expect(find.text('GrabExpress Instant'), findsOneWidget);
  });

  testWidgets('ProductCatalogScreen search, filter, sort, and tablet CartScreen work', (
    WidgetTester tester,
  ) async {
    final state = AppState();
    await state.initialize();

    // Phone viewport for Catalog search & empty state
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      RianaWangiApp(
        appState: state,
        homeOverride: const ProductCatalogScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Filter'), findsOneWidget);
    expect(find.text('Urutkan'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'zzznonexistent');
    await tester.pumpAndSettle();
    expect(find.text('Produk Tidak Ditemukan'), findsOneWidget);

    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    expect(find.text('Produk Tidak Ditemukan'), findsNothing);

    // Tablet viewport (1024x768) for two-pane CartScreen
    final sampleProduct = CatalogRepository.products.first;
    await state.addToCart(sampleProduct, sampleProduct.variants.first);
    tester.view.physicalSize = const Size(1024, 768);

    await tester.pumpWidget(
      RianaWangiApp(
        appState: state,
        homeOverride: const CartScreen(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Keranjang Saya'), findsOneWidget);
    expect(find.text('Lanjut ke Checkout'), findsOneWidget);
  });

  testWidgets('AddressesScreen and Checkout -> QrisPaymentScreen flow work cleanly', (
    WidgetTester tester,
  ) async {
    final state = AppState();
    await state.initialize();
    final p = CatalogRepository.products.first;
    await state.addToCart(p, p.variants.first);

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      RianaWangiApp(
        appState: state,
        homeOverride: const AddressesScreen(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Daftar Alamat'), findsOneWidget);
    expect(find.text('Utama'), findsOneWidget);

    await tester.pumpWidget(
      RianaWangiApp(
        appState: state,
        homeOverride: const CheckoutPreviewScreen(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining('Buat Pesanan'));
    await tester.pumpAndSettle();

    expect(find.byType(QrisPaymentScreen), findsOneWidget);
    expect(find.text('QRIS • RIANA WANGI'), findsOneWidget);
  });

  testWidgets(
      'ProductDetailScreen shows reviews section and restricts review submission to buyers with <=10s video',
      (WidgetTester tester) async {
    final state = AppState();
    await state.initialize();
    final product = CatalogRepository.products.first;

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    // 1. Non-buyer cannot submit review
    await tester.pumpWidget(
      RianaWangiApp(
        appState: state,
        homeOverride: ProductDetailScreen(product: product),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Penilaian & Ulasan Produk'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(find.text('Penilaian & Ulasan Produk'), findsOneWidget);
    expect(
      find.textContaining('Khusus konsumen yang sudah membeli produk ini'),
      findsOneWidget,
    );
    expect(find.text('Tulis Penilaian'), findsNothing);

    // 2. Mark product as purchased -> Write Review CTA becomes available
    await state.recordPurchasedProducts([product.id]);
    await tester.pumpAndSettle();
    expect(find.text('Tulis Penilaian'), findsOneWidget);

    // 3. Reject video longer than 10 seconds
    await expectLater(
      () => state.submitProductReview(
        productId: product.id,
        rating: 5,
        comment: 'Video terlalu panjang',
        media: const [
          ReviewMediaItem(
            id: 'v-long',
            type: ReviewMediaType.video,
            source: 'mock.mp4',
            durationSeconds: 12,
          ),
        ],
      ),
      throwsArgumentError,
    );

    // 4. Submit review with photo + 8s video
    await state.submitProductReview(
      productId: product.id,
      rating: 5,
      comment: 'Aroma melati sangat segar dan tahan lama!',
      media: const [
        ReviewMediaItem(
          id: 'p-1',
          type: ReviewMediaType.image,
          source: 'assets/images/perfume_emerald.png',
        ),
        ReviewMediaItem(
          id: 'v-1',
          type: ReviewMediaType.video,
          source: 'mock_8s.mp4',
          durationSeconds: 8,
        ),
      ],
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Aroma melati sangat segar dan tahan lama!'),
      findsOneWidget,
    );
    expect(find.text('8s'), findsOneWidget);
    expect(
      find.text('Anda sudah memberikan penilaian untuk produk ini.'),
      findsOneWidget,
    );
  });

  testWidgets(
      'Home icon refreshes home, add-to-cart popup dismisses in 3s, and Orders detail flow works',
      (WidgetTester tester) async {
    final state = AppState();
    await state.initialize();

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    // 1. Pressing Home icon triggers home refresh
    await tester.pumpWidget(
      RianaWangiApp(
        appState: state,
        homeOverride: const MainShell(),
      ),
    );
    await tester.pumpAndSettle();

    final navBar = find.byType(NavigationBar);
    await tester.tap(find.descendant(of: navBar, matching: find.text('Belanja')));
    await tester.pumpAndSettle();
    expect(state.currentTabIndex, 1);

    final beforeTick = state.homeRefreshTick;
    await tester.tap(find.descendant(of: navBar, matching: find.text('Beranda')));
    await tester.pumpAndSettle();
    expect(state.currentTabIndex, 0);
    expect(state.homeRefreshTick, greaterThan(beforeTick));

    // Tapping Home icon while already on Home also refreshes
    final secondTick = state.homeRefreshTick;
    await tester.tap(find.descendant(of: navBar, matching: find.text('Beranda')));
    await tester.pumpAndSettle();
    expect(state.homeRefreshTick, greaterThan(secondTick));

    // 2. Add to cart popup disappears automatically after 3 seconds
    final product = CatalogRepository.products.first;
    await tester.pumpWidget(
      RianaWangiApp(
        appState: state,
        homeOverride: ProductDetailScreen(product: product),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tambah ke Keranjang'));
    await tester.pump();
    expect(find.text('Produk ditambahkan ke keranjang'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Produk ditambahkan ke keranjang'), findsNothing);

    // 3. Complete Orders screen -> tap order -> OrderDetailScreen
    await tester.pumpWidget(
      RianaWangiApp(
        appState: state,
        homeOverride: const MainShell(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.descendant(of: navBar, matching: find.text('Pesanan')));
    await tester.pumpAndSettle();

    expect(find.text('Semua'), findsOneWidget);
    expect(find.text('Belum Bayar'), findsOneWidget);
    expect(find.text('Sedang Dikemas'), findsOneWidget);
    expect(find.textContaining('Dikirim'), findsWidgets);

    // Tap the first order card to navigate to OrderDetailScreen
    await tester.tap(find.textContaining('261206754FDCCC').first);
    await tester.pumpAndSettle();

    expect(find.byType(OrderDetailScreen), findsOneWidget);
    expect(find.text('NO. PESANAN. 261206754FDCCC'), findsOneWidget);
    expect(find.text('Alamat Pengiriman'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Lihat Lainnya'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Lihat Lainnya'), findsOneWidget);

    await tester.tap(find.text('Lihat Lainnya'));
    await tester.pumpAndSettle();
    expect(find.text('Sembunyikan'), findsOneWidget);
  });
}
