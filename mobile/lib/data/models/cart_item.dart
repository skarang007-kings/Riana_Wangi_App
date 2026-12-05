class CartItem {
  final String productId;
  final String variantId;
  final String variantLabel;
  final String titleId;
  final String titleEn;
  final String imageAsset;
  final int unitPrice;
  final int? originalUnitPrice;
  final int rewardPointsPerUnit;
  final int quantity;
  final bool isSelected;

  const CartItem({
    required this.productId,
    required this.variantId,
    required this.variantLabel,
    required this.titleId,
    required this.titleEn,
    required this.imageAsset,
    required this.unitPrice,
    this.originalUnitPrice,
    required this.rewardPointsPerUnit,
    required this.quantity,
    this.isSelected = true,
  });

  String localizedTitle(bool isId) => isId ? titleId : titleEn;

  int get lineTotal => unitPrice * quantity;

  CartItem copyWith({
    int? quantity,
    bool? isSelected,
  }) {
    return CartItem(
      productId: productId,
      variantId: variantId,
      variantLabel: variantLabel,
      titleId: titleId,
      titleEn: titleEn,
      imageAsset: imageAsset,
      unitPrice: unitPrice,
      originalUnitPrice: originalUnitPrice,
      rewardPointsPerUnit: rewardPointsPerUnit,
      quantity: quantity ?? this.quantity,
      isSelected: isSelected ?? this.isSelected,
    );
  }

  Map<String, dynamic> toJson() => {
    'productId': productId,
    'variantId': variantId,
    'variantLabel': variantLabel,
    'titleId': titleId,
    'titleEn': titleEn,
    'imageAsset': imageAsset,
    'unitPrice': unitPrice,
    'originalUnitPrice': originalUnitPrice,
    'rewardPointsPerUnit': rewardPointsPerUnit,
    'quantity': quantity,
    'isSelected': isSelected,
  };

  factory CartItem.fromJson(Map<String, dynamic> json) {
    return CartItem(
      productId: json['productId'] as String,
      variantId: json['variantId'] as String,
      variantLabel: json['variantLabel'] as String,
      titleId: json['titleId'] as String,
      titleEn: json['titleEn'] as String,
      imageAsset: json['imageAsset'] as String,
      unitPrice: (json['unitPrice'] as num).toInt(),
      originalUnitPrice: (json['originalUnitPrice'] as num?)?.toInt(),
      rewardPointsPerUnit: (json['rewardPointsPerUnit'] as num?)?.toInt() ?? 0,
      quantity: (json['quantity'] as num).toInt(),
      isSelected: json['isSelected'] as bool? ?? true,
    );
  }
}
