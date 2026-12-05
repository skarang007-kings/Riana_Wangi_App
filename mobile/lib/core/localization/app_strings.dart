enum AppLanguage { id, en }

/// Strongly-typed bilingual copy for Bahasa Indonesia (primary) & English.
class AppStrings {
  final AppLanguage lang;

  const AppStrings(this.lang);

  bool get isId => lang == AppLanguage.id;

  // Brand & Splash
  String get brandName => 'RIANA WANGI';
  String get splashTagline => isId
      ? 'Keharuman Alami. Elegan Setiap Hari.'
      : 'Botanical Fragrance. Effortless Elegance.';
  String get getStarted => isId ? 'Mulai Sekarang' : 'Get Started';
  String get signIn => isId ? 'Masuk' : 'Sign In';
  String get createAccount => isId ? 'Buat Akun' : 'Create Account';
  String get skip => isId ? 'Lewati' : 'Skip';

  // Onboarding
  String get onboardingWelcomePrefix => isId ? 'Selamat Datang di' : 'Welcome to';
  String get onboardingSubtitle1 => isId
      ? 'Koleksi parfum, body care, dan pengharum ruangan racikan botanikal khas Indonesia.'
      : 'Curated botanical perfumes, body care, and home scents crafted for daily rituals.';
  String get onboardingTitle2 => isId ? 'Belanja Mudah & Terjamin' : 'Seamless & Authentic Shopping';
  String get onboardingSubtitle2 => isId
      ? 'Pembayaran QRIS instan serta pengiriman cepat melalui GoSend & GrabExpress.'
      : 'Instant QRIS checkout and fast same-day delivery via GoSend & GrabExpress.';
  String get onboardingTitle3 => isId ? 'Membership & Poin Reward' : 'Membership & Reward Points';
  String get onboardingSubtitle3 => isId
      ? 'Kumpulkan poin dari setiap transaksi dan nikmati promo eksklusif member.'
      : 'Earn loyalty points on every order and unlock exclusive member privileges.';
  String get next => isId ? 'Lanjut' : 'Next';

  // Auth
  String get signInTitle => isId ? 'Masuk ke Akun Anda' : 'Sign In to Your Account';
  String get createAccountTitle => isId ? 'Daftar Akun Baru' : 'Create Your Account';
  String get authSubtitle => isId
      ? 'Nikmati pengalaman belanja Riana Wangi dengan poin reward otomatis.'
      : 'Enjoy personalized Riana Wangi shopping with automatic reward points.';
  String get fullName => isId ? 'Nama Lengkap' : 'Full Name';
  String get emailLabel => isId ? 'Alamat Email' : 'Email Address';
  String get phoneLabel => isId ? 'Nomor Telepon' : 'Phone Number';
  String get passwordLabel => isId ? 'Kata Sandi' : 'Password';
  String get continueAsGuest => isId ? 'Lanjutkan Tanpa Masuk' : 'Continue as Guest';
  String get alreadyHaveAccount => isId ? 'Sudah punya akun?' : 'Already have an account?';
  String get dontHaveAccount => isId ? 'Belum punya akun?' : "Don't have an account?";

  // Navigation (5 main tabs)
  String get navHome => isId ? 'Beranda' : 'Home';
  String get navShop => isId ? 'Belanja' : 'Shop';
  String get navOrders => isId ? 'Pesanan' : 'Orders';
  String get navRewards => isId ? 'Poin' : 'Rewards';
  String get navAccount => isId ? 'Akun' : 'Account';

  // Home
  String greeting(String name) => isId ? 'Halo, $name' : 'Hello, $name';
  String get searchHint => isId ? 'Cari parfum, diffuser, lilin...' : 'Search perfume, diffuser, candles...';
  String get heroBadge => isId ? 'KOLEKSI TERBARU' : 'NEW SIGNATURE';
  String get heroTitle => isId ? 'Hemat Hingga 30%\nPaket Aroma Botanikal' : 'Save Up to 30%\nBotanical Scent Sets';
  String get shopNow => isId ? 'Belanja Sekarang' : 'Shop Now';
  String get quickCategories => isId ? 'Kategori' : 'Categories';
  String get quickPromo => isId ? 'Promo' : 'Deals';
  String get quickOrders => isId ? 'Pesanan' : 'Orders';
  String get quickMembership => isId ? 'Member' : 'Member';
  String get popularProducts => isId ? 'Produk Populer' : 'Popular Products';
  String get bestSellers => isId ? 'Produk Terlaris' : 'Best Sellers';
  String get newArrivals => isId ? 'Produk Terbaru' : 'New Arrivals';
  String get recommendedProducts => isId ? 'Rekomendasi Untuk Anda' : 'Recommended for You';
  String get seeAll => isId ? 'Lihat Semua' : 'See All';
  String get activeMemberLabel => isId ? 'Member Riana Wangi' : 'Riana Wangi Member';
  String get pointsLabel => isId ? 'Poin Anda' : 'Reward Points';

