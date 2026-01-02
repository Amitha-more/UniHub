import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/club_post.dart';
import '../services/club_post_service.dart';
import 'create_post_screen.dart';
import 'post_details_screen.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../widgets/shimmers.dart';
import '../widgets/app_back_button.dart';
import '../widgets/empty_state.dart';
import '../theme/app_theme.dart';

class ClubFeedScreen extends StatefulWidget {
  final String clubId;
  final String clubName;
  final bool isAdmin;

  const ClubFeedScreen({
    super.key,
    required this.clubId,
    required this.clubName,
    required this.isAdmin,
  });

  @override
  State<ClubFeedScreen> createState() => _ClubFeedScreenState();
}

class _ClubFeedScreenState extends State<ClubFeedScreen> {
  final ClubPostService _postService = ClubPostService();
  final String _currentUserId = FirebaseAuth.instance.currentUser!.uid;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.clubName} Feed'),
        leading: const AppBackButton(),
      ),
      body: StreamBuilder<List<ClubPost>>(
        stream: _postService.getClubPosts(widget.clubId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const FeedShimmerList();
          }

          if (snapshot.hasError) {
            return EmptyState(
              icon: Icons.wifi_off,
              title: 'Can\'t load posts',
              subtitle: 'Check your connection and try again',
              action: OutlinedButton.icon(
                onPressed: () => setState(() {}),
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            );
          }

          final posts = snapshot.data ?? [];

          if (posts.isEmpty) {
            return EmptyState(
              icon: Icons.feed_outlined,
              title: 'No posts yet',
              subtitle: widget.isAdmin
                  ? 'Tap the + button to create a post'
                  : 'Posts will appear here',
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              setState(() {});
            },
            child: ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: posts.length,
              cacheExtent: 1000, // Pre-render items within 1000px
              itemBuilder: (context, index) => RepaintBoundary(
                key: ValueKey(posts[index].id),
                child: _buildPostCard(posts[index]),
              ),
            ),
          );
        },
      ),
      floatingActionButton: widget.isAdmin // Only show FAB for admins
          ? FloatingActionButton(
              onPressed: () => _navigateToCreatePost(),
              child: const Icon(Icons.add),
            )
          : null,
    );
  }

  Widget _buildPostCard(ClubPost post) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => _navigateToPostDetails(post),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            ListTile(
              leading: CircleAvatar(
                child: Text(post.authorName[0].toUpperCase()),
              ),
              title: Row(
                children: [
                  Builder(builder: (context) {
                    final tokens = context.tokens;
                    return Text(post.authorName,
                        style: tokens.bodyLarge
                            .copyWith(fontWeight: FontWeight.w600));
                  }),
                  const SizedBox(width: 8),
                  _buildPostTypeBadge(post.type),
                  if (post.isPinned) ...[
                    const SizedBox(width: 4),
                    Icon(Icons.push_pin,
                        size: 16,
                        color: Theme.of(context).colorScheme.tertiary),
                  ],
                ],
              ),
              subtitle: Builder(builder: (context) {
                final tokens = context.tokens;
                return Text(post.getRelativeTime(),
                    style: tokens.bodySmall
                        .copyWith(color: Theme.of(context).hintColor));
              }),
              trailing: widget.isAdmin || post.authorId == _currentUserId
                  ? PopupMenuButton<String>(
                      onSelected: (value) => _handlePostAction(value, post),
                      itemBuilder: (context) => [
                        if (widget.isAdmin)
                          PopupMenuItem(
                            value: 'pin',
                            child: Row(
                              children: [
                                Icon(post.isPinned
                                    ? Icons.push_pin_outlined
                                    : Icons.push_pin),
                                const SizedBox(width: 8),
                                Text(post.isPinned ? 'Unpin' : 'Pin'),
                              ],
                            ),
                          ),
                        if (post.authorId == _currentUserId || widget.isAdmin)
                          PopupMenuItem(
                            value: 'delete',
                            child: Row(
                              children: [
                                Icon(Icons.delete,
                                    color: Theme.of(context).colorScheme.error),
                                const SizedBox(width: 8),
                                Text('Delete',
                                    style: TextStyle(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .error)),
                              ],
                            ),
                          ),
                      ],
                    )
                  : null,
            ),

            // Content
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Builder(builder: (context) {
                final tokens = context.tokens;
                return Text(post.content, style: tokens.bodyLarge);
              }),
            ),

            // Images
            if (post.imageUrls.isNotEmpty) ...[
              const SizedBox(height: 12),
              SizedBox(
                height: 200,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: post.imageUrls.length,
                  itemBuilder: (context, index) => Padding(
                    padding: EdgeInsets.only(
                      left: index == 0 ? 16 : 4,
                      right: index == post.imageUrls.length - 1 ? 16 : 4,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: AspectRatio(
                        aspectRatio: 4 / 5,
                        child: Hero(
                          tag: post.imageUrls[index],
                          child: CachedNetworkImage(
                            imageUrl: post.imageUrls[index],
                            fit: BoxFit.cover,
                            fadeInDuration: const Duration(milliseconds: 200),
                            placeholder: (c, _) => Container(
                                color: Theme.of(context)
                                    .dividerColor
                                    .withOpacity(0.2)),
                            errorWidget: (c, _, __) =>
                                const Icon(Icons.broken_image),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],

            // Event link
            if (post.eventId != null) ...[
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.event,
                          size: 16,
                          color: Theme.of(context).colorScheme.primary),
                      const SizedBox(width: 4),
                      Builder(builder: (context) {
                        final tokens = context.tokens;
                        return Text('Linked to event',
                            style: tokens.labelSmall.copyWith(
                                color: Theme.of(context).colorScheme.primary));
                      }),
                    ],
                  ),
                ),
              ),
            ],

            // Actions
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                children: [
                  SizedBox(
                    width: 44,
                    height: 44,
                    child: IconButton(
                      icon: Icon(
                        post.likes.contains(_currentUserId)
                            ? Icons.favorite
                            : Icons.favorite_border,
                        color: post.likes.contains(_currentUserId)
                            ? Theme.of(context).colorScheme.error
                            : null,
                      ),
                      onPressed: () => _toggleLike(post),
                    ),
                  ),
                  Builder(builder: (context) {
                    final tokens = context.tokens;
                    return Text('${post.likes.length}',
                        style: tokens.bodySmall.copyWith(
                            color: Theme.of(context).colorScheme.onSurface));
                  }),
                  const SizedBox(width: 16),
                  SizedBox(
                    width: 44,
                    height: 44,
                    child: IconButton(
                      icon: const Icon(Icons.comment_outlined),
                      onPressed: () => _navigateToPostDetails(post),
                    ),
                  ),
                  Builder(builder: (context) {
                    final tokens = context.tokens;
                    return Text('${post.commentCount}',
                        style: tokens.bodySmall.copyWith(
                            color: Theme.of(context).colorScheme.onSurface));
                  }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPostTypeBadge(PostType type) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    Color backgroundColor;
    Color foregroundColor;
    String label;
    IconData icon;

    switch (type) {
      case PostType.announcement:
        backgroundColor = isDark
            ? theme.colorScheme.tertiary
            : theme.colorScheme.tertiary.withOpacity(0.2);
        foregroundColor =
            isDark ? theme.colorScheme.onTertiary : theme.colorScheme.tertiary;
        label = 'Announcement';
        icon = Icons.campaign;
        break;
      case PostType.event:
        backgroundColor = isDark
            ? theme.colorScheme.primary
            : theme.colorScheme.primary.withOpacity(0.2);
        foregroundColor =
            isDark ? theme.colorScheme.onPrimary : theme.colorScheme.primary;
        label = 'Event';
        icon = Icons.event;
        break;
      case PostType.poll:
        backgroundColor = isDark
            ? theme.colorScheme.secondary
            : theme.colorScheme.secondary.withOpacity(0.2);
        foregroundColor = isDark
            ? theme.colorScheme.onSecondary
            : theme.colorScheme.secondary;
        label = 'Poll';
        icon = Icons.poll;
        break;
      case PostType.general:
        return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: foregroundColor),
          const SizedBox(width: 4),
          Text(label,
              style: TextStyle(
                  fontSize: 10,
                  color: foregroundColor,
                  fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Future<void> _toggleLike(ClubPost post) async {
    try {
      await _postService.toggleLikePost(post.id, _currentUserId);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _handlePostAction(String action, ClubPost post) async {
    if (action == 'pin') {
      try {
        await _postService.togglePinPost(post.id, !post.isPinned);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text(post.isPinned ? 'Post unpinned' : 'Post pinned')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e')),
          );
        }
      }
    } else if (action == 'delete') {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Delete Post'),
          content: const Text('Are you sure you want to delete this post?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text('Delete',
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
          ],
        ),
      );

      if (confirm == true) {
        try {
          await _postService.deletePost(post.id);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Post deleted')),
            );
          }
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Error: $e')),
            );
          }
        }
      }
    }
  }

  void _navigateToCreatePost() {
    // Check if user is admin
    if (!widget.isAdmin) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Only admins can create posts')),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreatePostScreen(
          clubId: widget.clubId,
          clubName: widget.clubName,
        ),
      ),
    );
  }

  void _navigateToPostDetails(ClubPost post) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PostDetailsScreen(
          post: post,
          isAdmin: widget.isAdmin,
        ),
      ),
    );
  }
}
