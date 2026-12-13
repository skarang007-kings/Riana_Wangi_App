import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/responsive/responsive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_image.dart';
import '../../data/models/order_model.dart';
import '../../data/models/product.dart';
import '../../state/app_state.dart';
import '../cart/cart_screen.dart';
import '../catalog/product_catalog_screen.dart';
import '../checkout/qris_payment_screen.dart';
import '../product_detail/product_detail_screen.dart';

class OrderDetailScreen extends StatefulWidget {
  final String orderId;

  const OrderDetailScreen({super.key, required this.orderId});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  bool _showAllTracking = false;

  String _statusHeading(CustomerOrderStatus status, bool isId) {
    switch (status) {
      case CustomerOrderStatus.waitingPayment:
        return isId ? 'MENUNGGU PEMBAYARAN' : 'WAITING FOR PAYMENT';
      case CustomerOrderStatus.packing:
        return isId ? 'PESANAN SEDANG DIKEMAS' : 'ORDER IS BEING PACKED';
      case CustomerOrderStatus.shipping:
        return isId ? 'PESANAN KAMU SEDANG DIKIRIM' : 'YOUR ORDER IS ON THE WAY';
      case CustomerOrderStatus.completed:
        return isId ? 'PESANAN SELESAI' : 'ORDER COMPLETED';
      case CustomerOrderStatus.cancelled:
        return isId ? 'PESANAN DIBATALKAN' : 'ORDER CANCELLED';
      case CustomerOrderStatus.returnRequested:
        return isId ? 'PENGAJUAN PENGEMBALIAN' : 'RETURN REQUESTED';
    }
  }

  int _activeStepIndex(CustomerOrderStatus status) {
    switch (status) {
      case CustomerOrderStatus.waitingPayment:
        return 0;
      case CustomerOrderStatus.packing:
        return 2;
      case CustomerOrderStatus.shipping:
        return 3;
      case CustomerOrderStatus.completed:
      case CustomerOrderStatus.returnRequested:
        return 4;
      case CustomerOrderStatus.cancelled:
        return 0;
    }
  }

