import 'package:material_ui/material_ui.dart';

/// Responsive breakpoints and layout metrics for smartphones, tablets, and iPads.
abstract final class Responsive {
  static const double tabletBreakpoint = 600;
  static const double largeTabletBreakpoint = 900;

  static bool isPhone(BuildContext context) =>
      MediaQuery.sizeOf(context).width < tabletBreakpoint;

  static bool isTablet(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= tabletBreakpoint;

  static bool isLargeTablet(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= largeTabletBreakpoint;

  static int productGridColumns(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width >= 1050) return 4;
    if (width >= tabletBreakpoint) return 3;
    return 2;
  }

  static int categoryGridColumns(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width >= 1000) return 4;
    if (width >= tabletBreakpoint) return 3;
    return 2;
  }

  static double horizontalPadding(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width >= largeTabletBreakpoint) return 28;
    if (width >= tabletBreakpoint) return 24;
    return 16;
  }

  static double productCardAspectRatio(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width >= tabletBreakpoint) return 0.72;
    return 0.66;
  }
}
