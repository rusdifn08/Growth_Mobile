import 'dart:ui';
import 'package:flutter/material.dart';
import '../../../../../../design_system/atoms/liquid_progress_orb.dart';

class NeumorphicDashboardCard extends StatelessWidget {
  final String title;
  final double progress;
  final Color baseColor;
  final List<Widget> items;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool showLiquidOrb;

  const NeumorphicDashboardCard({
    super.key,
    required this.title,
    required this.progress,
    required this.baseColor,
    required this.items,
    this.onTap,
    this.onLongPress,
    this.showLiquidOrb = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: baseColor,
          borderRadius: BorderRadius.circular(40),
          boxShadow: [
            // Soft outer shadows for neumorphism
            BoxShadow(
              color: baseColor.withOpacity(0.5),
              blurRadius: 20,
              spreadRadius: -2,
              offset: const Offset(0, 15),
            ),
            const BoxShadow(
              color: Colors.white24,
              blurRadius: 20,
              spreadRadius: -2,
              offset: Offset(-10, -10),
            ),
          ],
          border: Border.all(color: Colors.white.withOpacity(0.2), width: 1.5),
        ),
        child: Column(
          children: [
            Row(
              children: [
                // Left Side: Liquid Orb
                if (showLiquidOrb) ...[
                  LiquidProgressOrb(
                    progress: progress,
                    liquidColor: _getLiquidColor(),
                    size: 110,
                  ),
                  const SizedBox(width: 20),
                ],
                
                // Right Side: Glass Panel
                Expanded(
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // Glass Panel Background
                      ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                          child: Container(
                            padding: const EdgeInsets.only(top: 24, left: 16, right: 16, bottom: 16),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.25),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.white.withOpacity(0.5), width: 1.5),
                              boxShadow: [
                                BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(5, 5))
                              ],
                            ),
                            child: items.isEmpty
                                ? const Center(child: Text('No items yet', style: TextStyle(color: Colors.black54, fontStyle: FontStyle.italic)))
                                : Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: items,
                                  ),
                          ),
                        ),
                      ),
                      
                      // Top Tape Badge
                      Positioned(
                        top: -12,
                        left: 0,
                        right: 0,
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.6),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.white.withOpacity(0.8), width: 1),
                              boxShadow: [
                                BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 5, offset: const Offset(0, 3)),
                              ]
                            ),
                            child: Text(
                              title.toUpperCase(),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.5,
                                color: Colors.black87,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            
            // Bottom Progress Bar (only if liquid orb is hidden)
            if (!showLiquidOrb) ...[
              const SizedBox(height: 20),
              Container(
                height: 8,
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white.withOpacity(0.3), width: 1),
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return Stack(
                      children: [
                        Container(
                          width: constraints.maxWidth * progress.clamp(0.0, 1.0),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                Color(0xFFFFD700), // Very high contrast gold/yellow
                                Color(0xFFFF3D00), // Vibrant orange-red
                              ],
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                            ),
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: [
                              BoxShadow(color: const Color(0xFFFFD700).withOpacity(0.5), blurRadius: 8, offset: const Offset(0, 2)),
                            ],
                          ),
                        ),
                      ],
                    );
                  }
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${(progress * 100).toInt()}% Completed',
                style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
              )
            ],
          ],
        ),
      ),
    );
  }

  Color _getLiquidColor() {
    // Return a slightly contrasting warm/complementary color for the liquid
    // This could be passed in, but deriving it makes it easy.
    if (baseColor == const Color(0xFF1E3A8A)) return const Color(0xFFFF7A51); // Navy Blue -> Coral Orange
    if (baseColor == const Color(0xFF4CAF50)) return const Color(0xFFFFC107); // Green -> Yellow
    if (baseColor == const Color(0xFF9C27B0)) return const Color(0xFF00BCD4); // Purple -> Cyan
    if (baseColor == const Color(0xFF2196F3)) return const Color(0xFF4CAF50); // Blue -> Green
    return const Color(0xFFFF7A51); // Default Coral
  }
}

class DashboardListItem extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool isChecked;
  final bool showCheckbox;
  final VoidCallback? onTap;
  
  const DashboardListItem({
    super.key,
    required this.title,
    this.subtitle,
    this.isChecked = false,
    this.showCheckbox = true,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 4.0),
        child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title.toUpperCase(),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: Colors.black87,
                    decoration: isChecked ? TextDecoration.lineThrough : null,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: const TextStyle(
                      fontSize: 9,
                      color: Colors.black54,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ]
              ],
            ),
          ),
          if (showCheckbox) ...[
            const SizedBox(width: 8),
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: isChecked ? Colors.green.withOpacity(0.3) : Colors.white.withOpacity(0.3),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: isChecked ? Colors.green : Colors.white, width: 2),
              ),
              child: isChecked 
                  ? const Icon(Icons.check_rounded, size: 14, color: Colors.green)
                  : null,
            )
          ]
        ],
      ),
      ),
    );
  }
}