  void _showSellerChatDialog(BuildContext context, CustomerOrder order, bool isId) {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(order.sellerName),
        content: Text(
          isId
              ? 'Halo! Tim Riana Wangi siap membantu terkait pesanan #${order.orderNumber}. Anda dapat menghubungi WhatsApp Official +62 811-0000-0001 atau email support@rianawangi.id.'
              : 'Hello! Riana Wangi support is ready to assist with order #${order.orderNumber}. Contact +62 811-0000-0001 or support@rianawangi.id.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(isId ? 'Tutup' : 'Close'),
          ),
        ],
      ),
    );
  }

  void _confirmReturnRequest(BuildContext context, AppState state, CustomerOrder order) {
    final isId = state.isId;
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(isId ? 'Ajukan Pengembalian?' : 'Request Return?'),
        content: Text(
          isId
              ? 'Pengajuan pengembalian untuk pesanan #${order.orderNumber} akan diteruskan ke tim Riana Wangi.'
              : 'Your return request for order #${order.orderNumber} will be submitted to Riana Wangi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: Text(isId ? 'Batal' : 'Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              state.requestOrderReturn(order.id);
              Navigator.of(dialogCtx).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  duration: const Duration(seconds: 3),
                  content: Text(
                    isId
                        ? 'Pengajuan pengembalian berhasil dikirim.'
                        : 'Return request submitted.',
                  ),
                ),
              );
            },
            child: Text(isId ? 'Ajukan' : 'Submit'),
          ),
        ],
      ),
    );
  }

  void _openStore(BuildContext context) {
    final state = context.read<AppState>();
    state.resetFilters();
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const ProductCatalogScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final isId = state.isId;
    final hPad = Responsive.horizontalPadding(context);
    final isWide = MediaQuery.sizeOf(context).width >= 700;

    final order = state.orders.cast<CustomerOrder?>().firstWhere(
          (o) => o?.id == widget.orderId,
          orElse: () => state.orders.isNotEmpty ? state.orders.first : null,
        );

    if (order == null) {
      return Scaffold(
        appBar: AppBar(title: Text(isId ? 'Detail Pesanan' : 'Order Detail')),
        body: Center(
          child: Text(isId ? 'Pesanan tidak ditemukan.' : 'Order not found.'),
        ),
      );
    }

    final activeIdx = _activeStepIndex(order.status);
    final trackingList = _showAllTracking || order.trackingEvents.length <= 3
        ? order.trackingEvents
        : order.trackingEvents.take(3).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: ListView(
              padding: EdgeInsets.all(hPad),
              children: [
                // Top Bar: < KEMBALI | NO. PESANAN. xxx | STATUS
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(AppTokens.radiusLg),
                    ),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      InkWell(
                        onTap: () => Navigator.of(context).pop(),
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 4,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.arrow_back_ios_new_rounded,
                                size: 15,
                                color: AppColors.secondaryText,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                isId ? 'KEMBALI' : 'BACK',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.secondaryText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 10,
                        runSpacing: 4,
                        children: [
                          Text(
                            'NO. PESANAN. ${order.orderNumber}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primaryText,
                            ),
                          ),
                          const Text(
                            '|',
                            style: TextStyle(color: AppColors.border),
                          ),
                          Text(
                            _statusHeading(order.status, isId),
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: order.status == CustomerOrderStatus.cancelled
                                  ? AppColors.error
                                  : AppColors.primaryGreen,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // 5-Step Horizontal Progress Stepper
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: isWide ? 24 : 10,
                    vertical: 20,
                  ),
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    border: Border(
                      left: BorderSide(color: AppColors.border),
                      right: BorderSide(color: AppColors.border),
                      bottom: BorderSide(color: AppColors.border),
                    ),
                  ),
                  child: _HorizontalOrderStepper(
                    order: order,
                    activeIndex: activeIdx,
                    isId: isId,
                    isWide: isWide,
                  ),
                ),

                // Delivery Estimation & Action Buttons Banner
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: const BoxDecoration(
                    color: Color(0xFFFAFDFB),
                    border: Border(
                      left: BorderSide(color: AppColors.border),
                      right: BorderSide(color: AppColors.border),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 16,
                        runSpacing: 12,
                        children: [
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 500),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  order.status == CustomerOrderStatus.completed
                                      ? (isId
                                          ? 'Pesanan telah tiba pada ${order.completedAtLabel ?? order.estimatedArrivalLabel}.'
                                          : 'Order arrived on ${order.completedAtLabel ?? order.estimatedArrivalLabel}.')
                                      : (isId
                                          ? 'Produk diperkirakan akan sampai pada ${order.estimatedArrivalLabel}.'
                                          : 'Estimated arrival by ${order.estimatedArrivalLabel}.'),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primaryText,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(
                                      Icons.verified_user_outlined,
                                      size: 16,
                                      color: AppColors.primaryGreen,
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        isId
                                            ? 'Garansi Tiba: Dapatkan Voucher Rp10.000 jika pesanan belum tiba ${order.guaranteeDeadlineLabel}.'
                                            : 'On-Time Guarantee: Get Rp10.000 Voucher if not delivered by ${order.guaranteeDeadlineLabel}.',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.secondaryText,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Wrap(
                            spacing: 10,
                            runSpacing: 8,
                            children: [
                              if (order.status == CustomerOrderStatus.waitingPayment)
                                ElevatedButton(
                                  onPressed: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => QrisPaymentScreen(
                                          session: QrisCheckoutSession(
                                            orderId: order.id,
                                            orderNumber: order.orderNumber,
                                            amount: order.totalAmount,
                                            qrisPayload: order.qrisPayload ??
                                                '000201010212RIANA-WANGI-${order.orderNumber}',
                                            expiresAt: order.qrisExpiresAt ??
                                                DateTime.now().add(
                                                  const Duration(minutes: 15),
                                                ),
                                            status: 'PENDING',
                                            isMock: true,
                                            courierCode: 'gosend',
                                            productIds: order.items
                                                .map((e) => e.productId)
                                                .toList(),
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                  child: Text(
                                    isId ? 'Bayar Sekarang' : 'Pay Now',
                                  ),
                                )
                              else if (order.status == CustomerOrderStatus.completed)
                                OutlinedButton(
                                  onPressed: () async {
                                    await state.buyOrderAgain(order);
                                    if (!context.mounted) return;
                                    Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => const CartScreen(),
                                      ),
                                    );
                                  },
                                  child: Text(isId ? 'Beli Lagi' : 'Buy Again'),
                                )
                              else
                                OutlinedButton(
                                  onPressed: order.status ==
                                          CustomerOrderStatus.returnRequested
                                      ? null
                                      : () => _confirmReturnRequest(
                                            context,
                                            state,
                                            order,
                                          ),
                                  child: Text(
                                    isId
                                        ? 'Ajukan Pengembalian'
                                        : 'Request Return',
                                  ),
                                ),
                              OutlinedButton(
                                onPressed: () =>
                                    _showSellerChatDialog(context, order, isId),
                                child: Text(
                                  isId ? 'Hubungi Penjual' : 'Contact Seller',
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Striped Envelope Divider
                const SizedBox(
                  height: 4,
                  child: CustomPaint(painter: _EnvelopeStripePainter()),
                ),

                // Shipping Address & Tracking Timeline
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    border: Border(
                      left: BorderSide(color: AppColors.border),
                      right: BorderSide(color: AppColors.border),
                      bottom: BorderSide(color: AppColors.border),
                    ),
                  ),
                  child: isWide
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 4,
                              child: _AddressBlock(order: order, isId: isId),
                            ),
                            Container(
                              width: 1,
                              height: 220,
                              margin: const EdgeInsets.symmetric(horizontal: 20),
                              color: AppColors.border,
                            ),
                            Expanded(
                              flex: 6,
                              child: _TrackingBlock(
                                order: order,
                                events: trackingList,
                                showAll: _showAllTracking,
                                onToggleShowAll: () => setState(
                                  () => _showAllTracking = !_showAllTracking,
                                ),
                                isId: isId,
                              ),
                            ),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _AddressBlock(order: order, isId: isId),
                            const Divider(height: 28),
                            _TrackingBlock(
                              order: order,
                              events: trackingList,
                              showAll: _showAllTracking,
                              onToggleShowAll: () => setState(
                                () => _showAllTracking = !_showAllTracking,
                              ),
                              isId: isId,
                            ),
                          ],
                        ),
                ),

                const SizedBox(height: 12),

                // Product List & Protection Card
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(AppTokens.radiusLg),
                    ),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryGreen,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              order.sellerBadge,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Text(
                            order.sellerName,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          InkWell(
                            onTap: () =>
                                _showSellerChatDialog(context, order, isId),
                            borderRadius: BorderRadius.circular(4),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primaryGreen,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.chat_bubble_outline,
                                    size: 12,
                                    color: Colors.white,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'Chat',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _openStore(context),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 28),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            icon: const Icon(Icons.storefront_outlined, size: 14),
                            label: Text(
                              isId ? 'Kunjungi Toko' : 'Visit Store',
                              style: const TextStyle(fontSize: 11.5),
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 22),
                      ...order.items.map(
                        (item) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: InkWell(
                            onTap: () {
                              final prod = state.allProducts
                                  .cast<Product?>()
                                  .firstWhere(
                                    (p) => p?.id == item.productId,
                                    orElse: () => null,
                                  );
                              if (prod != null) {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        ProductDetailScreen(product: prod),
                                  ),
                                );
                              }
                            },
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 74,
                                  height: 74,
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: AppColors.border),
                                  ),
                                  child: AppImage(
                                    source: item.imageAsset,
                                    fit: BoxFit.contain,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.localizedName(isId),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13.5,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${isId ? 'Variasi' : 'Variation'}: ${item.variantLabel}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.secondaryText,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'x${item.quantity}',
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    if (item.originalUnitPrice != null &&
                                        item.originalUnitPrice! > item.unitPrice)
                                      Text(
                                        AppFormatters.currency(
                                          item.originalUnitPrice!,
                                        ),
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: AppColors.secondaryText,
                                          decoration:
                                              TextDecoration.lineThrough,
                                        ),
                                      ),
                                    Text(
                                      AppFormatters.currency(item.unitPrice),
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.primaryGreen,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (order.protectionFee > 0)
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.shield_outlined,
                                size: 18,
                                color: AppColors.primaryGreen,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isId
                                          ? 'Proteksi Kemasan Pecah Belah +'
                                          : 'Fragile Packaging Protection +',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      isId
                                          ? 'Aktif selama pengiriman'
                                          : 'Active during transit',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: AppColors.secondaryText,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                '${AppFormatters.currency(order.protectionFee)} x1',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.secondaryText,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),

                // Payment Summary Table
                Container(
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(AppTokens.radiusLg),
                    ),
                    border: Border(
                      left: BorderSide(color: AppColors.border),
                      right: BorderSide(color: AppColors.border),
                      bottom: BorderSide(color: AppColors.border),
                    ),
                  ),
                  child: Column(
                    children: [
                      _SummaryRow(
                        label: isId ? 'Subtotal Produk' : 'Product Subtotal',
                        value: AppFormatters.currency(order.subtotal),
                      ),
                      if (order.protectionFee > 0)
                        _SummaryRow(
                          label: isId
                              ? 'Total Proteksi Produk'
                              : 'Product Protection',
                          value: AppFormatters.currency(order.protectionFee),
                        ),
                      _SummaryRow(
                        label: isId
                            ? 'Subtotal Pengiriman'
                            : 'Shipping Subtotal',
                        value: AppFormatters.currency(order.shippingFee),
                      ),
                      if (order.shippingDiscount > 0)
                        _SummaryRow(
                          label: isId
                              ? 'Diskon Pengiriman (Member/Promo)'
                              : 'Shipping Discount',
                          value:
                              '-${AppFormatters.currency(order.shippingDiscount)}',
                          valueColor: AppColors.primaryGreen,
                        ),
                      if (order.voucherDiscount > 0)
                        _SummaryRow(
                          label: isId
                              ? 'Voucher Spesial Digunakan'
                              : 'Voucher Applied',
                          value:
                              '-${AppFormatters.currency(order.voucherDiscount)}',
                          valueColor: AppColors.primaryGreen,
                        ),
                      if (order.pointsDiscount > 0)
                        _SummaryRow(
                          label: isId
                              ? 'Poin Reward Digunakan'
                              : 'Reward Points Redeemed',
                          value:
                              '-${AppFormatters.currency(order.pointsDiscount)}',
                          valueColor: AppColors.primaryGreen,
                        ),
                      if (order.serviceFee > 0)
                        _SummaryRow(
                          label: isId ? 'Biaya Layanan' : 'Service Fee',
                          value: AppFormatters.currency(order.serviceFee),
                        ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 14,
                        ),
                        decoration: const BoxDecoration(
                          border: Border(
                            top: BorderSide(color: AppColors.border),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isId ? 'Total Pesanan' : 'Order Total',
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  if (order.shippingDiscount > 0 ||
                                      order.voucherDiscount > 0)
                                    Text(
                                      isId
                                          ? 'Dengan Member Riana Wangi, kamu hemat ${AppFormatters.currency(order.shippingDiscount + order.voucherDiscount + order.pointsDiscount)}.'
                                          : 'Saved ${AppFormatters.currency(order.shippingDiscount + order.voucherDiscount + order.pointsDiscount)} with Riana Wangi.',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: AppColors.primaryGreen,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Text(
                              AppFormatters.currency(order.totalAmount),
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primaryGreen,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _SummaryRow(
                        label: isId ? 'Metode Pembayaran' : 'Payment Method',
                        value: order.paymentMethod,
                        isBoldValue: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HorizontalOrderStepper extends StatelessWidget {
  final CustomerOrder order;
  final int activeIndex;
  final bool isId;
  final bool isWide;

  const _HorizontalOrderStepper({
    required this.order,
    required this.activeIndex,
    required this.isId,
    required this.isWide,
  });

  @override
  Widget build(BuildContext context) {
    final steps = [
      (
        Icons.receipt_long_outlined,
        isId ? 'Pesanan Dibuat' : 'Order Placed',
        order.createdAtLabel,
      ),
      (
        Icons.payments_outlined,
        isId
            ? 'Pesanan Dibayarkan\n(${AppFormatters.currency(order.totalAmount)})'
            : 'Order Paid\n(${AppFormatters.currency(order.totalAmount)})',
        order.paidAtLabel ?? '',
      ),
      (
        Icons.local_shipping_outlined,
        isId ? 'Pesanan Dikirimkan' : 'Order Shipped',
        order.shippedAtLabel ?? '',
      ),
      (
        Icons.inventory_2_outlined,
        isId ? 'Dikirim' : 'In Transit',
        '',
      ),
      (
        Icons.star_outline_rounded,
        order.status == CustomerOrderStatus.completed
            ? (isId ? 'Selesai' : 'Completed')
            : (isId ? 'Belum Dinilai' : 'To Rate'),
        order.completedAtLabel ?? '',
      ),
    ];

    final circleSize = isWide ? 48.0 : 34.0;
    final iconSize = isWide ? 22.0 : 17.0;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: List.generate(steps.length, (i) {
        final step = steps[i];
        final isCancelled = order.status == CustomerOrderStatus.cancelled;
        final isCompleted = !isCancelled && i < activeIndex;
        final isCurrent = !isCancelled && i == activeIndex;
        final isReached = isCompleted || isCurrent;

        final circleBg = isCurrent
            ? AppColors.primaryGreen
            : Colors.white;
        final circleBorder = isReached
            ? AppColors.primaryGreen
            : AppColors.border;
        final iconColor = isCurrent
            ? Colors.white
            : isReached
                ? AppColors.primaryGreen
                : AppColors.secondaryText;

        return Expanded(
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 3,
                      color: i == 0
                          ? Colors.transparent
                          : (!isCancelled && i <= activeIndex)
                              ? AppColors.primaryGreen
                              : AppColors.border,
                    ),
                  ),
                  Container(
                    width: circleSize,
                    height: circleSize,
                    decoration: BoxDecoration(
                      color: circleBg,
                      shape: BoxShape.circle,
                      border: Border.all(color: circleBorder, width: 2.2),
                    ),
                    child: Icon(step.$1, size: iconSize, color: iconColor),
                  ),
                  Expanded(
                    child: Container(
                      height: 3,
                      color: i == steps.length - 1
                          ? Colors.transparent
                          : (!isCancelled && i < activeIndex)
                              ? AppColors.primaryGreen
                              : AppColors.border,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Text(
                  step.$2,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: isWide ? 12 : 10,
                    fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
                    color: isReached
                        ? AppColors.primaryText
                        : AppColors.secondaryText,
                  ),
                ),
              ),
              if (step.$3.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(
                  step.$3,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: isWide ? 10.5 : 9,
                    color: AppColors.secondaryText,
                  ),
                ),
              ],
            ],
          ),
        );
      }),
    );
  }
}

class _AddressBlock extends StatelessWidget {
  final CustomerOrder order;
  final bool isId;

  const _AddressBlock({required this.order, required this.isId});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isId ? 'Alamat Pengiriman' : 'Shipping Address',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          order.recipientName,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        ),
        const SizedBox(height: 4),
        Text(
          order.recipientPhone,
          style: const TextStyle(fontSize: 12.5, color: AppColors.secondaryText),
        ),
        const SizedBox(height: 4),
        Text(
          order.shippingAddress,
          style: const TextStyle(
            fontSize: 12.5,
            color: AppColors.secondaryText,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}

class _TrackingBlock extends StatelessWidget {
  final CustomerOrder order;
  final List<OrderTrackingEvent> events;
  final bool showAll;
  final VoidCallback onToggleShowAll;
  final bool isId;

  const _TrackingBlock({
    required this.order,
    required this.events,
    required this.showAll,
    required this.onToggleShowAll,
    required this.isId,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                order.courierName,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryText,
                ),
              ),
              Text(
                order.trackingNumber,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.secondaryText,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        ...List.generate(events.length, (i) {
          final ev = events[i];
          final isLast = i == events.length - 1;
          final detail = ev.localizedDetail(isId);

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 90,
                child: Text(
                  ev.timeLabel,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: ev.isLatest ? FontWeight.w700 : FontWeight.w500,
                    color: ev.isLatest
                        ? AppColors.primaryText
                        : AppColors.secondaryText,
                  ),
                ),
              ),
              Column(
                children: [
                  Container(
                    width: ev.isLatest ? 24 : 10,
                    height: ev.isLatest ? 24 : 10,
                    margin: EdgeInsets.symmetric(
                      horizontal: ev.isLatest ? 0 : 7,
                    ),
                    decoration: BoxDecoration(
                      color: ev.isLatest
                          ? AppColors.primaryGreen
                          : AppColors.border,
                      shape: BoxShape.circle,
                    ),
                    child: ev.isLatest
                        ? const Icon(
                            Icons.local_shipping_outlined,
                            size: 13,
                            color: Colors.white,
                          )
                        : null,
                  ),
                  if (!isLast)
                    Container(
                      width: 1.5,
                      height: detail != null ? 42 : 28,
                      color: AppColors.border,
                    ),
                ],
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ev.localizedTitle(isId),
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight:
                              ev.isLatest ? FontWeight.w700 : FontWeight.w500,
                          color: ev.isLatest
                              ? AppColors.primaryGreen
                              : AppColors.secondaryText,
                        ),
                      ),
                      if (detail != null && detail.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          detail,
                          style: TextStyle(
                            fontSize: 12,
                            color: ev.isLatest
                                ? AppColors.primaryGreen
                                : AppColors.secondaryText,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          );
        }),
        if (order.trackingEvents.length > 3)
          Padding(
            padding: const EdgeInsets.only(left: 124),
            child: InkWell(
              onTap: onToggleShowAll,
              child: Text(
                showAll
                    ? (isId ? 'Sembunyikan' : 'Show Less')
                    : (isId ? 'Lihat Lainnya' : 'View More'),
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1D4ED8),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final bool isBoldValue;

  const _SummaryRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.isBoldValue = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.secondaryText,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isBoldValue ? FontWeight.w700 : FontWeight.w600,
              color: valueColor ?? AppColors.primaryText,
            ),
          ),
        ],
      ),
    );
  }
}

class _EnvelopeStripePainter extends CustomPainter {
  const _EnvelopeStripePainter();

  @override
  void paint(Canvas canvas, Size size) {
    const segWidth = 28.0;
    const gap = 8.0;
    final greenPaint = Paint()..color = AppColors.primaryGreen;
    final darkPaint = Paint()..color = AppColors.darkGreen;
    final accentPaint = Paint()..color = const Color(0xFFEF4444);

    double x = -10;
    int idx = 0;
    while (x < size.width + 20) {
      final path = Path()
        ..moveTo(x, size.height)
        ..lineTo(x + 10, 0)
        ..lineTo(x + 10 + segWidth, 0)
        ..lineTo(x + segWidth, size.height)
        ..close();
      final paint = idx % 3 == 0
          ? accentPaint
          : idx % 3 == 1
              ? greenPaint
              : darkPaint;
      canvas.drawPath(path, paint);
      x += segWidth + gap;
      idx++;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
