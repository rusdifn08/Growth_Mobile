import 'package:flutter/material.dart';
import 'package:clay_containers/clay_containers.dart';
import '../theme/app_colors.dart';

class BaseClayCard extends StatelessWidget {
  final Widget child;
  final double? height;
  final double? width;
  final double borderRadius;
  final Color? color;
  final bool emboss;
  final EdgeInsetsGeometry padding;

  const BaseClayCard({
    super.key,
    required this.child,
    this.height,
    this.width,
    this.borderRadius = 24,
    this.color,
    this.emboss = false,
    this.padding = const EdgeInsets.all(20),
  });

  @override
  Widget build(BuildContext context) {
    return ClayContainer(
      height: height,
      width: width,
      color: color ?? AppColors.surfaceClay,
      borderRadius: borderRadius,
      depth: 30,      // Membuat shadow 3D lebih pop-up (Clay effect)
      spread: 5,
      curveType: CurveType.concave,
      emboss: emboss,
      child: Padding(
        padding: padding,
        child: child,
      ),
    );
  }
}
