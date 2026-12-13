import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/responsive/responsive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_image.dart';
import '../../core/widgets/cart_icon_button.dart';
import '../../data/models/order_model.dart';
import '../../data/models/product.dart';
import '../../state/app_state.dart';
import '../cart/cart_screen.dart';
import '../catalog/product_catalog_screen.dart';
import '../checkout/qris_payment_screen.dart';
import '../product_detail/product_detail_screen.dart';
import 'order_detail_screen.dart';

enum _OrderFilterTab {
  all,
  waitingPayment,
  packing,
  shipping,
  completed,
  cancelled,
  returnRequested,
}

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  _OrderFilterTab _selectedTab = _OrderFilterTab.all;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _tabLabel(_OrderFilterTab tab, List<CustomerOrder> all, bool isId) {
    switch (tab) {
      case _OrderFilterTab.all:
        return isId ? 'Semua' : 'All';
      case _OrderFilterTab.waitingPayment:
        return isId ? 'Belum Bayar' : 'Unpaid';
      case _OrderFilterTab.packing:
        return isId ? 'Sedang Dikemas' : 'Packing';
      case _OrderFilterTab.shipping:
        final count = all
            .where((o) => o.status == CustomerOrderStatus.shipping)
            .length;
        final base = isId ? 'Dikirim' : 'Shipping';
        return count > 0 ? '$base ($count)' : base;
      case _OrderFilterTab.completed:
        return isId ? 'Selesai' : 'Completed';
      case _OrderFilterTab.cancelled:
        return isId ? 'Dibatalkan' : 'Cancelled';
      case _OrderFilterTab.returnRequested:
        return isId ? 'Pengembalian Barang' : 'Returns';
    }
  }

  bool _matchesTab(CustomerOrder order, _OrderFilterTab tab) {
    switch (tab) {
      case _OrderFilterTab.all:
        return true;
      case _OrderFilterTab.waitingPayment:
        return order.status == CustomerOrderStatus.waitingPayment;
      case _OrderFilterTab.packing:
        return order.status == CustomerOrderStatus.packing;
      case _OrderFilterTab.shipping:
        return order.status == CustomerOrderStatus.shipping;
      case _OrderFilterTab.completed:
        return order.status == CustomerOrderStatus.completed;
      case _OrderFilterTab.cancelled:
        return order.status == CustomerOrderStatus.cancelled;
      case _OrderFilterTab.returnRequested:
        return order.status == CustomerOrderStatus.returnRequested;
    }
  }

  String _statusBadgeText(CustomerOrderStatus status, bool isId) {
    switch (status) {
      case CustomerOrderStatus.waitingPayment:
        return isId ? 'BELUM BAYAR' : 'UNPAID';
      case CustomerOrderStatus.packing:
        return isId ? 'SEDANG DIKEMAS' : 'PACKING';
      case CustomerOrderStatus.shipping:
        return isId ? 'DIKIRIM' : 'SHIPPING';
      case CustomerOrderStatus.completed:
        return isId ? 'SELESAI' : 'COMPLETED';
      case CustomerOrderStatus.cancelled:
        return isId ? 'DIBATALKAN' : 'CANCELLED';
      case CustomerOrderStatus.returnRequested:
        return isId ? 'PENGEMBALIAN' : 'RETURN';
    }
  }

  void _openSellerContact(BuildContext context, CustomerOrder order, bool isId) {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(order.sellerName),
        content: Text(
          isId
              ? 'Hubungi Riana Wangi Care mengenai pesanan #${order.orderNumber} melalui WhatsApp +62 811-0000-0001 atau email support@rianawangi.id.'
              : 'Contact Riana Wangi Care regarding order #${order.orderNumber} via WhatsApp +62 811-0000-0001 or support@rianawangi.id.',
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

  void _openDetail(BuildContext context, CustomerOrder order) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OrderDetailScreen(orderId: order.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final s = state.strings;
    final isId = s.isId;
    final hPad = Responsive.horizontalPadding(context);
    final allOrders = state.orders;

    final filtered = allOrders.where((order) {
      if (!_matchesTab(order, _selectedTab)) return false;
      final q = _searchQuery.trim().toLowerCase();
      if (q.isEmpty) return true;
      final matchOrderNo = order.orderNumber.toLowerCase().contains(q);
      final matchSeller = order.sellerName.toLowerCase().contains(q);
      final matchProduct = order.items.any(
        (i) =>
            i.nameId.toLowerCase().contains(q) ||
            i.nameEn.toLowerCase().contains(q),
      );
      return matchOrderNo || matchSeller || matchProduct;
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(s.ordersTitle),
        actions: const [CartIconButton(), SizedBox(width: 4)],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: Column(
            children: [
              // Horizontal Status Tabs (matching Photo 1)
              Container(
                color: AppColors.surface,
                width: double.infinity,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.symmetric(horizontal: hPad),
                  child: Row(
                    children: _OrderFilterTab.values.map((tab) {
                      final active = tab == _selectedTab;
                      return InkWell(
                        onTap: () => setState(() => _selectedTab = tab),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 13,
                          ),
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                width: 2.5,
                                color: active
                                    ? AppColors.primaryGreen
                                    : Colors.transparent,
                              ),
                            ),
                          ),
                          child: Text(
                            _tabLabel(tab, allOrders, isId),
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight:
                                  active ? FontWeight.w700 : FontWeight.w500,
                              color: active
                                  ? AppColors.primaryGreen
                                  : AppColors.primaryText,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              const Divider(height: 1),

              // Search bar (matching Photo 1)
              Padding(
                padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 8),
                child: TextField(
                  controller: _searchController,
                  onChanged: (v) => setState(() => _searchQuery = v),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: const Color(0xFFEDEDED),
                    prefixIcon: const Icon(
                      Icons.search,
                      color: AppColors.secondaryText,
                    ),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    hintText: isId
                        ? 'Kamu bisa cari berdasarkan Nama Penjual, No. Pesanan atau Nama Produk'
                        : 'Search by Seller Name, Order Number, or Product Name',
                    hintStyle: const TextStyle(
                      fontSize: 13,
                      color: AppColors.secondaryText,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),

              // Orders List
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.inventory_2_outlined,
                                size: 54,
                                color: AppColors.secondaryText,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                isId
                                    ? 'Belum ada pesanan pada kategori ini'
                                    : 'No orders found in this tab',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 10),
                              OutlinedButton(
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {
                                    _searchQuery = '';
                                    _selectedTab = _OrderFilterTab.all;
                                  });
                                },
                                child: Text(
                                  isId ? 'Tampilkan Semua' : 'Show All',
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: EdgeInsets.fromLTRB(hPad, 4, hPad, 24),
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final order = filtered[index];
                          final latestTrack = order.trackingEvents.isNotEmpty
                              ? order.trackingEvents.first
                              : null;
                          final trackingLine = latestTrack != null
                              ? (latestTrack.localizedDetail(isId) ??
                                  latestTrack.localizedTitle(isId))
                              : '';

                          return InkWell(
                            onTap: () => _openDetail(context, order),
                            borderRadius:
                                BorderRadius.circular(AppTokens.radiusLg),
                            child: Container(
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius:
                                    BorderRadius.circular(AppTokens.radiusLg),
                                border: Border.all(color: AppColors.border),
                                boxShadow: AppTokens.softCardShadow,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // Card Header
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      14,
                                      12,
                                      14,
                                      10,
                                    ),
                                    child: Wrap(
                                      alignment: WrapAlignment.spaceBetween,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      spacing: 10,
                                      runSpacing: 8,
                                      children: [
                                        Wrap(
                                          spacing: 8,
                                          runSpacing: 6,
                                          crossAxisAlignment:
                                              WrapCrossAlignment.center,
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 7,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: AppColors.primaryGreen,
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                              ),
                                              child: Text(
                                                order.sellerBadge,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              order.sellerName,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 13.5,
                                              ),
                                            ),
                                            InkWell(
                                              onTap: () => _openSellerContact(
                                                context,
                                                order,
                                                isId,
                                              ),
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 3,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: AppColors.primaryGreen,
                                                  borderRadius:
                                                      BorderRadius.circular(4),
                                                ),
                                                child: const Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Icon(
                                                      Icons
                                                          .chat_bubble_outline,
                                                      size: 11,
                                                      color: Colors.white,
                                                    ),
                                                    SizedBox(width: 4),
                                                    Text(
                                                      'Chat',
                                                      style: TextStyle(
                                                        color: Colors.white,
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                            InkWell(
                                              onTap: () {
                                                state.resetFilters();
                                                Navigator.of(context).push(
                                                  MaterialPageRoute<void>(
                                                    builder: (_) =>
                                                        const ProductCatalogScreen(),
                                                  ),
                                                );
                                              },
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 3,
                                                ),
                                                decoration: BoxDecoration(
                                                  border: Border.all(
                                                    color: AppColors.border,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(4),
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    const Icon(
                                                      Icons.storefront_outlined,
                                                      size: 12,
                                                      color:
                                                          AppColors.primaryText,
                                                    ),
                                                    const SizedBox(width: 4),
                                                    Text(
                                                      isId
                                                          ? 'Kunjungi Toko'
                                                          : 'Visit Store',
                                                      style: const TextStyle(
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        Row(
                                          children: [
                                            if (trackingLine.isNotEmpty) ...[
                                              const Icon(
                                                Icons.local_shipping_outlined,
                                                size: 15,
                                                color: AppColors.primaryGreen,
                                              ),
                                              const SizedBox(width: 5),
                                              Flexible(
                                                child: Text(
                                                  trackingLine,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                    color:
                                                        AppColors.primaryGreen,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              InkWell(
                                                onTap: () => _openDetail(
                                                  context,
                                                  order,
                                                ),
                                                child: const Icon(
                                                  Icons.help_outline,
                                                  size: 15,
                                                  color:
                                                      AppColors.secondaryText,
                                                ),
                                              ),
                                              const Padding(
                                                padding: EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                ),
                                                child: Text(
                                                  '|',
                                                  style: TextStyle(
                                                    color: AppColors.border,
                                                  ),
                                                ),
                                              ),
                                            ],
                                            Text(
                                              _statusBadgeText(
                                                order.status,
                                                isId,
                                              ),
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w800,
                                                color: order.status ==
                                                        CustomerOrderStatus
                                                            .cancelled
                                                    ? AppColors.error
                                                    : AppColors.primaryGreen,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Divider(height: 1),

                                  // Order Item Rows
                                  Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Column(
                                      children: order.items.map((item) {
                                        return Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 8),
                                          child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Container(
                                                width: 72,
                                                height: 72,
                                                padding:
                                                    const EdgeInsets.all(5),
                                                decoration: BoxDecoration(
                                                  color: Colors.white,
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                  border: Border.all(
                                                    color: AppColors.border,
                                                  ),
                                                ),
                                                child: AppImage(
                                                  source: item.imageAsset,
                                                  fit: BoxFit.contain,
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      item.localizedName(isId),
                                                      maxLines: 2,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: const TextStyle(
                                                        fontSize: 13.5,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Text(
                                                      '${isId ? 'Variasi' : 'Variation'}: ${item.variantLabel}',
                                                      style: const TextStyle(
                                                        fontSize: 12,
                                                        color: AppColors
                                                            .secondaryText,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 2),
                                                    Text(
                                                      'x${item.quantity}',
                                                      style: const TextStyle(
                                                        fontSize: 12.5,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                              Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.end,
                                                children: [
                                                  if (item.originalUnitPrice !=
                                                          null &&
                                                      item.originalUnitPrice! >
                                                          item.unitPrice)
                                                    Text(
                                                      AppFormatters.currency(
                                                        item.originalUnitPrice!,
                                                      ),
                                                      style: const TextStyle(
                                                        fontSize: 11.5,
                                                        color: AppColors
                                                            .secondaryText,
                                                        decoration:
                                                            TextDecoration
                                                                .lineThrough,
                                                      ),
                                                    ),
                                                  Text(
                                                    AppFormatters.currency(
                                                      item.unitPrice,
                                                    ),
                                                    style: const TextStyle(
                                                      fontSize: 13.5,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: AppColors
                                                          .primaryGreen,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                  ),

                                  // Card Footer (Total + Actions)
                                  Container(
                                    padding: const EdgeInsets.fromLTRB(
                                      14,
                                      12,
                                      14,
                                      14,
                                    ),
                                    decoration: const BoxDecoration(
                                      color: Color(0xFFFAFDFB),
                                      borderRadius: BorderRadius.vertical(
                                        bottom: Radius.circular(
                                          AppTokens.radiusLg,
                                        ),
                                      ),
                                      border: Border(
                                        top: BorderSide(color: AppColors.border),
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Wrap(
                                          alignment: WrapAlignment.spaceBetween,
                                          crossAxisAlignment:
                                              WrapCrossAlignment.center,
                                          spacing: 8,
                                          runSpacing: 6,
                                          children: [
                                            Text(
                                              '${order.courierName} • #${order.orderNumber}',
                                              style: const TextStyle(
                                                fontSize: 11.5,
                                                color: AppColors.secondaryText,
                                              ),
                                            ),
                                            Wrap(
                                              crossAxisAlignment:
                                                  WrapCrossAlignment.center,
                                              spacing: 4,
                                              runSpacing: 2,
                                              children: [
                                                Text(
                                                  '${isId ? 'Total Pesanan' : 'Order Total'}:',
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                                Text(
                                                  AppFormatters.currency(
                                                    order.totalAmount,
                                                  ),
                                                  style: const TextStyle(
                                                    fontSize: 18,
                                                    fontWeight: FontWeight.w800,
                                                    color:
                                                        AppColors.primaryGreen,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 12),
                                        Align(
                                          alignment: Alignment.centerRight,
                                          child: Wrap(
                                          spacing: 8,
                                          runSpacing: 8,
                                          alignment: WrapAlignment.end,
                                          children: [
                                            if (order.status ==
                                                CustomerOrderStatus
                                                    .waitingPayment)
                                              ElevatedButton(
                                                onPressed: () {
                                                  Navigator.of(context).push(
                                                    MaterialPageRoute<void>(
                                                      builder: (_) =>
                                                          QrisPaymentScreen(
                                                        session:
                                                            QrisCheckoutSession(
                                                          orderId: order.id,
                                                          orderNumber:
                                                              order.orderNumber,
                                                          amount:
                                                              order.totalAmount,
                                                          qrisPayload: order
                                                                  .qrisPayload ??
                                                              '000201010212RIANA-WANGI-${order.orderNumber}',
                                                          expiresAt: order
                                                                  .qrisExpiresAt ??
                                                              DateTime.now()
                                                                  .add(
                                                                const Duration(
                                                                  minutes: 15,
                                                                ),
                                                              ),
                                                          status: 'PENDING',
                                                          isMock: true,
                                                          courierCode: 'gosend',
                                                          productIds: order
                                                              .items
                                                              .map(
                                                                (e) =>
                                                                    e.productId,
                                                              )
                                                              .toList(),
                                                        ),
                                                      ),
                                                    ),
                                                  );
                                                },
                                                style: ElevatedButton.styleFrom(
                                                  minimumSize:
                                                      const Size(124, 38),
                                                ),
                                                child: Text(
                                                  isId
                                                      ? 'Bayar Sekarang'
                                                      : 'Pay Now',
                                                ),
                                              )
                                            else if (order.status ==
                                                CustomerOrderStatus.completed) ...[
                                              OutlinedButton(
                                                onPressed: () {
                                                  final firstId = order
                                                      .items.first.productId;
                                                  final prod = state.allProducts
                                                      .cast<Product?>()
                                                      .firstWhere(
                                                        (p) => p?.id == firstId,
                                                        orElse: () => null,
                                                      );
                                                  if (prod != null) {
                                                    Navigator.of(context).push(
                                                      MaterialPageRoute<void>(
                                                        builder: (_) =>
                                                            ProductDetailScreen(
                                                          product: prod,
                                                        ),
                                                      ),
                                                    );
                                                  }
                                                },
                                                style: OutlinedButton.styleFrom(
                                                  minimumSize:
                                                      const Size(110, 38),
                                                ),
                                                child: Text(
                                                  isId ? 'Nilai' : 'Rate',
                                                ),
                                              ),
                                              ElevatedButton(
                                                onPressed: () async {
                                                  await state
                                                      .buyOrderAgain(order);
                                                  if (!context.mounted) return;
                                                  Navigator.of(context).push(
                                                    MaterialPageRoute<void>(
                                                      builder: (_) =>
                                                          const CartScreen(),
                                                    ),
                                                  );
                                                },
                                                style: ElevatedButton.styleFrom(
                                                  minimumSize:
                                                      const Size(110, 38),
                                                ),
                                                child: Text(
                                                  isId
                                                      ? 'Beli Lagi'
                                                      : 'Buy Again',
                                                ),
                                              ),
                                            ] else
                                              OutlinedButton(
                                                onPressed: () => _openDetail(
                                                  context,
                                                  order,
                                                ),
                                                style: OutlinedButton.styleFrom(
                                                  minimumSize:
                                                      const Size(138, 38),
                                                ),
                                                child: Text(
                                                  isId
                                                      ? 'Rincian Pesanan'
                                                      : 'Order Details',
                                                ),
                                              ),
                                            OutlinedButton(
                                              onPressed: () =>
                                                  _openSellerContact(
                                                context,
                                                order,
                                                isId,
                                              ),
                                              style: OutlinedButton.styleFrom(
                                                minimumSize:
                                                    const Size(132, 38),
                                              ),
                                              child: Text(
                                                isId
                                                    ? 'Hubungi Penjual'
                                                    : 'Contact Seller',
                                              ),
                                            ),
                                          ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
