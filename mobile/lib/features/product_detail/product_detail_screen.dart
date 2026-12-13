import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/localization/app_strings.dart';
import '../../core/responsive/responsive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_image.dart';
import '../../core/widgets/cart_icon_button.dart';
import '../../core/widgets/product_card.dart';
import '../../core/widgets/quantity_stepper.dart';
import '../../data/models/product.dart';
import '../../state/app_state.dart';
import '../cart/cart_screen.dart';
import 'widgets/product_reviews_section.dart';

class ProductDetailScreen extends StatefulWidget {
  final Product product;

  const ProductDetailScreen({super.key, required this.product});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final PageController _galleryController = PageController();
  int _galleryIndex = 0;
  int _selectedVariantIdx = 0;
  int _quantity = 1;

  Timer? _cartSnackTimer;

  @override
  void dispose() {
    _cartSnackTimer?.cancel();
    _galleryController.dispose();
    super.dispose();
  }

  ProductVariant get _currentVariant =>
      widget.product.variants[_selectedVariantIdx];

  Future<void> _addToCart({bool buyNow = false}) async {
    final state = context.read<AppState>();
    final s = state.strings;
    await state.addToCart(
      widget.product,
      _currentVariant,
      quantity: _quantity,
    );
    if (!mounted) return;
    if (buyNow) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const CartScreen()),
      );
    } else {
      _cartSnackTimer?.cancel();
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      final controller = messenger.showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 3),
          content: Text(s.addedToCartMsg),
          action: SnackBarAction(
            label: s.yourCart,
            textColor: AppColors.accentGreen,
            onPressed: () {
              _cartSnackTimer?.cancel();
              messenger.hideCurrentSnackBar();
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const CartScreen()),
              );
            },
          ),
        ),
      );
      _cartSnackTimer = Timer(const Duration(seconds: 3), () {
        controller.close();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final s = state.strings;
    final isWideTablet = MediaQuery.sizeOf(context).width >= 780;
    final isWishlisted = state.isWishlisted(widget.product.id);
    final related = state.relatedProductsFor(widget.product);

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        actions: [
          IconButton(
            icon: Icon(
              isWishlisted ? Icons.favorite : Icons.favorite_border,
              color: isWishlisted ? AppColors.discountRed : AppColors.primaryText,
            ),
            onPressed: () => state.toggleWishlist(widget.product.id),
          ),
          IconButton(
            icon: const Icon(Icons.share_outlined),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    '${widget.product.localizedName(s.isId)} — rianawangi.id',
                  ),
                ),
              );
            },
          ),
          const CartIconButton(),
          const SizedBox(width: 4),
        ],
      ),
      body: isWideTablet
          ? _buildTabletSplitLayout(context, state, s, related)
          : _buildPhoneScrollLayout(context, state, s, related),
      bottomNavigationBar: _buildStickyActionBar(s),
    );
  }

  Widget _buildPhoneScrollLayout(
    BuildContext context,
    AppState state,
    AppStrings s,
    List<Product> related,
  ) {
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        _buildGallery(height: 320),
        Padding(
          padding: const EdgeInsets.all(20),
          child: _buildInfoColumn(context, state, s),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: ProductReviewsSection(product: widget.product),
        ),
        _buildRelatedSection(context, state, s, related, horizontalPadding: 20),
      ],
    );
  }

  Widget _buildTabletSplitLayout(
    BuildContext context,
    AppState state,
    AppStrings s,
    List<Product> related,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1080),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 5,
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(AppTokens.radiusXl),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: _buildGallery(height: 440),
                    ),
                  ),
                  const SizedBox(width: 32),
                  Expanded(
                    flex: 5,
                    child: _buildInfoColumn(context, state, s),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              ProductReviewsSection(product: widget.product),
              const SizedBox(height: 32),
              _buildRelatedSection(
                context,
                state,
                s,
                related,
                horizontalPadding: 0,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGallery({required double height}) {
    final images = widget.product.imageAssets;
    return Column(
      children: [
        SizedBox(
          height: height,
          child: PageView.builder(
            controller: _galleryController,
            itemCount: images.length,
            onPageChanged: (idx) => setState(() => _galleryIndex = idx),
            itemBuilder: (_, idx) => Padding(
              padding: const EdgeInsets.all(16),
              child: AppImage(
                source: images[idx],
                fit: BoxFit.contain,
              ),
            ),
          ),
        ),
        if (images.length > 1)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(images.length, (idx) {
                final active = idx == _galleryIndex;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: active ? 20 : 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: active ? AppColors.primaryGreen : AppColors.border,
                    borderRadius: BorderRadius.circular(99),
                  ),
                );
              }),
            ),
          ),
      ],
    );
  }

  Widget _buildInfoColumn(BuildContext context, AppState state, AppStrings s) {
    final variant = _currentVariant;
    final hasDiscount = variant.originalPrice != null &&
        variant.originalPrice! > variant.price;
    final discountText = hasDiscount
        ? AppFormatters.discountPercent(variant.originalPrice!, variant.price)
        : '';
    final inStock = variant.stock > 0;
    final avgRating = state.averageRatingFor(widget.product);
    final totalReviews = state.reviewCountFor(widget.product);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.product.localizedName(s.isId),
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontSize: 22,
              ),
        ),
        const SizedBox(height: 6),
        Text(
          widget.product.localizedSubtitle(s.isId),
          style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 13),
        ),
        const SizedBox(height: 10),

        // Rating row
        Row(
          children: [
            ...List.generate(
              5,
              (i) => Icon(
                i < avgRating.round()
                    ? Icons.star_rounded
                    : Icons.star_border_rounded,
                size: 18,
                color: AppColors.ratingAmber,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '${avgRating.toStringAsFixed(1)} ($totalReviews ${s.reviewsLabel})',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.secondaryText,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Price + Discount pill matching reference 6th screen
        Wrap(
          spacing: 10,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              AppFormatters.currency(variant.price),
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: AppColors.primaryText,
              ),
            ),
            if (hasDiscount) ...[
              Text(
                AppFormatters.currency(variant.originalPrice!),
                style: const TextStyle(
                  fontSize: 15,
                  color: AppColors.secondaryText,
                  decoration: TextDecoration.lineThrough,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.primaryGreen,
                  borderRadius: BorderRadius.circular(AppTokens.radiusPill),
                ),
                child: Text(
                  discountText,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),

        // Stock & Estimated Reward Points
        Row(
          children: [
            Icon(
              inStock ? Icons.check_circle : Icons.cancel,
              size: 16,
              color: inStock ? AppColors.primaryGreen : AppColors.error,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                inStock
                    ? '${s.inStock} • ${s.stockCount(variant.stock)}'
                    : s.outOfStock,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: inStock ? AppColors.primaryGreen : AppColors.error,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.softGreenTint,
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.stars_rounded,
                size: 17,
                color: AppColors.darkGreen,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  s.estimatedPoints(widget.product.rewardPoints * _quantity),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.darkGreen,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Variant Selector
        Text(
          s.selectVariant,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List.generate(widget.product.variants.length, (i) {
            final v = widget.product.variants[i];
            final selected = i == _selectedVariantIdx;
            return ChoiceChip(
              label: Text(v.label),
              selected: selected,
              onSelected: (_) {
                setState(() {
                  _selectedVariantIdx = i;
                  _quantity = _quantity.clamp(1, v.stock > 0 ? v.stock : 1);
                });
              },
              selectedColor: AppColors.primaryGreen,
              backgroundColor: AppColors.background,
              labelStyle: TextStyle(
                color: selected ? Colors.white : AppColors.primaryText,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
              side: BorderSide(
                color: selected ? AppColors.primaryGreen : AppColors.border,
              ),
              shape: const StadiumBorder(),
              showCheckmark: false,
            );
          }),
        ),
        const SizedBox(height: 18),

        // Quantity Stepper
        Row(
          children: [
            Text(
              s.quantity,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(width: 16),
            QuantityStepper(
              quantity: _quantity,
              maxQuantity: variant.stock,
              onDecrement: () {
                if (_quantity > 1) setState(() => _quantity--);
              },
              onIncrement: () {
                if (_quantity < variant.stock) setState(() => _quantity++);
              },
            ),
          ],
        ),
        const SizedBox(height: 22),

        // Description
        Text(
          s.productDescription,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 6),
        Text(
          widget.product.localizedDescription(s.isId),
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.secondaryText,
                height: 1.55,
              ),
        ),
      ],
    );
  }

  Widget _buildRelatedSection(
    BuildContext context,
    AppState state,
    AppStrings s,
    List<Product> related, {
    required double horizontalPadding,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
          child: Text(
            s.relatedProducts,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 238,
          child: ListView.separated(
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            scrollDirection: Axis.horizontal,
            itemCount: related.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, idx) {
              final item = related[idx];
              return SizedBox(
                width: 165,
                child: ProductCard(
                  product: item,
                  strings: s,
                  isWishlisted: state.isWishlisted(item.id),
                  onTap: () {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute<void>(
                        builder: (_) => ProductDetailScreen(product: item),
                      ),
                    );
                  },
                  onToggleWishlist: () => state.toggleWishlist(item.id),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildStickyActionBar(AppStrings s) {
    final inStock = _currentVariant.stock > 0;
    final hPad = Responsive.horizontalPadding(context);

    return Container(
      padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 14),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
        boxShadow: AppTokens.navShadow,
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ElevatedButton(
              onPressed: inStock ? () => _addToCart(buyNow: false) : null,
              child: Text(s.addToCart),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: inStock ? () => _addToCart(buyNow: true) : null,
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.primaryGreen, width: 1.4),
                foregroundColor: AppColors.primaryGreen,
              ),
              child: Text(s.buyNow),
            ),
          ],
        ),
      ),
    );
  }
}
