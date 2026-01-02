import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

class FeedShimmerList extends StatelessWidget {
  const FeedShimmerList({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: 6,
      itemBuilder: (_, __) => Shimmer.fromColors(
        baseColor: theme.dividerColor.withOpacity(0.3),
        highlightColor: theme.dividerColor.withOpacity(0.15),
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(width: 40, height: 40, decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white)),
                  const SizedBox(width: 12),
                  Expanded(child: Container(height: 12, color: Colors.white)),
                ],
              ),
              const SizedBox(height: 12),
              Container(height: 12, width: double.infinity, color: Colors.white),
              const SizedBox(height: 8),
              Container(height: 12, width: MediaQuery.of(context).size.width * 0.6, color: Colors.white),
              const SizedBox(height: 12),
              Container(height: 160, width: double.infinity, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}

class GalleryShimmerGrid extends StatelessWidget {
  const GalleryShimmerGrid({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GridView.builder(
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: 12,
      itemBuilder: (_, __) => Shimmer.fromColors(
        baseColor: theme.dividerColor.withOpacity(0.3),
        highlightColor: theme.dividerColor.withOpacity(0.15),
        child: Container(color: theme.cardColor),
      ),
    );
  }
}
