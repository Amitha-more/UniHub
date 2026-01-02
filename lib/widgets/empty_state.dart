import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lottie/lottie.dart';

class EmptyState extends StatelessWidget {
  final IconData? icon;
  final String? lottieAsset;
  final String? svgAsset;
  final String title;
  final String? subtitle;
  final Widget? action;
  final double imageSize;

  const EmptyState({
    super.key,
    this.icon,
    this.lottieAsset,
    this.svgAsset,
    required this.title,
    this.subtitle,
    this.action,
    this.imageSize = 200,
  }) : assert(icon != null || lottieAsset != null || svgAsset != null,
            'Must provide icon, lottieAsset, or svgAsset');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    Widget buildImage() {
      if (lottieAsset != null) {
        return Lottie.asset(
          lottieAsset!,
          width: imageSize,
          height: imageSize,
          fit: BoxFit.contain,
        );
      } else if (svgAsset != null) {
        return SvgPicture.asset(
          svgAsset!,
          width: imageSize,
          height: imageSize,
          fit: BoxFit.contain,
        );
      } else {
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: theme.cardColor,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 56, color: theme.hintColor),
        );
      }
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            buildImage(),
            const SizedBox(height: 24),
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              textAlign: TextAlign.center,
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(
                subtitle!,
                style: TextStyle(color: theme.hintColor),
                textAlign: TextAlign.center,
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: 24),
              action!,
            ]
          ],
        ),
      ),
    );
  }
}
