import 'package:flutter/material.dart';

/// Shared breakpoints and helpers so every page adapts the same way.
class Responsive {
  Responsive._();

  static const double mobileMax = 600;
  static const double tabletMax = 1100;

  static double width(BuildContext context) => MediaQuery.sizeOf(context).width;

  static bool isMobile(BuildContext context) => width(context) < mobileMax;

  static bool isTablet(BuildContext context) {
    final w = width(context);
    return w >= mobileMax && w < tabletMax;
  }

  static bool isDesktop(BuildContext context) => width(context) >= tabletMax;

  /// Picks a value for the current screen size.
  static T value<T>(
    BuildContext context, {
    required T mobile,
    T? tablet,
    required T desktop,
  }) {
    if (isMobile(context)) return mobile;
    if (isTablet(context)) return tablet ?? desktop;
    return desktop;
  }

  /// Page padding that shrinks on small screens.
  static EdgeInsets pagePadding(BuildContext context) =>
      EdgeInsets.all(value(context, mobile: 12.0, tablet: 16.0, desktop: 24.0));

  /// Dialog width capped to the screen so dialogs never overflow on phones.
  static double dialogWidth(BuildContext context, double preferred) {
    final max = width(context) - 48;
    return preferred > max ? max : preferred;
  }
}

/// Wraps a wide widget (e.g. a DataTable) so it scrolls horizontally when the
/// available width is smaller than [minWidth], and stretches to fill otherwise.
class HorizontalScrollTable extends StatelessWidget {
  final Widget child;
  final double minWidth;

  const HorizontalScrollTable({
    super.key,
    required this.child,
    this.minWidth = 700,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite && constraints.maxWidth > minWidth
            ? constraints.maxWidth
            : minWidth;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          primary: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: width),
            child: child,
          ),
        );
      },
    );
  }
}
