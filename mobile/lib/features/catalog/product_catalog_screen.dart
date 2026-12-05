import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/localization/app_strings.dart';
import '../../core/responsive/responsive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/cart_icon_button.dart';
import '../../core/widgets/product_card.dart';
import '../../core/widgets/state_views.dart';
import '../../state/app_state.dart';
import '../product_detail/product_detail_screen.dart';

class ProductCatalogScreen extends StatefulWidget {
  const ProductCatalogScreen({super.key});

  @override
  State<ProductCatalogScreen> createState() => _ProductCatalogScreenState();
}

class _ProductCatalogScreenState extends State<ProductCatalogScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: context.read<AppState>().searchQuery,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showFilterSheet(BuildContext context, AppState state, AppStrings s) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => StatefulBuilder(
        builder: (context, setModalState) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(s.filter, style: Theme.of(context).textTheme.titleLarge),
                      TextButton(
                        onPressed: () {
                          _searchController.clear();
                          state.resetFilters();
                          Navigator.pop(context);
                        },
                        child: Text(s.resetFilter),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(s.categoriesTitle,
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _filterChip(
                        label: s.allCategories,
                        selected: state.selectedCategoryId == 'all',
                        onTap: () {
                          state.selectCategory('all');
                          setModalState(() {});
                        },
                      ),
                      ...state.categories.map(
                        (c) => _filterChip(
                          label: c.localizedName(s.isId),
                          selected: state.selectedCategoryId == c.id,
                          onTap: () {
                            state.selectCategory(c.id);
                            setModalState(() {});
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(s.price, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _filterChip(
                        label: s.priceAll,
                        selected: state.priceFilter == PriceFilter.all,
                        onTap: () {
                          state.setPriceFilter(PriceFilter.all);
                          setModalState(() {});
                        },
                      ),
                      _filterChip(
                        label: s.priceUnder150,
                        selected: state.priceFilter == PriceFilter.under150,
                        onTap: () {
                          state.setPriceFilter(PriceFilter.under150);
                          setModalState(() {});
                        },
                      ),
                      _filterChip(
                        label: s.price150To300,
                        selected: state.priceFilter == PriceFilter.mid150To300,
                        onTap: () {
                          state.setPriceFilter(PriceFilter.mid150To300);
                          setModalState(() {});
                        },
                      ),
                      _filterChip(
                        label: s.priceAbove300,
                        selected: state.priceFilter == PriceFilter.above300,
                        onTap: () {
                          state.setPriceFilter(PriceFilter.above300);
                          setModalState(() {});
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(s.apply),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showSortSheet(BuildContext context, AppState state, AppStrings s) {
    final options = [
      (CatalogSort.popular, s.sortPopular),
      (CatalogSort.priceLow, s.sortPriceLow),
      (CatalogSort.priceHigh, s.sortPriceHigh),
      (CatalogSort.rating, s.sortRating),
    ];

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
              Text(s.sort, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              ...options.map((entry) {
                final selected = state.sortOrder == entry.$1;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    entry.$2,
                    style: TextStyle(
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected
                          ? AppColors.primaryGreen
                          : AppColors.primaryText,
                    ),
                  ),
                  trailing: selected
                      ? const Icon(Icons.check_circle, color: AppColors.primaryGreen)
                      : null,
                  onTap: () {
                    state.setSortOrder(entry.$1);
                    Navigator.pop(context);
                  },
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _filterChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.primaryGreen,
      backgroundColor: AppColors.background,
      labelStyle: TextStyle(
        color: selected ? Colors.white : AppColors.primaryText,
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
      ),
      side: BorderSide(
        color: selected ? AppColors.primaryGreen : AppColors.border,
      ),
      shape: const StadiumBorder(),
      showCheckmark: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final s = state.strings;
    final products = state.filteredProducts;
    final hPad = Responsive.horizontalPadding(context);
    final cols = Responsive.productGridColumns(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.only(right: 4),
          child: SizedBox(
            height: 42,
            child: TextField(
              controller: _searchController,
              onChanged: state.setSearchQuery,
              decoration: InputDecoration(
                hintText: s.searchHint,
                prefixIcon: const Icon(Icons.search, size: 19),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          state.setSearchQuery('');
                        },
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
              ),
            ),
          ),
        ),
        actions: const [
          CartIconButton(),
          SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          // Quick filter pills row matching reference 5th screen
          Container(
            color: AppColors.surface,
            padding: EdgeInsets.fromLTRB(hPad, 6, hPad, 10),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _QuickDropdownPill(
                    label: state.selectedCategoryId == 'all'
                        ? s.allCategories
                        : state.categories
                            .firstWhere((c) => c.id == state.selectedCategoryId)
                            .localizedName(s.isId),
                    active: true,
                    onTap: () => _showFilterSheet(context, state, s),
                  ),
                  const SizedBox(width: 8),
                  _QuickDropdownPill(
                    label: s.price,
                    active: state.priceFilter != PriceFilter.all,
                    onTap: () => _showFilterSheet(context, state, s),
                  ),
                  const SizedBox(width: 8),
                  _QuickDropdownPill(
                    label: s.rating,
                    active: state.sortOrder == CatalogSort.rating,
                    onTap: () => _showSortSheet(context, state, s),
                  ),
                ],
              ),
            ),
          ),

          // Product Grid / States
          Expanded(
            child: state.isCatalogLoading
                ? const AppLoadingState()
                : state.catalogError != null
                    ? AppErrorState(
                        message: state.catalogError!,
                        retryLabel: s.apply,
                        onRetry: state.refreshCatalog,
                      )
                    : products.isEmpty
                        ? AppEmptyState(
                            icon: Icons.search_off_rounded,
                            title: s.emptyCatalogTitle,
                            subtitle: s.emptyCatalogSub,
                            actionLabel: s.resetFilter,
                            onAction: () {
                              _searchController.clear();
                              state.resetFilters();
                            },
                          )
                        : RefreshIndicator(
                            color: AppColors.primaryGreen,
                            onRefresh: state.refreshCatalog,
                            child: GridView.builder(
                              padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 20),
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: cols,
                                mainAxisSpacing: 12,
                                crossAxisSpacing: 12,
                                childAspectRatio:
                                    Responsive.productCardAspectRatio(context),
                              ),
                              itemCount: products.length,
                              itemBuilder: (context, index) {
                                final product = products[index];
                                return ProductCard(
                                  product: product,
                                  strings: s,
                                  isWishlisted: state.isWishlisted(product.id),
                                  onTap: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => ProductDetailScreen(
                                          product: product,
                                        ),
                                      ),
                                    );
                                  },
                                  onToggleWishlist: () =>
                                      state.toggleWishlist(product.id),
                                );
                              },
                            ),
                          ),
          ),

          // Bottom pinned Filter & Sort bar matching reference 5th screen
          Container(
            padding: EdgeInsets.fromLTRB(hPad, 10, hPad, 12),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _showFilterSheet(context, state, s),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 44),
                      ),
                      icon: const Icon(Icons.filter_alt_outlined, size: 18),
                      label: Text(s.filter),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _showSortSheet(context, state, s),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 44),
                      ),
                      icon: const Icon(Icons.swap_vert_rounded, size: 18),
                      label: Text(s.sort),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickDropdownPill extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _QuickDropdownPill({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: active ? AppColors.primaryGreen : AppColors.background,
          borderRadius: BorderRadius.circular(AppTokens.radiusPill),
          border: Border.all(
            color: active ? AppColors.primaryGreen : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: active ? Colors.white : AppColors.primaryText,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 16,
              color: active ? Colors.white : AppColors.secondaryText,
            ),
          ],
        ),
      ),
    );
  }
}
