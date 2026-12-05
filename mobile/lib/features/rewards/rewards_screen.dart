import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/responsive/responsive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/cart_icon_button.dart';
import '../../state/app_state.dart';

class RewardsScreen extends StatelessWidget {
  const RewardsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final s = state.strings;
    final hPad = Responsive.horizontalPadding(context);

    final tiers = [
      ('Regular', s.isId ? '0 - 999 Poin • 1x Poin' : '0 - 999 Pts • 1x Points'),
      ('Silver', s.isId ? '1.000+ Poin • Diskon 5%' : '1,000+ Pts • 5% Member Off'),
      ('Gold', s.isId ? '3.000+ Poin • Gratis Ongkir' : '3,000+ Pts • Free Delivery'),
      ('Platinum', s.isId ? '6.000+ Poin • Promo Eksklusif' : '6,000+ Pts • VIP Access'),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(s.rewardsTitle),
        actions: const [CartIconButton(), SizedBox(width: 4)],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: EdgeInsets.all(hPad),
            children: [
              // Membership Card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.deepForest, AppColors.darkGreen, AppColors.primaryGreen],
                  ),
                  borderRadius: BorderRadius.circular(AppTokens.radiusXl),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          state.user.membershipTier.toUpperCase(),
                          style: const TextStyle(
                            color: AppColors.accentGreen,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.1,
                          ),
                        ),
                        Text(
                          state.user.membershipId,
                          style: const TextStyle(
                            color: Color(0xFFD6EADF),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      '${state.user.rewardPoints}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      s.pointsLabel,
                      style: const TextStyle(
                        color: Color(0xFFD6EADF),
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: const LinearProgressIndicator(
                        value: 0.42,
                        minHeight: 7,
                        backgroundColor: Color(0x33FFFFFF),
                        valueColor: AlwaysStoppedAnimation(AppColors.accentGreen),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      s.isId
                          ? '1.750 poin lagi menuju Gold Member'
                          : '1,750 more points to reach Gold Member',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              Text(
                s.isId ? 'Tingkatan Membership' : 'Membership Tiers',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              ...tiers.map(
                (t) => Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                    border: Border.all(
                      color: state.user.membershipTier.startsWith(t.$1)
                          ? AppColors.primaryGreen
                          : AppColors.border,
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.workspace_premium_outlined,
                          color: AppColors.primaryGreen),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${t.$1} Member',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              t.$2,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.secondaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (state.user.membershipTier.startsWith(t.$1))
                        const Icon(Icons.check_circle, color: AppColors.primaryGreen),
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
}
