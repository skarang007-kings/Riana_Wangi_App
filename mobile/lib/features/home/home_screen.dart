import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/localization/app_strings.dart';
import '../../core/responsive/responsive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/app_image.dart';
import '../../core/widgets/cart_icon_button.dart';
import '../../core/widgets/product_card.dart';
import '../../core/widgets/riana_logo.dart';
import '../../data/models/product.dart';
import '../../state/app_state.dart';
import '../catalog/product_catalog_screen.dart';
import '../product_detail/product_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ScrollController _scrollController = ScrollController();
  int _lastRefreshTick = 0;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _openCatalog(
    BuildContext context, {
    String categoryId = 'all',
    String initialQuery = '',
    CatalogSort sort = CatalogSort.popular,
  }) {
    final state = context.read<AppState>();
    state.selectCategory(categoryId);
    state.setSearchQuery(initialQuery);
    state.setSortOrder(sort);
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const ProductCatalogScreen()),
    );
  }

  void _openProductDetail(BuildContext context, Product product) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProductDetailScreen(product: product),
      ),
    );
  }

  void _showNotificationsSheet(BuildContext context, AppStrings s) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.isId ? 'Notifikasi Terbaru' : 'Notifications',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 14),
              _NotificationRow(
                icon: Icons.local_offer_outlined,
                title: s.isId
                    ? 'Voucher WANGI15 Aktif!'
                    : 'Voucher WANGI15 Active!',
                subtitle: s.isId
                    ? 'Gunakan kode WANGI15 di keranjang untuk diskon 15%.'
                    : 'Apply code WANGI15 in your cart for 15% off.',
              ),
              const Divider(height: 20),
              _NotificationRow(
                icon: Icons.local_shipping_outlined,
                title: s.isId
                    ? 'Gratis Ongkir Belanja > Rp 250 rb'
                    : 'Free Delivery Over Rp 250K',
                subtitle: s.isId
                    ? 'Berlaku otomatis untuk pengiriman instan.'
                    : 'Applied automatically at checkout.',
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final s = state.strings;
    final hPad = Responsive.horizontalPadding(context);
    final cols = Responsive.productGridColumns(context);
    final isTablet = Responsive.isTablet(context);

    if (state.homeRefreshTick != _lastRefreshTick) {
      _lastRefreshTick = state.homeRefreshTick;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients && _scrollController.offset > 0) {
          _scrollController.animateTo(
            0,
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
          );
        }
      });
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        color: AppColors.primaryGreen,
        onRefresh: state.refreshHome,
        child: CustomScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            if (state.isCatalogLoading)
              const SliverToBoxAdapter(
                child: LinearProgressIndicator(
                  minHeight: 3,
                  color: AppColors.accentGreen,
                  backgroundColor: AppColors.deepForest,
                ),
              ),
          // Top atmospheric emerald header matching reference
          SliverToBoxAdapter(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.deepForest,
                    AppColors.darkGreen,
                    Color(0xFF106F2B),
                  ],
                ),
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(24),
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Logo + Greeting + Notification + Cart
                      Row(
                        children: [
                          const Expanded(
                            child: RianaLogo(darkBackground: true),
                          ),
                          IconButton(
                            onPressed: () =>
                                _showNotificationsSheet(context, s),
                            icon: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                const Icon(
                                  Icons.notifications_none_rounded,
                                  color: Colors.white,
                                  size: 24,
                                ),
                                Positioned(
                                  right: -2,
                                  top: -2,
                                  child: Container(
                                    width: 15,
                                    height: 15,
                                    alignment: Alignment.center,
                                    decoration: const BoxDecoration(
                                      color: AppColors.discountRed,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Text(
                                      '2',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 9,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const CartIconButton(
                            iconColor: Colors.white,
                            badgeBgColor: AppColors.primaryGreen,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        s.greeting(state.user.name),
                        style: const TextStyle(
                          color: Color(0xFFDCEEE2),
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Search bar
                      InkWell(
                        onTap: () => _openCatalog(context),
                        borderRadius: BorderRadius.circular(AppTokens.radiusPill),
                        child: Container(
                          height: 46,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius:
                                BorderRadius.circular(AppTokens.radiusPill),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.search,
                                color: AppColors.secondaryText,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  s.searchHint,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.secondaryText,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                              const Icon(
                                Icons.tune_rounded,
                                color: AppColors.primaryGreen,
                                size: 20,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Hero Promo Banner matching reference
                      _HeroPromoBanner(
                        s: s,
                        isTablet: isTablet,
                        onShopNow: () => _openCatalog(context),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Quick action circular row (Categories, Promo, Orders, Member)
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(hPad, 16, hPad, 8),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppTokens.radiusLg),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _QuickActionIcon(
                        icon: Icons.grid_view_rounded,
                        label: s.quickCategories,
                        onTap: () => state.setTab(1),
                      ),
                    ),
                    Expanded(
                      child: _QuickActionIcon(
                        icon: Icons.local_offer_outlined,
                        label: s.quickPromo,
                        onTap: () => _openCatalog(
                          context,
                          sort: CatalogSort.priceLow,
                        ),
                      ),
                    ),
                    Expanded(
                      child: _QuickActionIcon(
                        icon: Icons.receipt_long_outlined,
                        label: s.quickOrders,
                        onTap: () => state.setTab(2),
                      ),
                    ),
                    Expanded(
                      child: _QuickActionIcon(
                        icon: Icons.workspace_premium_outlined,
                        label: s.quickMembership,
                        onTap: () => state.setTab(3),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Compact Membership & Reward Points strip
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 6),
              child: InkWell(
                onTap: () => state.setTab(3),
                borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: const BoxDecoration(
                          color: AppColors.softGreenTint,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.card_membership_outlined,
                          color: AppColors.primaryGreen,
                          size: 19,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              state.user.membershipTier,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primaryText,
                              ),
                            ),
                            Text(
                              '${s.activeMemberLabel} • ${state.user.membershipId}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.secondaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.softGreenTint,
                          borderRadius:
                              BorderRadius.circular(AppTokens.radiusPill),
                        ),
                        child: Text(
                          '${state.user.rewardPoints} pts',
                          style: const TextStyle(
                            color: AppColors.darkGreen,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Category chips strip
          SliverToBoxAdapter(
            child: SizedBox(
              height: 50,
              child: ListView.separated(
                padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 8),
                scrollDirection: Axis.horizontal,
                itemCount: state.categories.length + 1,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return _CategoryChipPill(
                      label: s.allCategories,
                      selected: true,
                      onTap: () => _openCatalog(context),
                    );
                  }
                  final cat = state.categories[index - 1];
                  return _CategoryChipPill(
                    label: cat.localizedName(s.isId),
                    selected: false,
                    onTap: () => _openCatalog(context, categoryId: cat.id),
                  );
                },
              ),
            ),
          ),

          // Section: Popular Products (2-col on phone, 3-4 on tablet)
          _buildProductSectionHeader(
            context,
            title: s.popularProducts,
            seeAllLabel: s.seeAll,
            hPad: hPad,
            onSeeAll: () => _openCatalog(context, sort: CatalogSort.popular),
          ),
          _buildProductGrid(
            context,
            products: state.popularProducts,
            state: state,
            s: s,
            cols: cols,
            hPad: hPad,
          ),

          // Section: Best Sellers (horizontal clean cards for variety without clutter)
          _buildProductSectionHeader(
            context,
            title: s.bestSellers,
            seeAllLabel: s.seeAll,
            hPad: hPad,
            onSeeAll: () => _openCatalog(context, sort: CatalogSort.rating),
          ),
          _buildHorizontalProductStrip(
            context,
            products: state.bestSellerProducts,
            state: state,
            s: s,
            hPad: hPad,
          ),

          // Section: New Arrivals
          _buildProductSectionHeader(
            context,
            title: s.newArrivals,
            seeAllLabel: s.seeAll,
            hPad: hPad,
            onSeeAll: () => _openCatalog(context),
          ),
          _buildHorizontalProductStrip(
            context,
            products: state.newArrivalProducts,
            state: state,
            s: s,
            hPad: hPad,
          ),

          // Section: Recommended Products
          _buildProductSectionHeader(
            context,
            title: s.recommendedProducts,
            seeAllLabel: s.seeAll,
            hPad: hPad,
            onSeeAll: () => _openCatalog(context),
          ),
          _buildProductGrid(
            context,
            products: state.recommendedProducts,
            state: state,
            s: s,
            cols: cols,
            hPad: hPad,
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 28)),
        ],
        ),
      ),
    );
  }

  SliverToBoxAdapter _buildProductSectionHeader(
    BuildContext context, {
    required String title,
    required String seeAllLabel,
    required double hPad,
    required VoidCallback onSeeAll,
  }) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: EdgeInsets.fromLTRB(hPad, 16, hPad, 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              onTap: onSeeAll,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: Text(
                  seeAllLabel,
                  style: const TextStyle(
                    color: AppColors.primaryGreen,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  SliverPadding _buildProductGrid(
    BuildContext context, {
    required List<Product> products,
    required AppState state,
    required AppStrings s,
    required int cols,
    required double hPad,
  }) {
    return SliverPadding(
      padding: EdgeInsets.symmetric(horizontal: hPad),
      sliver: SliverGrid(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: cols,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: Responsive.productCardAspectRatio(context),
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final product = products[index];
            return ProductCard(
              product: product,
              strings: s,
              isWishlisted: state.isWishlisted(product.id),
              onTap: () => _openProductDetail(context, product),
              onToggleWishlist: () => state.toggleWishlist(product.id),
            );
          },
          childCount: products.length,
        ),
      ),
    );
  }

  SliverToBoxAdapter _buildHorizontalProductStrip(
    BuildContext context, {
    required List<Product> products,
    required AppState state,
    required AppStrings s,
    required double hPad,
  }) {
    return SliverToBoxAdapter(
      child: SizedBox(
        height: 244,
        child: ListView.separated(
          padding: EdgeInsets.symmetric(horizontal: hPad),
          scrollDirection: Axis.horizontal,
          itemCount: products.length,
          separatorBuilder: (_, _) => const SizedBox(width: 12),
          itemBuilder: (context, index) {
            final product = products[index];
            return SizedBox(
              width: 168,
              child: ProductCard(
                product: product,
                strings: s,
                isWishlisted: state.isWishlisted(product.id),
                onTap: () => _openProductDetail(context, product),
                onToggleWishlist: () => state.toggleWishlist(product.id),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _HeroPromoBanner extends StatelessWidget {
  final AppStrings s;
  final bool isTablet;
  final VoidCallback onShopNow;

  const _HeroPromoBanner({
    required this.s,
    required this.isTablet,
    required this.onShopNow,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(isTablet ? 22 : 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0A471D), Color(0xFF168A35)],
        ),
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 6,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(AppTokens.radiusPill),
                  ),
                  child: Text(
                    s.heroBadge,
                    style: const TextStyle(
                      color: AppColors.accentGreen,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  s.heroTitle,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: isTablet ? 22 : 17.5,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: onShopNow,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accentGreen,
                    foregroundColor: AppColors.deepForest,
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    textStyle: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  icon: const Icon(Icons.arrow_forward, size: 15),
                  label: Text(s.shopNow),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 4,
            child: Container(
              height: isTablet ? 150 : 112,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppTokens.radiusMd),
              ),
              padding: const EdgeInsets.all(6),
              child: const AppImage(
                source: 'assets/images/gift_set.jpg',
                fit: BoxFit.contain,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionIcon extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickActionIcon({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.softGreenTint,
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.primaryGreen.withValues(alpha: 0.16),
                ),
              ),
              child: Icon(icon, color: AppColors.primaryGreen, size: 21),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppColors.primaryText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryChipPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryChipPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryGreen : AppColors.surface,
          borderRadius: BorderRadius.circular(AppTokens.radiusPill),
          border: Border.all(
            color: selected ? AppColors.primaryGreen : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppColors.primaryText,
          ),
        ),
      ),
    );
  }
}

class _NotificationRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _NotificationRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: const BoxDecoration(
            color: AppColors.softGreenTint,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: AppColors.primaryGreen, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
