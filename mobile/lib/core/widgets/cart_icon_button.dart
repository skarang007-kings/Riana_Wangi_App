import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../features/cart/cart_screen.dart';
import '../../state/app_state.dart';
import '../theme/app_colors.dart';

class CartIconButton extends StatelessWidget {
  final Color iconColor;
  final Color badgeBgColor;

  const CartIconButton({
    super.key,
    this.iconColor = AppColors.primaryText,
    this.badgeBgColor = AppColors.primaryGreen,
  });

  @override
  Widget build(BuildContext context) {
    final count = context.watch<AppState>().totalCartItemCount;

    return IconButton(
      tooltip: context.read<AppState>().strings.yourCart,
      onPressed: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const CartScreen()),
        );
      },
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          Icon(Icons.shopping_bag_outlined, color: iconColor, size: 24),
          if (count > 0)
            Positioned(
              right: -6,
              top: -5,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                decoration: BoxDecoration(
                  color: badgeBgColor,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                child: Text(
                  count > 99 ? '99+' : '$count',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    height: 1.1,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
