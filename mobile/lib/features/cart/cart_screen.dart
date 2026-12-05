import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/localization/app_strings.dart';
import '../../core/responsive/responsive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_image.dart';
import '../../core/widgets/quantity_stepper.dart';
import '../../core/widgets/state_views.dart';
import '../../data/models/cart_item.dart';
import '../../state/app_state.dart';
import '../catalog/product_catalog_screen.dart';
import '../checkout/checkout_preview_screen.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final _voucherController = TextEditingController();

  @override
  void dispose() {
    _voucherController.dispose();
    super.dispose();
  }

  void _applyVoucher(AppState state, AppStrings s) {
    final success = state.applyVoucher(_voucherController.text);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(success ? s.voucherApplied : s.voucherInvalid),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final s = state.strings;
    final hPad = Responsive.horizontalPadding(context);
    final isWideTablet = MediaQuery.sizeOf(context).width >= 820;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(s.yourCart),
        actions: [
          if (state.selectedCartItems.isNotEmpty)
            IconButton(
              tooltip: s.deleteSelected,
              icon: const Icon(Icons.delete_outline),
              onPressed: state.clearSelectedCartItems,
            ),
        ],
      ),
      body: state.cartItems.isEmpty
          ? AppEmptyState(
              icon: Icons.shopping_bag_outlined,
              title: s.emptyCartTitle,
              subtitle: s.emptyCartSub,
              actionLabel: s.browseProducts,
              onAction: () {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute<void>(
                    builder: (_) => const ProductCatalogScreen(),
                  ),
                );
              },
            )
          : isWideTablet
              ? _buildTabletBody(context, state, s, hPad)
              : _buildPhoneBody(context, state, s, hPad),
    );
  }

  Widget _buildPhoneBody(
    BuildContext context,
    AppState state,
    AppStrings s,
    double hPad,
  ) {
    return Column(
      children: [
        _buildSelectAllHeader(state, s, hPad),
        Expanded(
          child: ListView.separated(
            padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 20),
            itemCount: state.cartItems.length + 1,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              if (index < state.cartItems.length) {
                return _CartItemTile(
                  item: state.cartItems[index],
                  state: state,
                  s: s,
                );
              }
              return Column(
                children: [
                  _VoucherAndPointsCard(
                    state: state,
                    s: s,
                    voucherController: _voucherController,
                    onApplyVoucher: () => _applyVoucher(state, s),
                  ),
                  const SizedBox(height: 12),
                  _CartSummaryCard(state: state, s: s),
                ],
              );
            },
          ),
        ),
        _buildCheckoutBottomBar(context, state, s, hPad),
      ],
    );
  }

  Widget _buildTabletBody(
    BuildContext context,
    AppState state,
    AppStrings s,
    double hPad,
  ) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1120),
        child: Padding(
          padding: EdgeInsets.all(hPad),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 6,
                child: Column(
                  children: [
                    _buildSelectAllHeader(state, s, 0),
                    const SizedBox(height: 12),
                    Expanded(
                      child: ListView.separated(
                        itemCount: state.cartItems.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (_, index) => _CartItemTile(
                          item: state.cartItems[index],
                          state: state,
                          s: s,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 24),
              Expanded(
                flex: 4,
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      _VoucherAndPointsCard(
                        state: state,
                        s: s,
                        voucherController: _voucherController,
                        onApplyVoucher: () => _applyVoucher(state, s),
                      ),
                      const SizedBox(height: 14),
                      _CartSummaryCard(state: state, s: s),
                      const SizedBox(height: 16),
                      _CheckoutCtaButtons(state: state, s: s),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSelectAllHeader(AppState state, AppStrings s, double hPad) {
    return Container(
      color: AppColors.surface,
      padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 6),
      child: Row(
        children: [
          Checkbox(
            value: state.areAllCartItemsSelected,
            activeColor: AppColors.primaryGreen,
            onChanged: (v) => state.toggleSelectAllCart(v ?? false),
          ),
          Text(
            s.selectAll,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
          ),
          const Spacer(),
          Text(
            '${state.selectedCartItems.length}/${state.cartItems.length}',
            style: const TextStyle(
              color: AppColors.secondaryText,
              fontSize: 12.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCheckoutBottomBar(
    BuildContext context,
    AppState state,
    AppStrings s,
    double hPad,
  ) {
    return Container(
      padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 14),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
        boxShadow: AppTokens.navShadow,
      ),
      child: SafeArea(
        top: false,
        child: _CheckoutCtaButtons(state: state, s: s),
      ),
    );
  }
}

class _CartItemTile extends StatelessWidget {
  final CartItem item;
  final AppState state;
  final AppStrings s;

  const _CartItemTile({
    required this.item,
    required this.state,
    required this.s,
  });

  @override
  Widget build(BuildContext context) {
    final wishlisted = state.isWishlisted(item.productId);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Checkbox(
            value: item.isSelected,
            activeColor: AppColors.primaryGreen,
            onChanged: (_) =>
                state.toggleCartItemSelected(item.productId, item.variantId),
          ),
          Container(
            width: 74,
            height: 74,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppTokens.radiusMd),
              border: Border.all(color: AppColors.border),
            ),
            padding: const EdgeInsets.all(6),
            child: AppImage(source: item.imageAsset, fit: BoxFit.contain),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        item.localizedTitle(s.isId),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => state.toggleWishlist(item.productId),
                      child: Icon(
                        wishlisted ? Icons.favorite : Icons.favorite_border,
                        size: 18,
                        color: wishlisted
                            ? AppColors.discountRed
                            : AppColors.secondaryText,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  item.variantLabel,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.secondaryText,
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      Text(
                        AppFormatters.currency(item.unitPrice),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          QuantityStepper(
                            compact: true,
                            quantity: item.quantity,
                            onDecrement: () => state.updateCartQuantity(
                              item.productId,
                              item.variantId,
                              item.quantity - 1,
                            ),
                            onIncrement: () => state.updateCartQuantity(
                              item.productId,
                              item.variantId,
                              item.quantity + 1,
                            ),
                          ),
                          const SizedBox(width: 4),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(
                              Icons.close,
                              size: 18,
                              color: AppColors.secondaryText,
                            ),
                            onPressed: () => state.removeCartItem(
                              item.productId,
                              item.variantId,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _VoucherAndPointsCard extends StatelessWidget {
  final AppState state;
  final AppStrings s;
  final TextEditingController voucherController;
  final VoidCallback onApplyVoucher;

  const _VoucherAndPointsCard({
    required this.state,
    required this.s,
    required this.voucherController,
    required this.onApplyVoucher,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: TextField(
                    controller: voucherController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: InputDecoration(
                      hintText: s.voucherHint,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 0,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: onApplyVoucher,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(82, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                ),
                child: Text(s.applyVoucher),
              ),
            ],
          ),
          if (state.appliedVoucherCode != null) ...[
            const SizedBox(height: 8),
            InputChip(
              label: Text(
                '${state.appliedVoucherCode} (-${AppFormatters.currency(state.voucherDiscountAmount)})',
                style: const TextStyle(
                  color: AppColors.darkGreen,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
              backgroundColor: AppColors.softGreenTint,
              side: BorderSide.none,
              onDeleted: state.removeVoucher,
            ),
          ],
          const Divider(height: 22),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.usePointsTitle,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      s.availablePointsSub(
                        state.user.rewardPoints,
                        AppFormatters.currency(state.maxRedeemablePointsValue),
                      ),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: state.useRewardPoints,
                activeThumbColor: AppColors.primaryGreen,
                onChanged: state.maxRedeemablePointsValue > 0
                    ? state.toggleUseRewardPoints
                    : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CartSummaryCard extends StatelessWidget {
  final AppState state;
  final AppStrings s;

  const _CartSummaryCard({required this.state, required this.s});

  @override
  Widget build(BuildContext context) {
    final shipping = state.estimatedShippingCost;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          _row(s.subtotal, AppFormatters.currency(state.cartSubtotal)),
          if (state.voucherDiscountAmount > 0) ...[
            const SizedBox(height: 8),
            _row(
              s.discount,
              '-${AppFormatters.currency(state.voucherDiscountAmount)}',
              valueColor: AppColors.primaryGreen,
            ),
          ],
          if (state.appliedPointsDiscount > 0) ...[
            const SizedBox(height: 8),
            _row(
              s.pointsDiscount,
              '-${AppFormatters.currency(state.appliedPointsDiscount)}',
              valueColor: AppColors.primaryGreen,
            ),
          ],
          const SizedBox(height: 8),
          _row(
            s.shippingEstimate,
            shipping == 0 ? s.free : AppFormatters.currency(shipping),
            valueColor: shipping == 0 ? AppColors.primaryGreen : null,
          ),
          const Divider(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  s.total,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                AppFormatters.currency(state.cartTotal),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryText,
                ),
              ),
            ],
          ),
          if (state.estimatedEarnedPoints > 0) ...[
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                s.estimatedPoints(state.estimatedEarnedPoints),
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primaryGreen,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _row(String label, String value, {Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13.5,
              color: AppColors.secondaryText,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: valueColor ?? AppColors.primaryText,
          ),
        ),
      ],
    );
  }
}

class _CheckoutCtaButtons extends StatelessWidget {
  final AppState state;
  final AppStrings s;

  const _CheckoutCtaButtons({required this.state, required this.s});

  @override
  Widget build(BuildContext context) {
    final canCheckout = state.selectedCartItems.isNotEmpty;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ElevatedButton(
          onPressed: canCheckout
              ? () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const CheckoutPreviewScreen(),
                    ),
                  );
                }
              : null,
          child: Text(s.proceedToCheckout),
        ),
        const SizedBox(height: 6),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(s.continueShopping),
        ),
      ],
    );
  }
}
