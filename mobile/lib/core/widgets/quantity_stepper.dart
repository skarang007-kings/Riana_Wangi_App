import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';

class QuantityStepper extends StatelessWidget {
  final int quantity;
  final int maxQuantity;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final bool compact;

  const QuantityStepper({
    super.key,
    required this.quantity,
    this.maxQuantity = 99,
    required this.onDecrement,
    required this.onIncrement,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final height = compact ? 32.0 : 38.0;
    final iconSize = compact ? 16.0 : 18.0;

    return Container(
      height: height,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTokens.radiusPill),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepperButton(
            icon: Icons.remove,
            size: height,
            iconSize: iconSize,
            onTap: quantity > 0 ? onDecrement : null,
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: compact ? 10 : 14),
            child: Text(
              '$quantity',
              style: TextStyle(
                fontSize: compact ? 13 : 14,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryText,
              ),
            ),
          ),
          _StepperButton(
            icon: Icons.add,
            size: height,
            iconSize: iconSize,
            onTap: quantity < maxQuantity ? onIncrement : null,
          ),
        ],
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  final IconData icon;
  final double size;
  final double iconSize;
  final VoidCallback? onTap;

  const _StepperButton({
    required this.icon,
    required this.size,
    required this.iconSize,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTokens.radiusPill),
      child: SizedBox(
        width: size,
        height: size,
        child: Icon(
          icon,
          size: iconSize,
          color: onTap != null ? AppColors.primaryText : AppColors.mutedText,
        ),
      ),
    );
  }
}
