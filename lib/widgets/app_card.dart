import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Weisse Karte mit runden Ecken und weichem Schatten.
///
/// Eigenes Widget statt `Card`, weil Material-Schatten anders aussehen als
/// im Prototyp. Überall, wo eine Karte gebraucht wird, nur noch `AppCard`.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 24,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: AppColors.cardShadow,
      ),
      child: child,
    );
  }
}
