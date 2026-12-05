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
}
