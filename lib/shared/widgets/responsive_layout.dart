import 'package:flutter/material.dart';

import '../../core/theme/app_tokens.dart';

/// Screen width breakpoints for phone, foldable, and Android tablet layouts.
abstract final class AppBreakpoints {
  static const double tablet = 600;
  static const double twoColumn = 720;
  static const double formMaxWidth = 480;
  static const double contentMaxWidth = 680;
  static const double wideContentMaxWidth = 1120;
}

/// Constrains single-column flows on wide screens while filling phones cleanly.
class ResponsiveCenter extends StatelessWidget {
  const ResponsiveCenter({
    super.key,
    required this.child,
    this.maxWidth = AppBreakpoints.contentMaxWidth,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final effectiveWidth = constraints.maxWidth > maxWidth
            ? maxWidth
            : constraints.maxWidth;
        final content = padding == EdgeInsets.zero
            ? child
            : Padding(padding: padding, child: child);
        return Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: effectiveWidth,
            height: constraints.hasBoundedHeight ? constraints.maxHeight : null,
            child: content,
          ),
        );
      },
    );
  }
}

/// Navigation item metadata shared between mobile NavigationBar and tablet NavigationRail.
class AdaptiveDestination {
  const AdaptiveDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Renders bottom navigation on phones and a NavigationRail on >= 600dp tablets.
class AdaptiveNavShell extends StatelessWidget {
  const AdaptiveNavShell({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.destinations,
    required this.body,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final List<AdaptiveDestination> destinations;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final useRail = width >= AppBreakpoints.tablet;
    final palette = context.palette;

    if (!useRail) {
      return Scaffold(
        body: body,
        bottomNavigationBar: NavigationBar(
          selectedIndex: selectedIndex,
          onDestinationSelected: onDestinationSelected,
          destinations: destinations
              .map(
                (item) => NavigationDestination(
                  icon: Icon(item.icon),
                  selectedIcon: Icon(item.selectedIcon),
                  label: item.label,
                ),
              )
              .toList(),
        ),
      );
    }

    return Scaffold(
      body: Row(
        children: [
          SafeArea(
            right: false,
            child: NavigationRail(
              selectedIndex: selectedIndex,
              onDestinationSelected: onDestinationSelected,
              labelType: NavigationRailLabelType.all,
              backgroundColor: palette.surface,
              indicatorColor: palette.primary.withValues(alpha: 0.16),
              selectedIconTheme: IconThemeData(color: palette.primary),
              unselectedIconTheme: IconThemeData(color: palette.textMid),
              selectedLabelTextStyle: TextStyle(
                color: palette.textHigh,
                fontWeight: FontWeight.w700,
              ),
              unselectedLabelTextStyle: TextStyle(
                color: palette.textMid,
                fontWeight: FontWeight.w600,
              ),
              destinations: destinations
                  .map(
                    (item) => NavigationRailDestination(
                      icon: Icon(item.icon),
                      selectedIcon: Icon(item.selectedIcon),
                      label: Text(item.label),
                    ),
                  )
                  .toList(),
            ),
          ),
          VerticalDivider(width: 1, thickness: 1, color: palette.border),
          Expanded(child: body),
        ],
      ),
    );
  }
}

/// Renders a single-column centered ListView on phones and a side-by-side
/// two-column ListView when the available pane width is >= [AppBreakpoints.twoColumn].
class ResponsiveTwoColumn extends StatelessWidget {
  const ResponsiveTwoColumn({
    super.key,
    required this.leftChildren,
    required this.rightChildren,
    this.mobileChildren,
    this.padding = const EdgeInsets.all(16),
    this.gap = 16,
    this.leftFlex = 1,
    this.rightFlex = 1,
  });

  final List<Widget> leftChildren;
  final List<Widget> rightChildren;
  final List<Widget>? mobileChildren;
  final EdgeInsetsGeometry padding;
  final double gap;
  final int leftFlex;
  final int rightFlex;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final useTwoColumn =
            constraints.maxWidth >= AppBreakpoints.twoColumn &&
            leftChildren.isNotEmpty &&
            rightChildren.isNotEmpty;

        if (!useTwoColumn) {
          return ResponsiveCenter(
            maxWidth: AppBreakpoints.contentMaxWidth,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: padding,
              children:
                  mobileChildren ??
                  [
                    ...leftChildren,
                    if (leftChildren.isNotEmpty && rightChildren.isNotEmpty)
                      SizedBox(height: gap),
                    ...rightChildren,
                  ],
            ),
          );
        }

        return ResponsiveCenter(
          maxWidth: AppBreakpoints.wideContentMaxWidth,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: padding,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: leftFlex,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: leftChildren,
                    ),
                  ),
                  SizedBox(width: gap),
                  Expanded(
                    flex: rightFlex,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: rightChildren,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
