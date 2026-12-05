import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Brand mark for RIANA WANGI rendering the official brand logo asset.
class RianaLogo extends StatelessWidget {
  final bool darkBackground;
  final double iconSize;
  final double fontSize;
  final double? height;

  const RianaLogo({
    super.key,
    this.darkBackground = false,
    this.iconSize = 30,
    this.fontSize = 18,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    final logoHeight = height ?? (fontSize >= 28 ? 64.0 : 34.0);

    final image = Image.asset(
      'assets/images/riana_logo.png',
      height: logoHeight,
      fit: BoxFit.contain,
      semanticLabel: 'Riana Wangi',
      filterQuality: FilterQuality.high,
      color: darkBackground ? Colors.white : null,
      colorBlendMode: darkBackground ? BlendMode.srcIn : null,
      errorBuilder: (_, _, _) => Text(
        'Riana Wangi',
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          color: darkBackground ? Colors.white : AppColors.primaryGreen,
        ),
      ),
    );

    return Align(
      alignment: Alignment.centerLeft,
      widthFactor: 1.0,
      child: image,
    );
  }
}
