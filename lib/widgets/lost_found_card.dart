import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/lost_found_item.dart';
import '../theme/app_theme.dart';

class LostFoundCard extends StatelessWidget {
  final LostFoundItem item;
  final VoidCallback onTap;

  const LostFoundCard({
    super.key,
    required this.item,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);

    // Determine status color based on item type and status
    final isLost = item.type == ItemType.lost;
    final statusColor = isLost ? Colors.redAccent : Colors.greenAccent;
    final statusLabel = isLost ? "LOST" : "FOUND";

    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 220,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // 1. Background Image (Full Bleed)
              _buildBackgroundImage(theme),

              // 2. Gradient Overlay (Bottom Up)
              _buildGradientOverlay(),

              // 3. Content (Title, Location)
              _buildContent(tokens, theme),

              // 4. Status Badge (Top Right)
              _buildStatusBadge(tokens, statusLabel, statusColor),

              // 5. Date Badge (Top Left) - Optional, mimicking event card style
              _buildDateBadge(tokens, theme),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBackgroundImage(ThemeData theme) {
    if (item.imageUrl != null && item.imageUrl!.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: item.imageUrl!,
        fit: BoxFit.cover,
        placeholder: (context, url) => Container(
          color: theme.colorScheme.surfaceContainerHighest,
          child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
        ),
        errorWidget: (context, url, error) => Container(
          color: theme.colorScheme.surfaceContainerHighest,
          child: Icon(Icons.broken_image,
              color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
              size: 40),
        ),
      );
    } else {
      // Fallback with icon
      return Container(
        color: theme.colorScheme.surfaceContainerHighest,
        child: Center(
          child: Icon(
            _getCategoryIcon(item.category),
            color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
            size: 60,
          ),
        ),
      );
    }
  }

  Widget _buildGradientOverlay() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            Colors.black.withValues(alpha: 0.2),
            Colors.black.withValues(alpha: 0.9),
          ],
          stops: const [0.5, 0.7, 1.0],
        ),
      ),
    );
  }

  Widget _buildContent(AppTheme tokens, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title
          Text(
            item.itemName,
            style: tokens.headingMedium.copyWith(
              color: Colors.white,
              fontSize: 20,
              height: 1.1,
              shadows: [
                Shadow(
                    color: Colors.black.withValues(alpha: 0.5),
                    blurRadius: 4,
                    offset: const Offset(0, 2)),
              ],
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),

          // Location / Time
          Row(
            children: [
              const Icon(Icons.location_on, color: Colors.white70, size: 14),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  item.location,
                  style: tokens.labelMedium.copyWith(color: Colors.white70),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(AppTheme tokens, String label, Color color) {
    return Positioned(
      top: 12,
      right: 12,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Text(
          label,
          style: tokens.labelSmall.copyWith(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.0,
          ),
        ),
      ),
    );
  }

  Widget _buildDateBadge(AppTheme tokens, ThemeData theme) {
    // Relative time badge
    final timeString = _timeAgo(item.createdAt);

    return Positioned(
      top: 12,
      left: 12,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          timeString,
          style: tokens.bodySmall.copyWith(
            color: Colors.white,
            fontSize: 10,
          ),
        ),
      ),
    );
  }

  IconData _getCategoryIcon(ItemCategory category) {
    switch (category) {
      case ItemCategory.electronics:
        return Icons.devices;
      case ItemCategory.clothing:
        return Icons.checkroom;
      case ItemCategory.accessories:
        return Icons.watch;
      case ItemCategory.books:
        return Icons.book;
      case ItemCategory.keys:
        return Icons.key;
      case ItemCategory.documents:
        return Icons.description;
      case ItemCategory.sports:
        return Icons.sports;
      case ItemCategory.jewelry:
        return Icons.diamond;
      case ItemCategory.bags:
        return Icons.work;
      case ItemCategory.other:
        return Icons.category;
    }
  }

  String _timeAgo(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      if (difference.inHours == 0) {
        return '${difference.inMinutes}m ago';
      }
      return '${difference.inHours}h ago';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return '${date.day}/${date.month}';
    }
  }
}
