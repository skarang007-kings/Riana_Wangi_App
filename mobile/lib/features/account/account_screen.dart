import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/localization/app_strings.dart';
import '../../core/responsive/responsive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../state/app_state.dart';
import '../onboarding/onboarding_screen.dart';
import 'addresses_screen.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final s = state.strings;
    final hPad = Responsive.horizontalPadding(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          // Deep emerald profile header matching reference 10th screen
          SliverToBoxAdapter(
            child: Container(
              padding: EdgeInsets.fromLTRB(hPad, 16, hPad, 24),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.deepForest,
                    AppColors.darkGreen,
                    Color(0xFF137C30),
                  ],
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    Align(
                      alignment: Alignment.topRight,
                      child: IconButton(
                        icon: const Icon(Icons.settings_outlined,
                            color: Colors.white),
                        onPressed: () => _showLanguageDialog(context, state, s),
                      ),
                    ),
                    const CircleAvatar(
                      radius: 38,
                      backgroundColor: AppColors.accentGreen,
                      child: Icon(
                        Icons.person_outline,
                        size: 38,
                        color: AppColors.deepForest,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      state.user.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${state.user.email} • ${state.user.phone}',
                      style: const TextStyle(
                        color: Color(0xFFD6EADF),
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(AppTokens.radiusPill),
                      ),
                      child: Text(
                        '${state.user.membershipTier} • ${state.user.rewardPoints} pts',
                        style: const TextStyle(
                          color: AppColors.accentGreen,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Menu options
          SliverPadding(
            padding: EdgeInsets.all(hPad),
            sliver: SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: Material(
                    color: AppColors.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppTokens.radiusLg),
                      side: const BorderSide(color: AppColors.border),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        _AccountTile(
                          icon: Icons.inventory_2_outlined,
                          title: s.ordersTitle,
                          onTap: () => state.setTab(2),
                        ),
                        const Divider(height: 1),
                        _AccountTile(
                          icon: Icons.location_on_outlined,
                          title: s.myAddresses,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const AddressesScreen(),
                            ),
                          ),
                        ),
                        const Divider(height: 1),
                        _AccountTile(
                          icon: Icons.favorite_border,
                          title: '${s.wishlistTitle} (${state.wishlistIds.length})',
                          onTap: () => state.setTab(1),
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          secondary: const Icon(
                            Icons.notifications_none_rounded,
                            color: AppColors.primaryText,
                          ),
                          title: Text(
                            s.notificationSetting,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          value: state.notificationsEnabled,
                          activeThumbColor: AppColors.primaryGreen,
                          onChanged: state.toggleNotifications,
                        ),
                        const Divider(height: 1),
                        _AccountTile(
                          icon: Icons.language_outlined,
                          title: s.languageSetting,
                          trailingText: state.isId ? 'Bahasa Indonesia' : 'English',
                          onTap: () => _showLanguageDialog(context, state, s),
                        ),
                        const Divider(height: 1),
                        _AccountTile(
                          icon: Icons.help_outline,
                          title: s.helpSupport,
                          onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('CS Riana Wangi: care@rianawangi.id'),
                            ),
                          ),
                        ),
                        const Divider(height: 1),
                        _AccountTile(
                          icon: Icons.logout,
                          title: s.logout,
                          textColor: AppColors.error,
                          onTap: () async {
                            await state.logout();
                            if (!context.mounted) return;
                            Navigator.of(context).pushAndRemoveUntil(
                              MaterialPageRoute<void>(
                                builder: (_) => const OnboardingScreen(),
                              ),
                              (_) => false,
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showLanguageDialog(
    BuildContext context,
    AppState state,
    AppStrings s,
  ) {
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
              Text(s.languageSetting, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              ListTile(
                title: const Text('Bahasa Indonesia'),
                trailing: state.language == AppLanguage.id
                    ? const Icon(Icons.check_circle, color: AppColors.primaryGreen)
                    : null,
                onTap: () {
                  state.setLanguage(AppLanguage.id);
                  Navigator.pop(context);
                },
              ),
              ListTile(
                title: const Text('English'),
                trailing: state.language == AppLanguage.en
                    ? const Icon(Icons.check_circle, color: AppColors.primaryGreen)
                    : null,
                onTap: () {
                  state.setLanguage(AppLanguage.en);
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccountTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? trailingText;
  final Color? textColor;
  final VoidCallback onTap;

  const _AccountTile({
    required this.icon,
    required this.title,
    this.trailingText,
    this.textColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: textColor ?? AppColors.primaryText, size: 22),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 14,
          color: textColor ?? AppColors.primaryText,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (trailingText != null)
            Text(
              trailingText!,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.primaryGreen,
                fontWeight: FontWeight.w600,
              ),
            ),
          const SizedBox(width: 4),
          const Icon(Icons.chevron_right, color: AppColors.secondaryText, size: 20),
        ],
      ),
      onTap: onTap,
    );
  }
}
