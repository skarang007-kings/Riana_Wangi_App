class ProductCategory {
  final String id;
  final String nameId;
  final String nameEn;
  final String groupId;
  final String groupEn;
  final String imageAsset;
  final int productCount;

  const ProductCategory({
    required this.id,
    required this.nameId,
    required this.nameEn,
    required this.groupId,
    required this.groupEn,
    required this.imageAsset,
    required this.productCount,
  });

  String localizedName(bool isId) => isId ? nameId : nameEn;
  String localizedGroup(bool isId) => isId ? groupId : groupEn;

  factory ProductCategory.fromJson(Map<String, dynamic> json) {
    return ProductCategory(
      id: (json['id'] ?? '').toString(),
      nameId: (json['nameId'] ?? json['name_id'] ?? '').toString(),
      nameEn: (json['nameEn'] ?? json['name_en'] ?? '').toString(),
      groupId: (json['groupId'] ?? json['group_id'] ?? '').toString(),
      groupEn: (json['groupEn'] ?? json['group_en'] ?? '').toString(),
      imageAsset: (json['imageUrl'] ?? json['image_url'] ?? 'assets/images/perfume_emerald.png')
          .toString(),
      productCount: (json['productCount'] as num?)?.toInt() ?? 0,
    );
  }
}
