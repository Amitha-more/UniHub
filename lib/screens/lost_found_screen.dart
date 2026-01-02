import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/lost_found_service.dart';
import '../models/lost_found_item.dart';
import '../models/claim.dart';
import '../theme/app_theme.dart';
import '../widgets/app_back_button.dart';
import 'create_lost_found_screen.dart';
import 'lost_found_detail_screen.dart';
import 'claims_screen.dart';

import '../widgets/error_state_widget.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import '../widgets/lost_found_card.dart';

class LostFoundScreen extends StatefulWidget {
  const LostFoundScreen({super.key});

  @override
  State<LostFoundScreen> createState() => _LostFoundScreenState();
}

class _LostFoundScreenState extends State<LostFoundScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final LostFoundService _service = LostFoundService();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.tokens;

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(
          'Lost & Found',
          style: tokens.headingXL.copyWith(fontSize: 30),
        ),
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: theme.scaffoldBackgroundColor,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'My Posts', icon: Icon(Icons.person)),
            Tab(text: 'Claims', icon: Icon(Icons.gavel)),
          ],
          indicatorColor: theme.colorScheme.primary,
          labelColor: theme.colorScheme.primary,
          unselectedLabelColor: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _MyPostsTab(service: _service),
          _ClaimsTab(service: _service),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreateOptions(),
        icon: const Icon(Icons.add),
        label: const Text('Post Item'),
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: theme.colorScheme.onPrimary,
      ),
    );
  }

  void _showCreateOptions() {
    final tokens = context.tokens;

    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'What would you like to post?',
              style: tokens.headingSmall,
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _CreateOptionCard(
                    title: 'Lost Item',
                    subtitle: 'I lost something',
                    icon: Icons.search_off,
                    color: Colors.red[400]!,
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const CreateLostFoundScreen(
                            itemType: ItemType.lost,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _CreateOptionCard(
                    title: 'Found Item',
                    subtitle: 'I found something',
                    icon: Icons.find_in_page_outlined,
                    color: Colors.green[400]!,
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const CreateLostFoundScreen(
                            itemType: ItemType.found,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }
}

class _CreateOptionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _CreateOptionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, size: 32, color: color),
            const SizedBox(height: 8),
            Text(
              title,
              style: tokens.bodyLarge.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: tokens.bodySmall.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// =================== TAB CONTENT WIDGETS ===================

class _MyPostsTab extends StatelessWidget {
  final LostFoundService service;

  const _MyPostsTab({required this.service});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<LostFoundItem>>(
      stream: service.getUserItems(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          // Shimmer loading
          return GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 0.75, // Adjust for card height
            ),
            itemCount: 6,
            itemBuilder: (context, index) => Container(
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          );
        }

        if (snapshot.hasError) {
          return ErrorStateWidget(
            message: 'Failed to load posts',
            details: snapshot.error.toString(),
            onRetry: () {
              (context as Element).markNeedsBuild();
            },
          );
        }

        final items = snapshot.data ?? [];

        if (items.isEmpty) {
          return const EmptyStateWidget(
            title: 'No Posts Yet',
            message: 'You haven\'t posted any lost or found items.',
            icon: Icons.post_add,
          );
        }

        return AnimationLimiter(
            child: GridView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 0.75, // Taller aspect ratio for cinematic feel
          ),
          itemCount: items.length,
          itemBuilder: (context, index) {
            return AnimationConfiguration.staggeredGrid(
              position: index,
              duration: const Duration(milliseconds: 375),
              columnCount: 2,
              child: ScaleAnimation(
                child: FadeInAnimation(
                  child: LostFoundCard(
                    item: items[index],
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => LostFoundDetailScreen(
                          itemId: items[index].id,
                          itemType: items[index].type,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ));
      },
    );
  }
}

class _ClaimsTab extends StatelessWidget {
  final LostFoundService service;

  const _ClaimsTab({required this.service});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Claim>>(
      stream: service.getUserClaims(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return ErrorStateWidget(
            message: 'Failed to load claims',
            details: snapshot.error.toString(),
            onRetry: () {
              (context as Element).markNeedsBuild();
            },
          );
        }

        final claims = snapshot.data ?? [];

        if (claims.isEmpty) {
          return const EmptyStateWidget(
            title: 'No Claims Yet',
            message: 'Claims will appear here when you make or receive them.',
            icon: Icons.gavel,
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: claims.length,
          itemBuilder: (context, index) {
            return _ClaimCard(
              claim: claims[index],
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ClaimsScreen(
                    claimId: claims[index].id,
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

// =================== CARD WIDGETS ===================

class _ClaimCard extends StatefulWidget {
  final Claim claim;
  final VoidCallback onTap;

  const _ClaimCard({
    required this.claim,
    required this.onTap,
  });

  @override
  State<_ClaimCard> createState() => _ClaimCardState();
}

class _ClaimCardState extends State<_ClaimCard> {
  final LostFoundService _service = LostFoundService();
  LostFoundItem? _lostItem;
  LostFoundItem? _foundItem;

  @override
  void initState() {
    super.initState();
    _loadItemData();
  }

  Future<void> _loadItemData() async {
    try {
      final results = await Future.wait([
        _service.getItemById(widget.claim.lostItemId, ItemType.lost),
        _service.getItemById(widget.claim.foundItemId, ItemType.found),
      ]);

      if (mounted) {
        setState(() {
          _lostItem = results[0];
          _foundItem = results[1];
        });
      }
    } catch (e) {
      // Handle error silently - will show fallback text
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final isClaimerView = user?.uid == widget.claim.claimerId;
    final theme = Theme.of(context);
    final tokens = context.tokens;

    // Get item name for display
    String getItemDisplayName() {
      if (isClaimerView) {
        // Claimer sees: "iPhone 13 - Claimed from John"
        return _foundItem?.itemName ?? 'Item';
      } else {
        // Finder sees: "iPhone 13 - Claimed by Sarah"
        return _lostItem?.itemName ?? 'Item';
      }
    }

    String getUserDisplayName() {
      if (isClaimerView) {
        return widget.claim.finderName.isNotEmpty
            ? widget.claim.finderName
            : 'Anonymous';
      } else {
        return widget.claim.claimerName.isNotEmpty
            ? widget.claim.claimerName
            : 'Anonymous';
      }
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    isClaimerView ? Icons.upload : Icons.download,
                    size: 16,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isClaimerView ? 'Your Claim' : 'Claim Request',
                    style: tokens.bodyMedium.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: _getClaimStatusColor(widget.claim.status)
                          .withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      widget.claim.statusDisplayName,
                      style: tokens.labelSmall.copyWith(
                        fontWeight: FontWeight.bold,
                        color: _getClaimStatusColor(widget.claim.status),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                getItemDisplayName(),
                style: tokens.bodyLarge.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                isClaimerView
                    ? 'Claimed from ${getUserDisplayName()}'
                    : 'Claimed by ${getUserDisplayName()}',
                style: tokens.bodyMedium.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Created ${_formatDate(widget.claim.createdAt)}',
                style: tokens.bodySmall.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (widget.claim.finderMessage != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.green[50],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.message, size: 16, color: Colors.green[700]),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          widget.claim.finderMessage!,
                          style: tokens.bodyMedium.copyWith(
                            color: Colors.green[700],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// =================== HELPER FUNCTIONS ===================

Color _getClaimStatusColor(ClaimStatus status) {
  switch (status) {
    case ClaimStatus.pending:
      return Colors.orange;
    case ClaimStatus.approved:
      return Colors.green;
    case ClaimStatus.rejected:
      return Colors.red;
    case ClaimStatus.resolved:
      return Colors.blue;
  }
}

String _formatDate(DateTime date) {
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
    return '${date.day}/${date.month}/${date.year}';
  }
}
