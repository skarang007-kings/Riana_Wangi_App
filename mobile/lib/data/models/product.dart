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
}