  // Categories
  String get categoriesTitle => isId ? 'Kategori Produk' : 'Categories';
  String get allCategories => isId ? 'Semua' : 'All';
  String productsCount(int count) => isId ? '$count Produk' : '$count Products';
  String get categoryPromoTitle => isId ? 'Aroma Signature Pilihan' : 'Curated Signature Scents';
  String get categoryPromoSub => isId ? 'Gratis ongkir area Jabodetabek*' : 'Same-day GoSend & GrabExpress ready';

  // Product Catalog & Filters
  String get catalogTitle => isId ? 'Katalog Produk' : 'Product Catalog';
  String get filter => isId ? 'Filter' : 'Filter';
  String get sort => isId ? 'Urutkan' : 'Sort';
  String get price => isId ? 'Harga' : 'Price';
  String get rating => isId ? 'Rating' : 'Rating';
  String get resetFilter => isId ? 'Reset' : 'Reset';
  String get apply => isId ? 'Terapkan' : 'Apply';
  String get sortPopular => isId ? 'Paling Populer' : 'Most Popular';
  String get sortPriceLow => isId ? 'Harga Terendah' : 'Price: Low to High';
  String get sortPriceHigh => isId ? 'Harga Tertinggi' : 'Price: High to Low';
  String get sortRating => isId ? 'Rating Tertinggi' : 'Highest Rated';
  String get priceAll => isId ? 'Semua Harga' : 'All Prices';
  String get priceUnder150 => isId ? 'Di bawah Rp 150 rb' : 'Under Rp 150K';
  String get price150To300 => isId ? 'Rp 150 rb - 300 rb' : 'Rp 150K - 300K';
  String get priceAbove300 => isId ? 'Di atas Rp 300 rb' : 'Above Rp 300K';
  String get badgeBestSeller => isId ? 'Terlaris' : 'Best Seller';
  String get badgeNewArrival => isId ? 'Baru' : 'New';
  String get emptyCatalogTitle => isId ? 'Produk Tidak Ditemukan' : 'No Products Found';
  String get emptyCatalogSub => isId
      ? 'Coba ubah kata kunci pencarian atau filter kategori.'
      : 'Try adjusting your search keywords or selected filters.';

  // Product Detail
  String get reviewsLabel => isId ? 'ulasan' : 'reviews';
  String get inStock => isId ? 'Stok Tersedia' : 'In Stock';
  String stockCount(int qty) => isId ? 'Tersisa $qty pcs' : '$qty left in stock';
  String get outOfStock => isId ? 'Stok Habis' : 'Out of Stock';
  String get selectVariant => isId ? 'Pilih Varian' : 'Select Variant';
  String get quantity => isId ? 'Kuantitas' : 'Quantity';
  String estimatedPoints(int pts) =>
      isId ? 'Estimasi perolehan +$pts Poin Reward' : 'Earn estimated +$pts Reward Points';
  String get productDescription => isId ? 'Deskripsi Produk' : 'Product Description';
  String get productReviewsTitle =>
      isId ? 'Penilaian & Ulasan Produk' : 'Product Ratings & Reviews';
  String get verifiedPurchase =>
      isId ? 'Pembeli Terverifikasi' : 'Verified Buyer';
  String get writeReview => isId ? 'Tulis Penilaian' : 'Write a Review';
  String get alreadyReviewedMsg => isId
      ? 'Anda sudah memberikan penilaian untuk produk ini.'
      : 'You have already reviewed this product.';
  String get purchaseRequiredToReview => isId
      ? 'Khusus konsumen yang sudah membeli produk ini dapat memberi penilaian, foto, dan video.'
      : 'Only customers who have purchased this product can submit a rating, photo, and video.';
  String get reviewRatingPrompt =>
      isId ? 'Beri Penilaian Anda' : 'Rate This Product';
  String get reviewCommentHint => isId
      ? 'Bagikan pengalaman aroma, ketahanan, dan kemasan...'
      : 'Share your thoughts on scent, longevity, and packaging...';
  String get reviewCommentTooShort => isId
      ? 'Tuliskan ulasan minimal 3 karakter.'
      : 'Please enter at least 3 characters.';
  String get addPhoto => isId ? 'Tambah Foto' : 'Add Photo';
  String get addVideoMax10s =>
      isId ? 'Video (Maks. 10 dtk)' : 'Video (Max 10s)';
  String get videoMax10sRule =>
      isId ? 'Lampirkan foto & video maks. 10 detik' : 'Attach photos & video max 10 seconds';
  String get videoTooLongError => isId
      ? 'Durasi video melebihi batas maksimal 10 detik.'
      : 'Video duration exceeds the 10-second maximum limit.';
  String get maxMediaReached =>
      isId ? 'Maksimal 5 foto/video per penilaian.' : 'Maximum 5 photos/videos per review.';
  String get submitReview => isId ? 'Kirim Penilaian' : 'Submit Review';
  String get reviewSubmittedMsg => isId
      ? 'Terima kasih! Penilaian Anda berhasil dikirim.'
      : 'Thank you! Your review has been submitted.';
  String get allReviews => isId ? 'Semua' : 'All';
  String get withMediaOnly => isId ? 'Dengan Foto & Video' : 'With Media';
  String get noReviewsYet => isId
      ? 'Belum ada ulasan untuk filter ini.'
      : 'No reviews match this filter yet.';
  String get chooseMediaSource =>
      isId ? 'Pilih Sumber Media' : 'Choose Media Source';
  String get gallery => isId ? 'Galeri' : 'Gallery';
  String get camera => isId ? 'Kamera' : 'Camera';
  String get relatedProducts => isId ? 'Produk Terkait' : 'Related Products';
  String get addToCart => isId ? 'Tambah ke Keranjang' : 'Add to Cart';
  String get buyNow => isId ? 'Beli Sekarang' : 'Buy Now';
  String get addedToCartMsg => isId ? 'Produk ditambahkan ke keranjang' : 'Added to your cart';

