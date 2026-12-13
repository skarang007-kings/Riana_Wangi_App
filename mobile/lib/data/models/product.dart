class ProductVariant {
  final String id;
  final String label;
  final int price;
  final int? originalPrice;
  final int stock;

  const ProductVariant({
    required this.id,
    required this.label,
    required this.price,
    this.originalPrice,
    required this.stock,
  });

  factory ProductVariant.fromJson(Map<String, dynamic> json) {
    return ProductVariant(
      id: (json['id'] ?? '').toString(),
      label: (json['label'] ?? 'Standard').toString(),
      price: (json['price'] as num?)?.toInt() ?? 0,
      originalPrice: (json['originalPrice'] as num?)?.toInt(),
      stock: (json['stock'] as num?)?.toInt() ?? 0,
    );
  }
}

class Product {
  final String id;
  final String categoryId;
  final String nameId;
  final String nameEn;
  final String subtitleId;
  final String subtitleEn;
  final String descriptionId;
  final String descriptionEn;
  final List<String> imageAssets;
  final int price;
  final int? originalPrice;
  final double rating;
  final int reviewCount;
  final int stock;
  final bool isBestSeller;
  final bool isNewArrival;
  final bool isPopular;
  final bool isRecommended;
  final int rewardPoints;
  final List<ProductVariant> variants;

  const Product({
    required this.id,
    required this.categoryId,
    required this.nameId,
    required this.nameEn,
    required this.subtitleId,
    required this.subtitleEn,
    required this.descriptionId,
    required this.descriptionEn,
    required this.imageAssets,
    required this.price,
    this.originalPrice,
    required this.rating,
    required this.reviewCount,
    required this.stock,
    this.isBestSeller = false,
    this.isNewArrival = false,
    this.isPopular = false,
    this.isRecommended = false,
    required this.rewardPoints,
    required this.variants,
  });

  String localizedName(bool isId) => isId ? nameId : nameEn;
  String localizedSubtitle(bool isId) => isId ? subtitleId : subtitleEn;
  String localizedDescription(bool isId) => isId ? descriptionId : descriptionEn;

  bool get hasDiscount => originalPrice != null && originalPrice! > price;

  factory Product.fromJson(Map<String, dynamic> json) {
    final rawImages = (json['images'] as List<dynamic>? ?? const [])
        .map((e) => e.toString())
        .where((e) => e.isNotEmpty)
        .toList();
    final rawVariants = (json['variants'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(ProductVariant.fromJson)
        .toList();
    final price = (json['price'] as num?)?.toInt() ?? 0;

    return Product(
      id: (json['id'] ?? '').toString(),
      categoryId: (json['categoryId'] ?? json['category_id'] ?? 'perfume').toString(),
      nameId: (json['nameId'] ?? json['name_id'] ?? '').toString(),
      nameEn: (json['nameEn'] ?? json['name_en'] ?? '').toString(),
      subtitleId: (json['subtitleId'] ?? json['subtitle_id'] ?? '').toString(),
      subtitleEn: (json['subtitleEn'] ?? json['subtitle_en'] ?? '').toString(),
      descriptionId: (json['descriptionId'] ?? json['description_id'] ?? '').toString(),
      descriptionEn: (json['descriptionEn'] ?? json['description_en'] ?? '').toString(),
      imageAssets: rawImages.isNotEmpty
          ? rawImages
          : const ['assets/images/perfume_emerald.png'],
      price: price,
      originalPrice: (json['originalPrice'] ?? json['original_price'] as num?)?.toInt(),
      rating: ((json['rating'] as num?)?.toDouble() ?? 5.0),
      reviewCount: (json['reviewCount'] ?? json['review_count'] as num?)?.toInt() ?? 0,
      stock: (json['stock'] as num?)?.toInt() ?? 0,
      isBestSeller: json['isBestSeller'] == true || json['is_best_seller'] == true,
      isNewArrival: json['isNewArrival'] == true || json['is_new_arrival'] == true,
      isPopular: json['isPopular'] == true || json['is_popular'] == true,
      isRecommended: json['isRecommended'] == true || json['is_recommended'] == true,
      rewardPoints: (json['rewardPoints'] ?? json['reward_points'] as num?)?.toInt() ?? 0,
      variants: rawVariants.isNotEmpty
          ? rawVariants
          : [
              ProductVariant(
                id: '${json['id'] ?? 'var'}-std',
                label: 'Standard',
                price: price,
                stock: (json['stock'] as num?)?.toInt() ?? 10,
              ),
            ],
    );
  }
}
