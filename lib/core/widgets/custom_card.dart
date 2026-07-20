import 'package:flutter/material.dart';

class CustomCard extends StatelessWidget {
  final Widget child;
  final Color? color;
  final double? elevation;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final List<Color>? gradientColors;

  const CustomCard({
    super.key,
    required this.child,
    this.color,
    this.elevation,
    this.padding,
    this.onTap,
    this.gradientColors,
  });

  @override
  Widget build(BuildContext context) {
    Widget cardChild = Padding(
      padding: padding ?? const EdgeInsets.all(16.0),
      child: child,
    );

    if (gradientColors != null) {
      cardChild = Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: gradientColors!,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: cardChild,
      );
    }

    return Card(
      color: gradientColors != null ? Colors.transparent : color,
      elevation: elevation ?? (gradientColors != null ? 0 : 2),
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: onTap != null
          ? InkWell(
              onTap: onTap,
              child: cardChild,
            )
          : cardChild,
    );
  }
}
