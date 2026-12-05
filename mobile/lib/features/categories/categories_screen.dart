import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/responsive/responsive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/app_image.dart';
import '../../core/widgets/cart_icon_button.dart';
import '../../state/app_state.dart';
import '../catalog/product_catalog_screen.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  String _selectedGroup = 'all';

  void _openCategoryCatalog(String categoryId) {
    final state = context.read<AppState>();
    state.selectCategory(categoryId);
    state.setSearchQuery('');
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const ProductCatalogScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final s = state.strings;
    final hPad = Responsive.horizontalPadding(context);
    final cols = Responsive.categoryGridColumns(context);

    final groups = <String, String>{
      'all': s.allCategories,
      'Wewangian': s.isId ? 'Wewangian' : 'Fragrance',
      'Ruangan': s.isId ? 'Ruangan' : 'Home Scent',
      'Perawatan': s.isId ? 'Perawatan' : 'Body Care',
      'Aromaterapi': s.isId ? 'Aromaterapi' : 'Aromatherapy',
    };

    final visibleCategories = _selectedGroup == 'all'
        ? state.categories
        : state.categories.where((c) => c.groupId == _selectedGroup).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(s.categoriesTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () => _openCategoryCatalog('all'),
          ),
          const CartIconButton(),
          const SizedBox(width: 4),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          // Filter chips matching reference 4th screen
          SliverToBoxAdapter(
            child: SizedBox(
              height: 54,
              child: ListView.separated(
                padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 10),
                scrollDirection: Axis.horizontal,
                itemCount: groups.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, idx) {
                  final entry = groups.entries.elementAt(idx);
                  final active = _selectedGroup == entry.key;
                  return ChoiceChip(
                    label: Text(entry.value),
                    selected: active,
                    onSelected: (_) => setState(() => _selectedGroup = entry.key),
                    selectedColor: AppColors.primaryGreen,
                    backgroundColor: AppColors.surface,
                    labelStyle: TextStyle(
                      color: active ? Colors.white : AppColors.primaryText,
                      fontWeight: FontWeight.w600,
                      fontSize: 12.5,
                    ),
                    side: BorderSide(
                      color: active ? AppColors.primaryGreen : AppColors.border,
                    ),
                    shape: const StadiumBorder(),
                    showCheckmark: false,
                  );
                },
              ),
            ),
          ),

          // Category Grid
          SliverPadding(
            padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 16),
            sliver: SliverGrid(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.9,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final cat = visibleCategories[index];
                  return Material(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppTokens.radiusLg),
                    child: InkWell(
                      onTap: () => _openCategoryCatalog(cat.id),
                      borderRadius: BorderRadius.circular(AppTokens.radiusLg),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius:
                              BorderRadius.circular(AppTokens.radiusLg),
                          border: Border.all(color: AppColors.border),
                          boxShadow: AppTokens.softCardShadow,
                        ),
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          children: [
                            Expanded(
                              child: Container(
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(
                                    AppTokens.radiusMd,
                                  ),
                                ),
                                padding: const EdgeInsets.all(8),
                                child: AppImage(
                                  source: cat.imageAsset,
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              cat.localizedName(s.isId),
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primaryText,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              s.productsCount(cat.productCount),
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.secondaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
                childCount: visibleCategories.length,
              ),
            ),
          ),

          // Bottom promo banner matching reference
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(hPad, 4, hPad, 24),
              child: InkWell(
                onTap: () => _openCategoryCatalog('all'),
                borderRadius: BorderRadius.circular(AppTokens.radiusLg),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.deepForest, AppColors.primaryGreen],
                    ),
                    borderRadius: BorderRadius.circular(AppTokens.radiusLg),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.categoryPromoTitle,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              s.categoryPromoSub,
                              style: const TextStyle(
                                color: AppColors.accentGreen,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        color: Colors.white,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
