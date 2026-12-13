import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/responsive/responsive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../state/app_state.dart';

class QrisPaymentScreen extends StatefulWidget {
  final QrisCheckoutSession session;

  const QrisPaymentScreen({super.key, required this.session});

  @override
  State<QrisPaymentScreen> createState() => _QrisPaymentScreenState();
}

class _QrisPaymentScreenState extends State<QrisPaymentScreen> {
  late String _status;
  late Duration _remaining;
  Timer? _countdownTimer;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    _status = widget.session.status;
    _remaining = widget.session.expiresAt.difference(DateTime.now());
    if (_remaining.isNegative) {
      _remaining = Duration.zero;
      _status = 'EXPIRED';
    }
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final diff = widget.session.expiresAt.difference(DateTime.now());
      setState(() {
        if (diff.isNegative) {
          _remaining = Duration.zero;
          if (_status == 'PENDING') _status = 'EXPIRED';
          _countdownTimer?.cancel();
        } else {
          _remaining = diff;
        }
      });
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  Future<void> _refreshStatus() async {
    final state = context.read<AppState>();
    if (!state.api.isEnabled || state.api.accessToken == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            state.isId
                ? 'Mode Development (Mock): hubungkan API_BASE_URL & gateway resmi untuk verifikasi pembayaran real-time.'
                : 'Development Mock mode: configure API_BASE_URL & live payment gateway for real-time webhook status.',
          ),
        ),
      );
      return;
    }

    setState(() => _checking = true);
    try {
      final res =
          await state.api.get('/api/v1/payments/${widget.session.orderId}/status');
      final payment = res['payment'] as Map<String, dynamic>;
      final nextStatus = payment['status'].toString();
      if (nextStatus == 'PAID') {
        state.markOrderPaid(widget.session.orderId);
        await state.recordPurchasedProducts(widget.session.productIds);
        await state.clearSelectedCartItems();
      }
      if (!mounted) return;
      setState(() => _status = nextStatus);
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err.toString())),
      );
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  String _formatDuration(Duration d) {
    final mins = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final secs = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().strings;
    final hPad = Responsive.horizontalPadding(context);

    final isPaid = _status == 'PAID';
    final isExpired = _status == 'EXPIRED' || _status == 'FAILED';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(s.isId ? 'Pembayaran QRIS' : 'QRIS Payment'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: ListView(
            padding: EdgeInsets.all(hPad),
            children: [
              if (widget.session.isMock)
                Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                    border: Border.all(color: const Color(0xFFF59E0B)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.info_outline,
                          size: 18, color: Color(0xFF92400E)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          s.isId
                              ? 'Mode Development (Mock QRIS) — integrasi payment gateway resmi belum aktif.'
                              : 'Development Mock QRIS — live payment gateway credentials not configured.',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF92400E),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppTokens.radiusXl),
                  border: Border.all(color: AppColors.border),
                  boxShadow: AppTokens.softCardShadow,
                ),
                child: Column(
                  children: [
                    Text(
                      widget.session.orderNumber,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.secondaryText,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      AppFormatters.currency(widget.session.amount),
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryText,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: isPaid
                            ? AppColors.softGreenTint
                            : isExpired
                                ? const Color(0xFFFEE2E2)
                                : const Color(0xFFE0F2FE),
                        borderRadius: BorderRadius.circular(AppTokens.radiusPill),
                      ),
                      child: Text(
                        isPaid
                            ? (s.isId
                                ? 'Pembayaran Berhasil'
                                : 'Payment Confirmed')
                            : isExpired
                                ? (s.isId
                                    ? 'Pembayaran Kedaluwarsa'
                                    : 'Payment Expired')
                                : (s.isId
                                    ? 'Menunggu Pembayaran • ${_formatDuration(_remaining)}'
                                    : 'Waiting Payment • ${_formatDuration(_remaining)}'),
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: isPaid
                              ? AppColors.darkGreen
                              : isExpired
                                  ? AppColors.error
                                  : const Color(0xFF0369A1),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // QRIS Visual Container
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
                        border: Border.all(color: AppColors.border, width: 1.5),
                      ),
                      child: Column(
                        children: [
                          const Text(
                            'QRIS • RIANA WANGI',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                              letterSpacing: 0.6,
                              color: AppColors.darkGreen,
                            ),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: 190,
                            height: 190,
                            child: CustomPaint(
                              painter: _DeterministicQrPainter(
                                widget.session.qrisPayload,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            s.isId
                                ? 'Scan dengan GoPay, OVO, DANA, ShopeePay, atau Mobile Banking'
                                : 'Scan using any Indonesian e-wallet or mobile banking app',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.secondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: _checking ? null : _refreshStatus,
                      child: Text(
                        _checking
                            ? (s.isId ? 'Memeriksa...' : 'Checking...')
                            : (s.isId
                                ? 'Periksa Status Pembayaran'
                                : 'Check Payment Status'),
                      ),
                    ),
                    if (widget.session.isMock && !isPaid && !isExpired) ...[
                      const SizedBox(height: 10),
                      OutlinedButton(
                        onPressed: () async {
                          final state = context.read<AppState>();
                          state.markOrderPaid(widget.session.orderId);
                          await state.recordPurchasedProducts(
                            widget.session.productIds,
                          );
                          await state.clearSelectedCartItems();
                          if (!mounted) return;
                          setState(() => _status = 'PAID');
                        },
                        child: Text(
                          s.isId
                              ? 'Simulasikan Pembayaran Berhasil (Dev)'
                              : 'Simulate Payment Success (Dev)',
                        ),
                      ),
                    ],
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

/// Renders a crisp QR-style geometric matrix derived deterministically from payload bytes.
class _DeterministicQrPainter extends CustomPainter {
  final String payload;

  _DeterministicQrPainter(this.payload);

  @override
  void paint(Canvas canvas, Size size) {
    const grid = 21;
    final cell = size.width / grid;
    final darkPaint = Paint()..color = AppColors.primaryText;

    void drawFinder(int ox, int oy) {
      for (var y = 0; y < 7; y++) {
        for (var x = 0; x < 7; x++) {
          final isOuter = x == 0 || x == 6 || y == 0 || y == 6;
          final isInner = x >= 2 && x <= 4 && y >= 2 && y <= 4;
          if (isOuter || isInner) {
            canvas.drawRect(
              Rect.fromLTWH((ox + x) * cell, (oy + y) * cell, cell, cell),
              darkPaint,
            );
          }
        }
      }
    }

    drawFinder(0, 0);
    drawFinder(grid - 7, 0);
    drawFinder(0, grid - 7);

    final bytes = payload.codeUnits;
    for (var y = 0; y < grid; y++) {
      for (var x = 0; x < grid; x++) {
        final inFinder = (x < 8 && y < 8) ||
            (x >= grid - 8 && y < 8) ||
            (x < 8 && y >= grid - 8);
        if (inFinder) continue;
        final b = bytes[(y * grid + x) % bytes.length];
        if (((b + x * 3 + y * 7) % 2) == 0) {
          canvas.drawRect(
            Rect.fromLTWH(x * cell, y * cell, cell, cell),
            darkPaint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DeterministicQrPainter oldDelegate) =>
      oldDelegate.payload != payload;
}
