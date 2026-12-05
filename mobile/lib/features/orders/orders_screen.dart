import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/responsive/responsive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/cart_icon_button.dart';
import '../../state/app_state.dart';

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().strings;
    final hPad = Responsive.horizontalPadding(context);

    final steps = s.isId
        ? [
            ('Pesanan Dibuat', '03 Des 2026, 10:15 WIB', true),
            ('Pembayaran QRIS Terkonfirmasi', '03 Des 2026, 10:16 WIB', true),
            ('Pesanan Diproses & Dikemas', '03 Des 2026, 11:00 WIB', true),
            ('Dalam Pengiriman (GoSend)', '03 Des 2026, 13:20 WIB', true),
            ('Pesanan Selesai', 'Estimasi Tiba Hari Ini', false),
          ]
        : [
            ('Order Placed', 'Dec 03, 2026, 10:15 WIB', true),
            ('QRIS Payment Confirmed', 'Dec 03, 2026, 10:16 WIB', true),
            ('Order Packed & Ready', 'Dec 03, 2026, 11:00 WIB', true),
            ('Out for Delivery (GoSend)', 'Dec 03, 2026, 13:20 WIB', true),
            ('Delivered', 'Expected Today', false),
          ];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(s.ordersTitle),
        actions: const [CartIconButton(), SizedBox(width: 4)],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: EdgeInsets.all(hPad),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppTokens.radiusLg),
                  border: Border.all(color: AppColors.border),
                  boxShadow: AppTokens.softCardShadow,
                ),
                child: Column(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: const BoxDecoration(
                        color: AppColors.primaryGreen,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.check, color: Colors.white, size: 30),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      s.isId ? 'Pesanan Dalam Pengiriman' : 'Order On The Way',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      '#RW-20261203-0842 • Rimba Melati EDP (50 ml)',
                      style: TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 20),
                    ...List.generate(steps.length, (i) {
                      final step = steps[i];
                      final isLast = i == steps.length - 1;
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Column(
                            children: [
                              Icon(
                                step.$3
                                    ? Icons.check_circle
                                    : Icons.radio_button_unchecked,
                                size: 20,
                                color: step.$3
                                    ? AppColors.primaryGreen
                                    : AppColors.border,
                              ),
                              if (!isLast)
                                Container(
                                  width: 2,
                                  height: 30,
                                  color: step.$3
                                      ? AppColors.primaryGreen
                                      : AppColors.border,
                                ),
                            ],
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    step.$1,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13.5,
                                      color: step.$3
                                          ? AppColors.primaryText
                                          : AppColors.secondaryText,
                                    ),
                                  ),
                                  Text(
                                    step.$2,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.secondaryText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      );
                    }),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
