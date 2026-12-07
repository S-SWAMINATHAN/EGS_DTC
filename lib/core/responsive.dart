import 'package:flutter/material.dart';

import 'app_spacing.dart';

class Responsive {
  Responsive._();

  static bool isMobile(BuildContext c) => MediaQuery.sizeOf(c).width < 600;

  static bool isTablet(BuildContext c) {
    final w = MediaQuery.sizeOf(c).width;
    return w >= 600 && w < 1024;
  }

  static bool isDesktop(BuildContext c) => MediaQuery.sizeOf(c).width >= 1024;

  static double pagePadding(BuildContext c) =>
      isMobile(c) ? AppSpacing.md : (isTablet(c) ? AppSpacing.xl : 48);

  static int gridColumns(BuildContext c) =>
      isMobile(c) ? 1 : (isTablet(c) ? 2 : 3);
}

/// Wrap every screen body with this: centers content and limits width on big screens.
class ResponsiveBody extends StatelessWidget {
  final Widget child;
  final double maxWidth;

  const ResponsiveBody({super.key, required this.child, this.maxWidth = 900});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: Responsive.pagePadding(context),
              vertical: AppSpacing.md,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
