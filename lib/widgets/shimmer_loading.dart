import 'package:flutter/material.dart';
import 'dart:math' as math;

/// Lightweight shimmer loading animation
/// Much better visual feedback than CircularProgressIndicator
class ShimmerLoading extends StatefulWidget {
  final double width;
  final double height;
  final BorderRadius? borderRadius;
  final Duration duration;

  const ShimmerLoading({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius,
    this.duration = const Duration(milliseconds: 1500),
  });

  @override
  State<ShimmerLoading> createState() => _ShimmerLoadingState();
}

class _ShimmerLoadingState extends State<ShimmerLoading>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final baseColor = isDark ? Colors.grey[800]! : Colors.grey[300]!;
    final highlightColor = isDark ? Colors.grey[700]! : Colors.grey[100]!;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: widget.borderRadius ?? BorderRadius.circular(8),
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                baseColor,
                highlightColor,
                baseColor,
              ],
              stops: [
                0.0,
                _controller.value,
                1.0,
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Shimmer loading specifically for list items
class ShimmerListItem extends StatelessWidget {
  final double height;
  final EdgeInsets? padding;

  const ShimmerListItem({
    super.key,
    this.height = 80,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding ?? const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          // Avatar shimmer
          const ShimmerLoading(
            width: 48,
            height: 48,
            borderRadius: BorderRadius.all(Radius.circular(24)),
          ),
          const SizedBox(width: 12),
          // Content shimmer
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShimmerLoading(
                  width: double.infinity,
                  height: 16,
                  borderRadius: BorderRadius.circular(4),
                ),
                const SizedBox(height: 8),
                ShimmerLoading(
                  width: MediaQuery.of(context).size.width * 0.6,
                  height: 14,
                  borderRadius: BorderRadius.circular(4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Shimmer loading for cards
class ShimmerCard extends StatelessWidget {
  final double width;
  final double height;
  final EdgeInsets? margin;

  const ShimmerCard({
    super.key,
    this.width = 280,
    this.height = 200,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Resolve final dimensions based on parent constraints to avoid overflows
        final constrainedWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : width;
        final hasFiniteHeight = constraints.maxHeight.isFinite;
        final resolvedWidth = width.isFinite ? width : constrainedWidth;
        final resolvedHeight = hasFiniteHeight ? constraints.maxHeight : height;

  // Layout note: the fixed-height content area sits below an Expanded image section,
  // so we no longer need explicit reserved height calculations.

        return Container(
          width: resolvedWidth,
          height: resolvedHeight,
          margin: margin ?? const EdgeInsets.all(8),
          child: Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.max,
              children: [
                // Fill available vertical space for the image region to avoid overflow
                const Expanded(
                  child: ShimmerLoading(
                    width: double.infinity,
                    height: double.infinity,
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(12)),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ShimmerLoading(
                        width: math.min(
                          (resolvedWidth.isFinite
                                  ? resolvedWidth
                                  : MediaQuery.of(context).size.width),
                          MediaQuery.of(context).size.width,
                        ) * 0.7,
                        height: 16,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      const SizedBox(height: 8),
                      ShimmerLoading(
                        width: math.min(
                          (resolvedWidth.isFinite
                                  ? resolvedWidth
                                  : MediaQuery.of(context).size.width),
                          MediaQuery.of(context).size.width,
                        ) * 0.5,
                        height: 14,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
