import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Unified image renderer supporting both local studio assets and cached remote URLs.
class AppImage extends StatelessWidget {
  final String source;
  final BoxFit fit;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;

  const AppImage({
    super.key,
    required this.source,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final isRemote = source.startsWith('http://') || source.startsWith('https://');

    Widget child;
    if (isRemote) {
      child = CachedNetworkImage(
        imageUrl: source,
        fit: fit,
        width: width,
        height: height,
        memCacheWidth: 600,
        placeholder: (_, _) => _placeholder(),
        errorWidget: (_, _, _) => _fallback(),
      );
    } else {
      child = Image.asset(
        source,
        fit: fit,
        width: width,
        height: height,
        cacheWidth: 700,
        errorBuilder: (_, _, _) => _fallback(),
      );
    }

    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: child);
    }
    return child;
  }

  Widget _placeholder() {
    return Container(
      width: width,
      height: height,
      color: AppColors.imageSurface,
      child: const Center(
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: AppColors.primaryGreen,
          ),
        ),
      ),
    );
  }

  Widget _fallback() {
    return Container(
      width: width,
      height: height,
      color: AppColors.imageSurface,
      child: const Center(
        child: Icon(
          Icons.spa_outlined,
          size: 36,
          color: AppColors.primaryGreen,
        ),
      ),
    );
  }
}
