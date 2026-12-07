import 'package:flutter/material.dart';

enum ScreenSizeClass { compact, medium, expanded }

class Responsive {
  Responsive._();

  static const double compactBreakpoint = 600;
  static const double expandedBreakpoint = 840;

  static ScreenSizeClass of(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return fromWidth(width);
  }

  static ScreenSizeClass fromWidth(double width) {
    if (width >= expandedBreakpoint) {
      return ScreenSizeClass.expanded;
    }
    if (width >= compactBreakpoint) {
      return ScreenSizeClass.medium;
    }
    return ScreenSizeClass.compact;
  }

  static bool isCompact(BuildContext context) =>
      of(context) == ScreenSizeClass.compact;

  static bool isMediumOrLarger(BuildContext context) =>
      of(context) != ScreenSizeClass.compact;

  static bool isExpanded(BuildContext context) =>
      of(context) == ScreenSizeClass.expanded;

  static double horizontalPadding(BuildContext context) {
    switch (of(context)) {
      case ScreenSizeClass.compact:
        return 16;
      case ScreenSizeClass.medium:
        return 24;
      case ScreenSizeClass.expanded:
        return 32;
    }
  }

  static int gridColumns(BuildContext context) {
    switch (of(context)) {
      case ScreenSizeClass.compact:
        return 1;
      case ScreenSizeClass.medium:
        return 2;
      case ScreenSizeClass.expanded:
        return 3;
    }
  }
}

class ResponsiveContentContainer extends StatelessWidget {
  const ResponsiveContentContainer({
    super.key,
    required this.child,
    this.maxWidth = 1160,
    this.padding,
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: padding ??
              EdgeInsets.symmetric(
                horizontal: Responsive.horizontalPadding(context),
              ),
          child: child,
        ),
      ),
    );
  }
}
