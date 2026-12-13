enum CustomerOrderStatus {
  waitingPayment,
  packing,
  shipping,
  completed,
  cancelled,
  returnRequested,
}

class OrderLineItemModel {
  final String productId;
  final String variantId;
  final String nameId;
  final String nameEn;
  final String variantLabel;
  final String imageAsset;
  final int quantity;
  final int unitPrice;
  final int? originalUnitPrice;

  const OrderLineItemModel({
    required this.productId,
    required this.variantId,
    required this.nameId,
    required this.nameEn,
    required this.variantLabel,
    required this.imageAsset,
    required this.quantity,
    required this.unitPrice,
    this.originalUnitPrice,
  });

  String localizedName(bool isId) => isId ? nameId : nameEn;
  int get lineTotal => unitPrice * quantity;
}

class OrderTrackingEvent {
  final String timeLabel;
  final String titleId;
  final String titleEn;
  final String? detailId;
  final String? detailEn;
  final bool isLatest;

  const OrderTrackingEvent({
    required this.timeLabel,
    required this.titleId,
    required this.titleEn,
    this.detailId,
    this.detailEn,
    this.isLatest = false,
  });

  String localizedTitle(bool isId) => isId ? titleId : titleEn;
  String? localizedDetail(bool isId) => isId ? detailId : detailEn;
}

class CustomerOrder {
  final String id;
  final String orderNumber;
  final String sellerName;
  final String sellerBadge;
  final CustomerOrderStatus status;
  final String createdAtLabel;
  final String? paidAtLabel;
  final String? shippedAtLabel;
  final String? completedAtLabel;
  final String estimatedArrivalLabel;
  final String guaranteeDeadlineLabel;
  final String courierName;
  final String trackingNumber;
  final String recipientName;
  final String recipientPhone;
  final String shippingAddress;
  final List<OrderLineItemModel> items;
  final List<OrderTrackingEvent> trackingEvents;
  final int subtotal;
  final int protectionFee;
  final int shippingFee;
  final int shippingDiscount;
  final int voucherDiscount;
  final int pointsDiscount;
  final int serviceFee;
  final int totalAmount;
  final String paymentMethod;
  final String? qrisPayload;
  final DateTime? qrisExpiresAt;
  final bool isRated;

  const CustomerOrder({
    required this.id,
    required this.orderNumber,
    this.sellerName = 'Riana Wangi Official Store',
    this.sellerBadge = 'Official',
    required this.status,
    required this.createdAtLabel,
    this.paidAtLabel,
    this.shippedAtLabel,
    this.completedAtLabel,
    required this.estimatedArrivalLabel,
    required this.guaranteeDeadlineLabel,
    required this.courierName,
    required this.trackingNumber,
    required this.recipientName,
    required this.recipientPhone,
    required this.shippingAddress,
    required this.items,
    required this.trackingEvents,
    required this.subtotal,
    this.protectionFee = 0,
    required this.shippingFee,
    this.shippingDiscount = 0,
    this.voucherDiscount = 0,
    this.pointsDiscount = 0,
    this.serviceFee = 1000,
    required this.totalAmount,
    this.paymentMethod = 'QRIS',
    this.qrisPayload,
    this.qrisExpiresAt,
    this.isRated = false,
  });

  CustomerOrder copyWith({
    CustomerOrderStatus? status,
    String? paidAtLabel,
    bool? isRated,
  }) {
    return CustomerOrder(
      id: id,
      orderNumber: orderNumber,
      sellerName: sellerName,
      sellerBadge: sellerBadge,
      status: status ?? this.status,
      createdAtLabel: createdAtLabel,
      paidAtLabel: paidAtLabel ?? this.paidAtLabel,
      shippedAtLabel: shippedAtLabel,
      completedAtLabel: completedAtLabel,
      estimatedArrivalLabel: estimatedArrivalLabel,
      guaranteeDeadlineLabel: guaranteeDeadlineLabel,
      courierName: courierName,
      trackingNumber: trackingNumber,
      recipientName: recipientName,
      recipientPhone: recipientPhone,
      shippingAddress: shippingAddress,
      items: items,
      trackingEvents: trackingEvents,
      subtotal: subtotal,
      protectionFee: protectionFee,
      shippingFee: shippingFee,
      shippingDiscount: shippingDiscount,
      voucherDiscount: voucherDiscount,
      pointsDiscount: pointsDiscount,
      serviceFee: serviceFee,
      totalAmount: totalAmount,
      paymentMethod: paymentMethod,
      qrisPayload: qrisPayload,
      qrisExpiresAt: qrisExpiresAt,
      isRated: isRated ?? this.isRated,
    );
  }

  static CustomerOrderStatus parseBackendStatus(String raw) {
    switch (raw.toUpperCase()) {
      case 'WAITING_PAYMENT':
        return CustomerOrderStatus.waitingPayment;
      case 'PAID':
      case 'PROCESSING':
      case 'READY_TO_SHIP':
        return CustomerOrderStatus.packing;
      case 'OUT_FOR_DELIVERY':
        return CustomerOrderStatus.shipping;
      case 'COMPLETED':
        return CustomerOrderStatus.completed;
      case 'CANCELLED':
      case 'EXPIRED':
        return CustomerOrderStatus.cancelled;
      default:
        return CustomerOrderStatus.packing;
    }
  }
}
