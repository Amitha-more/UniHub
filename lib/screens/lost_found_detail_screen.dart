import 'package:flutter/material.dart';
import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../services/lost_found_service.dart';
import '../models/lost_found_item.dart';
import '../models/match.dart';
import '../theme/app_theme.dart';

class LostFoundDetailScreen extends StatefulWidget {
  final String itemId;
  final ItemType itemType;
  final ItemMatch? matchContext; // Optional match context for claiming

  const LostFoundDetailScreen({
    super.key,
    required this.itemId,
    required this.itemType,
    this.matchContext,
  });

  @override
  State<LostFoundDetailScreen> createState() => _LostFoundDetailScreenState();
}

class _LostFoundDetailScreenState extends State<LostFoundDetailScreen> {
  final LostFoundService _service = LostFoundService();
  final TextEditingController _claimMessageController = TextEditingController();

  LostFoundItem? _item;
  List<ItemMatch> _matches = [];
  bool _isLoading = true;
  bool _isSubmittingClaim = false;
  StreamSubscription? _matchesSubscription;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _matchesSubscription?.cancel();
    _claimMessageController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final item = await _service.getItemById(widget.itemId, widget.itemType);
      if (item != null) {
        setState(() {
          _item = item;
        });

        // Load matches for this item
        _matchesSubscription =
            _service.getMatchesForItem(widget.itemId, widget.itemType).listen(
          (matches) {
            if (mounted) {
              setState(() {
                _matches = matches;
                _isLoading = false;
              });
            }
          },
        );
      } else {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_item == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Item Not Found')),
        body: const Center(
          child: Text('This item could not be found.'),
        ),
      );
    }

    final user = FirebaseAuth.instance.currentUser;
    final isOwner = user?.uid == _item!.userId;
    // Only allow claims if not owner, item is active, user logged in, AND match context exists
    final canClaim = !isOwner &&
        _item!.isActive &&
        user != null &&
        widget.matchContext != null;

    final theme = Theme.of(context);
    final tokens = context.tokens;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(
          _item!.itemName,
          style: tokens.headingLarge
              .copyWith(color: Colors.white, fontSize: 22, shadows: [
            Shadow(color: Colors.black.withValues(alpha: 0.5), blurRadius: 4),
          ]),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      body: Stack(
        children: [
          // 1. Full Bleed Background Image
          Positioned.fill(
            child: _item!.imageUrl != null
                ? CachedNetworkImage(
                    imageUrl: _item!.imageUrl!,
                    fit: BoxFit.cover,
                  )
                : Container(
                    color: theme.colorScheme.surfaceContainerHighest,
                    child: Center(
                      child: Icon(
                        Icons.image_not_supported_outlined,
                        size: 100,
                        color: theme.colorScheme.onSurfaceVariant
                            .withValues(alpha: 0.2),
                      ),
                    ),
                  ),
          ),

          // 2. Gradient Overlay
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.3),
                    Colors.transparent,
                    theme.scaffoldBackgroundColor.withValues(alpha: 0.8),
                    theme.scaffoldBackgroundColor,
                  ],
                  stops: const [0.0, 0.4, 0.6, 1.0],
                ),
              ),
            ),
          ),

          // 3. Scrollable Content
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const SizedBox(
                    height: 150), // Spacer for header image visibility

                // Main Info Card
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: theme.cardColor.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: theme.colorScheme.outline.withValues(alpha: 0.1),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _buildModernBadge(
                            context,
                            _item!.typeDisplayName,
                            _item!.type == ItemType.lost
                                ? Colors.red
                                : Colors.green,
                          ),
                          const SizedBox(width: 8),
                          _buildModernBadge(
                            context,
                            _item!.statusDisplayName,
                            _getStatusColor(_item!.status),
                          ),
                          const Spacer(),
                          Text(
                            DateFormat('MMM d').format(_item!.createdAt),
                            style: tokens.labelMedium.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _item!.itemName,
                        style: tokens.headingXL.copyWith(fontSize: 28),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(Icons.location_on_outlined,
                              size: 16, color: theme.colorScheme.secondary),
                          const SizedBox(width: 4),
                          Text(
                            _item!.location,
                            style: tokens.bodyLarge
                                .copyWith(color: theme.colorScheme.secondary),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Text("Description", style: tokens.headingSmall),
                      const SizedBox(height: 8),
                      Text(
                        _item!.description,
                        style: tokens.bodyLarge.copyWith(height: 1.5),
                      ),
                      const SizedBox(height: 24),
                      if (_item!.color.isNotEmpty) ...[
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color:
                                    theme.colorScheme.surfaceContainerHighest,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(Icons.palette_outlined,
                                  size: 20,
                                  color: theme.colorScheme.onSurfaceVariant),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text("Color",
                                    style: tokens.labelSmall.copyWith(
                                        color: theme
                                            .colorScheme.onSurfaceVariant)),
                                Text(_item!.color, style: tokens.bodyLarge),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Helper Cards (Contact / Matches)
                if (isOwner && _matches.isNotEmpty) ...[
                  _buildMatchesSection(tokens, theme),
                ] else if (!isOwner) ...[
                  _buildContactSection(tokens, theme),
                ],

                const SizedBox(height: 30),

                // Claim Action
                if (canClaim)
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _isSubmittingClaim ? null : _showClaimDialog,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.colorScheme.primary,
                        foregroundColor: theme.colorScheme.onPrimary,
                        elevation: 4,
                        shadowColor:
                            theme.colorScheme.primary.withValues(alpha: 0.4),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: _isSubmittingClaim
                          ? const CircularProgressIndicator(color: Colors.white)
                          : Text(
                              _item!.type == ItemType.found
                                  ? 'Claim This Item'
                                  : 'I Found This Item',
                              style: tokens.labelLarge.copyWith(
                                fontSize: 18,
                                color: theme.colorScheme.onPrimary,
                              ),
                            ),
                    ),
                  ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModernBadge(BuildContext context, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 11,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildContactSection(AppTheme tokens, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: theme.colorScheme.primaryContainer,
            radius: 24,
            child: Text(
              _item!.userName.isNotEmpty
                  ? _item!.userName.substring(0, 1).toUpperCase()
                  : '?',
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onPrimaryContainer),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Posted by",
                    style: tokens.labelSmall
                        .copyWith(color: theme.colorScheme.onSurfaceVariant)),
                Text(_item!.userName, style: tokens.headingSmall),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMatchesSection(AppTheme tokens, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Potential Matches Found",
          style: tokens.headingSmall,
        ),
        const SizedBox(height: 12),
        ..._matches.map((match) => _MatchTile(
              match: match,
              onTap: () => _viewMatchedItem(match),
            )),
      ],
    );
  }

  void _showClaimDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          _item!.type == ItemType.found
              ? 'Claim This Item'
              : 'Report Found Item',
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _item!.type == ItemType.found
                  ? 'Is this your lost item? The finder will review your claim and may ask for verification.'
                  : 'Did you find this lost item? The owner will be notified of your claim.',
              style: const TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _claimMessageController,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'Additional Message (Optional)',
                hintText: _item!.type == ItemType.found
                    ? 'Describe where you think you lost it, or any identifying details...'
                    : 'Let the owner know where/how you found it...',
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: _submitClaim,
            child: Text(
              _item!.type == ItemType.found ? 'Submit Claim' : 'Report Found',
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _submitClaim() async {
    Navigator.pop(context); // Close dialog

    setState(() {
      _isSubmittingClaim = true;
    });

    try {
      // Use match context if available, otherwise handle direct claims
      if (widget.matchContext != null) {
        // We have a match context, use the proper item IDs
        await _service.createClaim(
          widget.matchContext!.lostItemId,
          widget.matchContext!.foundItemId,
          _claimMessageController.text.trim().isNotEmpty
              ? _claimMessageController.text.trim()
              : null,
        );
      } else {
        // Direct claim without match context
        // This is only for found items where someone wants to claim without a match
        throw Exception(
            'Claiming requires a match. Please post a lost item first to create matches.');
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Claim submitted successfully! The owner will be notified.'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error submitting claim: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmittingClaim = false;
        });
      }
    }
  }

  Future<void> _viewMatchedItem(ItemMatch match) async {
    // Get the opposite item
    final oppositeItemId =
        _item!.type == ItemType.lost ? match.foundItemId : match.lostItemId;
    final oppositeType =
        _item!.type == ItemType.lost ? ItemType.found : ItemType.lost;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => LostFoundDetailScreen(
          itemId: oppositeItemId,
          itemType: oppositeType,
          matchContext: match, // Pass the match information
        ),
      ),
    );
  }

  Color _getStatusColor(ItemStatus status) {
    switch (status) {
      case ItemStatus.active:
        return Colors.green;
      case ItemStatus.claimed:
        return Colors.orange;
      case ItemStatus.resolved:
        return Colors.blue;
      case ItemStatus.expired:
        return Colors.grey;
    }
  }
}

class _MatchTile extends StatelessWidget {
  final ItemMatch match;
  final VoidCallback onTap;

  const _MatchTile({
    required this.match,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.orange.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.orange.withValues(alpha: 0.2)),
      ),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        leading: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.orange,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            match.matchPercentage,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
        title: const Text(
          'Match Found',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          'Tap to view details',
          style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
        ),
        trailing: Icon(Icons.arrow_forward_ios,
            size: 16, color: theme.colorScheme.onSurface),
        onTap: onTap,
      ),
    );
  }
}
