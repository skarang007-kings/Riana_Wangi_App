import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/responsive/responsive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../state/app_state.dart';
import '../account/account_screen.dart';
import '../categories/categories_screen.dart';
import '../home/home_screen.dart';
import '../orders/orders_screen.dart';
import '../rewards/rewards_screen.dart';

/// Main responsive shell with 5-tab bottom navigation on smartphone
/// and NavigationRail on tablet/iPad.
class MainShell extends StatelessWidget {
  const MainShell({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final s = state.strings;
    final isTablet = Responsive.isTablet(context);

    final pages = const [
      HomeScreen(),
      CategoriesScreen(),
      OrdersScreen(),
      RewardsScreen(),
      AccountScreen(),
    ];

    final navItems = [
      _NavEntry(
        label: s.navHome,
        icon: Icons.home_outlined,
        activeIcon: Icons.home,
      ),
      _NavEntry(
        label: s.navShop,
        icon: Icons.storefront_outlined,
        activeIcon: Icons.storefront,
      ),
      _NavEntry(
        label: s.navOrders,
        icon: Icons.inventory_2_outlined,
        activeIcon: Icons.inventory_2,
      ),
      _NavEntry(
        label: s.navRewards,
        icon: Icons.card_giftcard_outlined,
        activeIcon: Icons.card_giftcard,
      ),
      _NavEntry(
        label: s.navAccount,
        icon: Icons.person_outline,
        activeIcon: Icons.person,
      ),
    ];

    if (isTablet) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: state.currentTabIndex,
              onDestinationSelected: (idx) {
                if (idx == 0) {
                  state.refreshHome();
                } else {
                  state.setTab(idx);
                }
              },
              backgroundColor: AppColors.surface,
              indicatorColor: AppColors.softGreenTint,
              labelType: NavigationRailLabelType.all,
              leading: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 6),
                child: Image.asset(
                  'assets/images/riana_logo.png',
                  width: 60,
                  height: 28,
                  fit: BoxFit.contain,
                  semanticLabel: 'Riana Wangi',
                ),
              ),
              selectedIconTheme:
                  const IconThemeData(color: AppColors.primaryGreen),
              unselectedIconTheme:
                  const IconThemeData(color: AppColors.secondaryText),
              selectedLabelTextStyle: const TextStyle(
                color: AppColors.primaryGreen,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
              unselectedLabelTextStyle: const TextStyle(
                color: AppColors.secondaryText,
                fontWeight: FontWeight.w500,
                fontSize: 12,
              ),
              destinations: navItems
                  .map(
                    (e) => NavigationRailDestination(
                      icon: Icon(e.icon),
                      selectedIcon: Icon(e.activeIcon),
                      label: Text(e.label),
                    ),
                  )
                  .toList(),
            ),
            const VerticalDivider(width: 1, color: AppColors.border),
            Expanded(
              child: _SmoothTabView(
                index: state.currentTabIndex,
                children: pages,
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      body: _SmoothTabView(
        index: state.currentTabIndex,
        children: pages,
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
          boxShadow: AppTokens.navShadow,
        ),
        child: SafeArea(
          top: false,
          child: NavigationBar(
            height: 64,
            backgroundColor: AppColors.surface,
            elevation: 0,
            indicatorColor: AppColors.softGreenTint,
            selectedIndex: state.currentTabIndex,
            onDestinationSelected: (idx) {
              if (idx == 0) {
                state.refreshHome();
              } else {
                state.setTab(idx);
              }
            },
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            destinations: navItems
                .map(
                  (e) => NavigationDestination(
                    icon: Icon(e.icon, color: AppColors.secondaryText, size: 22),
                    selectedIcon: Icon(
                      e.activeIcon,
                      color: AppColors.primaryGreen,
                      size: 22,
                    ),
                    label: e.label,
                  ),
                )
                .toList(),
          ),
        ),
      ),
    );
  }
}

class _NavEntry {
  final String label;
  final IconData icon;
  final IconData activeIcon;

  const _NavEntry({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });
}

/// Lightweight directional fade + micro-slide switcher that preserves tab state.
class _SmoothTabView extends StatefulWidget {
  final int index;
  final List<Widget> children;

  const _SmoothTabView({
    required this.index,
    required this.children,
  });

  @override
  State<_SmoothTabView> createState() => _SmoothTabViewState();
}

class _SmoothTabViewState extends State<_SmoothTabView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _curve;
  late int _currentIndex;
  int? _outgoingIndex;
  int _direction = 1;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.index;
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 210),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && _outgoingIndex != null) {
          setState(() => _outgoingIndex = null);
        }
      });
    _curve = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _controller.value = 1.0;
  }

  @override
  void didUpdateWidget(covariant _SmoothTabView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.index != _currentIndex) {
      _direction = widget.index > _currentIndex ? 1 : -1;
      _outgoingIndex = _currentIndex;
      _currentIndex = widget.index;
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      return IndexedStack(index: _currentIndex, children: widget.children);
    }

    return AnimatedBuilder(
      animation: _curve,
      builder: (context, _) {
        final t = _curve.value;
        return Stack(
          fit: StackFit.expand,
          children: List.generate(widget.children.length, (i) {
            final isIncoming = i == _currentIndex;
            final isOutgoing = i == _outgoingIndex && _controller.isAnimating;
            final isVisible = isIncoming || isOutgoing;

            double opacity = 1.0;
            Offset offset = Offset.zero;

            if (isIncoming && _outgoingIndex != null) {
              opacity = t;
              offset = Offset(0.028 * _direction * (1.0 - t), 0);
            } else if (isOutgoing) {
              opacity = 1.0 - t;
              offset = Offset(-0.02 * _direction * t, 0);
            }

            return Offstage(
              offstage: !isVisible,
              child: TickerMode(
                enabled: isIncoming,
                child: IgnorePointer(
                  ignoring: !isIncoming,
                  child: FractionalTranslation(
                    translation: offset,
                    child: Opacity(
                      opacity: opacity.clamp(0.0, 1.0),
                      child: widget.children[i],
                    ),
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}
