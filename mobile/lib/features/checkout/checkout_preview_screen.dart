import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/responsive/responsive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/cart_icon_button.dart';
import '../../state/app_state.dart';
import '../account/addresses_screen.dart';
import 'qris_payment_screen.dart';

class CheckoutPreviewScreen extends StatefulWidget {
  const CheckoutPreviewScreen({super.key});

  @override
  State<CheckoutPreviewScreen> createState() => _CheckoutPreviewScreenState();
}

class _CheckoutPreviewScreenState extends State<CheckoutPreviewScreen> {
  String _selectedCourier = 'gosend';
  bool _submitting = false;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final s = state.strings;
    final hPad = Responsive.horizontalPadding(context);
    final address = state.primaryAddress;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(s.checkoutTitle),
        actions: const [CartIconButton()],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: EdgeInsets.all(hPad),
            children: [
              // 3-step indicator matching reference 8th screen
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _StepBadge(number: '1', label: s.isId ? 'Pengiriman' : 'Shipping', active: true),
                  Expanded(child: Container(height: 1.5, color: AppColors.primaryGreen)),
                  _StepBadge(number: '2', label: s.isId ? 'Pembayaran' : 'Payment', active: true),
                  Expanded(child: Container(height: 1.5, color: AppColors.border)),
                  _StepBadge(number: '3', label: s.isId ? 'Ringkasan' : 'Review', active: false),
                ],
              ),
              const SizedBox(height: 20),

              // Shipping Address Card
              _SectionTitle(s.shippingAddress),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppTokens.radiusLg),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            address?.recipientName ?? state.user.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            address?.formattedLine ??
                                'Jl. Kemang Raya No. 28, Mampang Prapatan, Jakarta Selatan 12730',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.secondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                const AddressesScreen(selectionMode: true),
                          ),
                        );
                      },
                      child: Text(s.isId ? 'Ubah' : 'Change'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Delivery Courier Adapter Preview
              _SectionTitle(s.deliveryCourier),
              const SizedBox(height: 8),
              _CourierOptionCard(
                title: 'GoSend Instant',
                subtitle: s.isId
                    ? 'Estimasi 1–2 jam • Mode Development (Mock)'
                    : 'Est. 1–2 hours • Development Mock',
                priceLabel: state.estimatedShippingCost == 0
                    ? s.free
                    : AppFormatters.currency(state.estimatedShippingCost),
                selected: _selectedCourier == 'gosend',
                onTap: () => setState(() => _selectedCourier = 'gosend'),
              ),
              const SizedBox(height: 8),
              _CourierOptionCard(
                title: 'GrabExpress Instant',
                subtitle: s.isId
                    ? 'Estimasi 1–3 jam • Mode Development (Mock)'
                    : 'Est. 1–3 hours • Development Mock',
                priceLabel: state.estimatedShippingCost == 0
                    ? s.free
                    : AppFormatters.currency(state.estimatedShippingCost),
                selected: _selectedCourier == 'grab',
                onTap: () => setState(() => _selectedCourier = 'grab'),
              ),
              const SizedBox(height: 18),

              // QRIS Payment Method
              _SectionTitle(s.paymentMethod),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppTokens.radiusLg),
                  border: Border.all(color: AppColors.primaryGreen, width: 1.4),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.qr_code_2_rounded,
                        color: AppColors.primaryGreen, size: 28),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        s.qrisLabel,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                    const Icon(Icons.check_circle, color: AppColors.primaryGreen),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Honest Integration Notice
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.softGreenTint,
                  borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.info_outline,
                        color: AppColors.darkGreen, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        s.checkoutPreviewNote,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.darkGreen,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Container(
        padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 14),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          top: false,
          child: ElevatedButton(
            onPressed: _submitting
                ? null
                : () async {
                    setState(() => _submitting = true);
                    try {
                      final session = await state.createQrisCheckout(
                        addressId: address?.id ?? 'addr-demo-1',
                        courierCode: _selectedCourier,
                      );
                      if (!context.mounted) return;
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => QrisPaymentScreen(session: session),
                        ),
                      );
                    } catch (err) {
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(err.toString())),
                      );
                    } finally {
                      if (mounted) setState(() => _submitting = false);
                    }
                  },
            child: Text(
              _submitting
                  ? (s.isId ? 'Memproses...' : 'Processing...')
                  : '${s.isId ? 'Buat Pesanan' : 'Place Order'} • ${AppFormatters.currency(state.cartTotal)}',
            ),
          ),
        ),
      ),
    );
  }
}

class _StepBadge extends StatelessWidget {
  final String number;
  final String label;
  final bool active;

  const _StepBadge({
    required this.number,
    required this.label,
    required this.active,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(
          radius: 14,
          backgroundColor: active ? AppColors.primaryGreen : AppColors.border,
          child: Text(
            number,
            style: TextStyle(
              color: active ? Colors.white : AppColors.secondaryText,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: active ? AppColors.primaryText : AppColors.secondaryText,
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle(this.title);

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium,
    );
  }
}

class _CourierOptionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String priceLabel;
  final bool selected;
  final VoidCallback onTap;

  const _CourierOptionCard({
    required this.title,
    required this.subtitle,
    required this.priceLabel,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTokens.radiusLg),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppTokens.radiusLg),
          border: Border.all(
            color: selected ? AppColors.primaryGreen : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: selected ? AppColors.primaryGreen : AppColors.secondaryText,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.secondaryText,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              priceLabel,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.primaryGreen,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