  // Shopping Cart
  String get yourCart => isId ? 'Keranjang Saya' : 'Your Cart';
  String get selectAll => isId ? 'Pilih Semua' : 'Select All';
  String get deleteSelected => isId ? 'Hapus Item' : 'Clear Selected';
  String get voucherHint => isId ? 'Masukkan kode voucher (cth: WANGI15)' : 'Enter voucher code (e.g. WANGI15)';
  String get applyVoucher => isId ? 'Pakai' : 'Apply';
  String get voucherApplied => isId ? 'Voucher berhasil diterapkan' : 'Voucher applied';
  String get voucherInvalid => isId ? 'Kode voucher tidak valid' : 'Invalid voucher code';
  String get usePointsTitle => isId ? 'Gunakan Poin Reward' : 'Use Reward Points';
  String availablePointsSub(int pts, String value) =>
      isId ? 'Tersedia $pts poin (senilai $value)' : '$pts points available (worth $value)';
  String get subtotal => isId ? 'Subtotal' : 'Subtotal';
  String get discount => isId ? 'Diskon' : 'Discount';
  String get pointsDiscount => isId ? 'Potongan Poin' : 'Points Redeemed';
  String get shippingEstimate => isId ? 'Estimasi Ongkos Kirim' : 'Estimated Shipping';
  String get free => isId ? 'Gratis' : 'Free';
  String get total => isId ? 'Total Pembayaran' : 'Total';
  String get proceedToCheckout => isId ? 'Lanjut ke Checkout' : 'Proceed to Checkout';
  String get continueShopping => isId ? 'Lanjut Belanja' : 'Continue Shopping';
  String get emptyCartTitle => isId ? 'Keranjang Belanja Kosong' : 'Your Cart is Empty';
  String get emptyCartSub => isId
      ? 'Temukan keharuman favorit Anda di katalog Riana Wangi.'
      : 'Discover your favorite botanical fragrances in our catalog.';
  String get browseProducts => isId ? 'Jelajahi Produk' : 'Browse Products';

  // Secondary Connected Screens (Phase 3 Preview for full button connectivity)
  String get checkoutTitle => isId ? 'Checkout' : 'Checkout';
  String get checkoutPreviewNote => isId
      ? 'Alur lengkap pembayaran QRIS dinamis, alamat, serta GoSend & GrabExpress akan aktif terhubung pada Phase 4–5 (Backend & Gateway Integration).'
      : 'Full dynamic QRIS payment, address book, and GoSend/GrabExpress API integration will connect in Phase 4–5.';
  String get shippingAddress => isId ? 'Alamat Pengiriman' : 'Shipping Address';
  String get deliveryCourier => isId ? 'Layanan Pengiriman' : 'Delivery Courier';
  String get paymentMethod => isId ? 'Metode Pembayaran' : 'Payment Method';
  String get qrisLabel => isId ? 'QRIS Dinamis (Semua E-Wallet & Bank)' : 'Dynamic QRIS (All E-Wallets & Banks)';
  String get ordersTitle => isId ? 'Riwayat Pesanan' : 'My Orders';
  String get rewardsTitle => isId ? 'Membership & Poin' : 'Membership & Rewards';
  String get accountTitle => isId ? 'Akun Saya' : 'Account';
  String get languageSetting => isId ? 'Bahasa Aplikasi' : 'App Language';
  String get notificationSetting => isId ? 'Notifikasi Promo & Pesanan' : 'Order & Promo Notifications';
  String get wishlistTitle => isId ? 'Produk Favorit' : 'Wishlist';
  String get myAddresses => isId ? 'Daftar Alamat' : 'My Addresses';
  String get helpSupport => isId ? 'Bantuan & Layanan Pelanggan' : 'Help & Support';
  String get logout => isId ? 'Keluar' : 'Logout';
}
