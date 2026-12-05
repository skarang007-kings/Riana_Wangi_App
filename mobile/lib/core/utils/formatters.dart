import 'package:intl/intl.dart';

abstract final class AppFormatters {
  static final NumberFormat _idrFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static String currency(int amount) => _idrFormat.format(amount);

  static String discountPercent(int originalPrice, int currentPrice) {
    if (originalPrice <= currentPrice || originalPrice <= 0) return '';
    final percent = (((originalPrice - currentPrice) / originalPrice) * 100)
        .round();
    return '-$percent%';
  }
}
