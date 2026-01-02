import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/event.dart';
import '../theme/app_theme.dart';

class CinematicEventCard extends StatelessWidget {
  final Event event;
  final VoidCallback onTap;
  final bool showDateBadge;

  const CinematicEventCard({
    super.key,
    required this.event,
    required this.onTap,
    this.showDateBadge = true,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);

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
              _buildContent(tokens),

              // 4. Date Badge (Top Right)
              if (showDateBadge) _buildDateBadge(tokens, theme),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBackgroundImage(ThemeData theme) {
    if (event.bannerUrl != null && event.bannerUrl!.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: event.bannerUrl!,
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
      // Fallback
      return Container(
        color: theme.colorScheme.primaryContainer,
        child: Icon(Icons.event,
            color: theme.colorScheme.primary.withValues(alpha: 0.5), size: 60),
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
            Colors.black.withValues(alpha: 0.2), // Mid-point tint
            Colors.black
                .withValues(alpha: 0.9), // Dark bottom for text readability
          ],
          stops: const [0.5, 0.7, 1.0],
        ),
      ),
    );
  }

  Widget _buildContent(AppTheme tokens) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title
          Text(
            event.title,
            style: tokens.headingMedium.copyWith(
              color: Colors.white,
              fontSize: 22,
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
                  event.location,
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

  Widget _buildDateBadge(AppTheme tokens, ThemeData theme) {
    // "Ticket Stub" style badge
    final date = event.dateTime;
    final months = [
      'JAN',
      'FEB',
      'MAR',
      'APR',
      'MAY',
      'JUN',
      'JUL',
      'AUG',
      'SEP',
      'OCT',
      'NOV',
      'DEC'
    ];

    return Positioned(
      top: 12,
      right: 12,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white
              .withValues(alpha: 0.9), // Almost solid white for contrast
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white, width: 1),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 4,
                offset: const Offset(0, 2)),
          ],
        ),
        child: Column(
          children: [
            Text(
              date.day.toString(),
              style: tokens.headingLarge.copyWith(
                color: Colors.black, // High contrast
                fontSize: 20,
                height: 1.0,
              ),
            ),
            Text(
              months[date.month - 1],
              style: tokens.labelSmall.copyWith(
                color: Colors.black87,
                fontWeight: FontWeight.bold,
                fontSize: 10,
                letterSpacing: 1.0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
