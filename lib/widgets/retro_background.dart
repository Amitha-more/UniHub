import 'package:flutter/material.dart';

class RetroBackground extends StatelessWidget {
  final Widget child;
  final bool showOrb;

  const RetroBackground({
    super.key,
    required this.child,
    this.showOrb = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Stack(
      children: [
        // 1. Base Color
        Container(color: theme.scaffoldBackgroundColor),

        // 2. Dot Grid Pattern
        Positioned.fill(
          child: CustomPaint(
            painter: _DotGridPainter(
              color: theme.dividerColor.withOpacity(isDark ? 0.05 : 0.1),
              spacing: 24.0,
            ),
          ),
        ),

        // 3. Glowing Orb (Top Right)
        if (showOrb)
          Positioned(
            top: -100,
            right: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: theme.colorScheme.secondary.withOpacity(0.15),
                boxShadow: [
                  BoxShadow(
                    color: theme.colorScheme.secondary.withOpacity(0.2),
                    blurRadius: 100,
                    spreadRadius: 50,
                  ),
                ],
              ),
            ),
          ),

        // 4. Content
        SafeArea(child: child),
      ],
    );
  }
}

class _DotGridPainter extends CustomPainter {
  final Color color;
  final double spacing;

  _DotGridPainter({required this.color, required this.spacing});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    for (double x = 0; x < size.width; x += spacing) {
      for (double y = 0; y < size.height; y += spacing) {
        canvas.drawCircle(Offset(x, y), 1.5, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
