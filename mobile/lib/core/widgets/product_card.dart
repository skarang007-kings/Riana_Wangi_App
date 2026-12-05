import 'package:material_ui/material_ui.dart';

import '../../data/models/product.dart';
import '../localization/app_strings.dart';
import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';
import '../utils/formatters.dart';
import 'app_image.dart';

/// Product card closely inspired by the minimal two-column retail reference.
class ProductCard extends StatelessWidget {
  final Product product;
  final AppStrings strings;
  final bool isWishlisted;
  final VoidCallback onTap;
  final VoidCallback onToggleWishlist;

  const ProductCard({
    super.key,
    required this.product,
    required this.strings,
    required this.isWishlisted,
    required this.onTap,
    required this.onToggleWishlist,
  });

  @override
  Widget build(BuildContext context) {
    final hasDiscount = product.hasDiscount;
    final discountText = hasDiscount
        ? AppFormatters.discountPercent(product.originalPrice!, product.price)
        : '';

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppTokens.radiusLg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTokens.radiusLg),
            border: Border.all(color: AppColors.border),
            boxShadow: AppTokens.softCardShadow,
          ),
          padding: const EdgeInsets.all(AppTokens.space8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image stage
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                        ),
                        padding: const EdgeInsets.all(6),
                        child: AppImage(
                          source: product.imageAssets.first,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                    // Top-left label (Discount or Best Seller / New)
                    if (hasDiscount || product.isBestSeller || product.isNewArrival)
                      Positioned(
                        top: 6,
                        left: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: hasDiscount
                                ? AppColors.discountRed
                                : product.isBestSeller
                                    ? AppColors.primaryGreen
                                    : AppColors.darkGreen,
                            borderRadius: BorderRadius.circular(AppTokens.radiusPill),
                          ),
                          child: Text(
                            hasDiscount
                                ? discountText
                                : product.isBestSeller
                                    ? strings.badgeBestSeller
                                    : strings.badgeNewArrival,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    // Top-right wishlist button
                    Positioned(
                      top: 4,
                      right: 4,
                      child: GestureDetector(
                        onTap: onToggleWishlist,
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.92),
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Icon(
                            isWishlisted
                                ? Icons.favorite
                                : Icons.favorite_border,
                            size: 16,
                            color: isWishlisted
                                ? AppColors.discountRed
                                : AppColors.secondaryText,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.space8),
              // Product Title
              Text(
                product.localizedName(strings.isId),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      fontSize: 13.5,
                      height: 1.25,
                    ),
              ),
              const SizedBox(height: 4),
              // Price & Rating Row
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppFormatters.currency(product.price),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryText,
                          ),
                        ),
                        if (hasDiscount)
                          Text(
                            AppFormatters.currency(product.originalPrice!),
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.secondaryText,
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.star_rounded,
                        size: 15,
                        color: AppColors.ratingAmber,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        product.rating.toStringAsFixed(1),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryText,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
