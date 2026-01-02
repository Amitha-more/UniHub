import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/club_post.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../widgets/app_back_button.dart';
import '../models/club_comment.dart';
import '../services/club_post_service.dart';
import '../theme/app_theme.dart';

class PostDetailsScreen extends StatefulWidget {
  final ClubPost post;
  final bool isAdmin;

  const PostDetailsScreen({
    super.key,
    required this.post,
    required this.isAdmin,
  });

  @override
  State<PostDetailsScreen> createState() => _PostDetailsScreenState();
}

class _PostDetailsScreenState extends State<PostDetailsScreen> {
  final TextEditingController _commentController = TextEditingController();
  final ClubPostService _postService = ClubPostService();
  final String _currentUserId = FirebaseAuth.instance.currentUser!.uid;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Builder(builder: (context) {
          final tokens = context.tokens;
          return Text('Post',
              style: tokens.headingXL.copyWith(fontWeight: FontWeight.w300));
        }),
      ),
      body: Column(
        children: [
          // Post content
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Post header
                  ListTile(
                    leading: CircleAvatar(
                      child: Text(widget.post.authorName[0].toUpperCase()),
                    ),
                    title: Row(
                      children: [
                        Builder(builder: (context) {
                          final tokens = context.tokens;
                          return Text(widget.post.authorName,
                              style: tokens.bodyLarge
                                  .copyWith(fontWeight: FontWeight.w600));
                        }),
                        const SizedBox(width: 8),
                        _buildPostTypeBadge(widget.post.type),
                        if (widget.post.isPinned) ...[
                          const SizedBox(width: 4),
                          Icon(Icons.push_pin,
                              size: 16,
                              color: Theme.of(context).colorScheme.tertiary),
                        ],
                      ],
                    ),
                    subtitle: Builder(builder: (context) {
                      final tokens = context.tokens;
                      return Text(widget.post.getRelativeTime(),
                          style: tokens.bodySmall
                              .copyWith(color: Theme.of(context).hintColor));
                    }),
                  ),

                  // Post content
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Builder(builder: (context) {
                      final tokens = context.tokens;
                      return Text(widget.post.content, style: tokens.bodyLarge);
                    }),
                  ),

                  // Images
                  if (widget.post.imageUrls.isNotEmpty) ...[
                    SizedBox(
                      height: 250,
                      child: PageView.builder(
                        itemCount: widget.post.imageUrls.length,
                        itemBuilder: (context, index) {
                          final url = widget.post.imageUrls[index];
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Hero(
                                tag: url,
                                child: CachedNetworkImage(
                                  imageUrl: url,
                                  fit: BoxFit.cover,
                                  fadeInDuration:
                                      const Duration(milliseconds: 200),
                                  placeholder: (c, _) => Container(
                                      color: Theme.of(context)
                                          .dividerColor
                                          .withOpacity(0.2)),
                                  errorWidget: (c, _, __) =>
                                      const Icon(Icons.broken_image),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],

                  // Event link
                  if (widget.post.eventId != null) ...[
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
                            Text('Linked to event',
                                style: TextStyle(
                                    color:
                                        Theme.of(context).colorScheme.primary)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],

                  // Like button
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        IconButton(
                          icon: Icon(
                            widget.post.likes.contains(_currentUserId)
                                ? Icons.favorite
                                : Icons.favorite_border,
                            color: widget.post.likes.contains(_currentUserId)
                                ? Theme.of(context).colorScheme.error
                                : null,
                          ),
                          onPressed: _togglePostLike,
                        ),
                        Builder(builder: (context) {
                          final tokens = context.tokens;
                          return Text('${widget.post.likes.length} likes',
                              style: tokens.bodySmall);
                        }),
                      ],
                    ),
                  ),

                  const Divider(height: 1),

                  // Comments section
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Builder(builder: (context) {
                      final tokens = context.tokens;
                      return Text('Comments (${widget.post.commentCount})',
                          style: tokens.headingSmall.copyWith(fontSize: 18));
                    }),
                  ),

                  StreamBuilder<List<ClubComment>>(
                    stream: _postService.getPostComments(widget.post.id),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.all(20),
                            child: CircularProgressIndicator(),
                          ),
                        );
                      }

                      if (snapshot.hasError) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Text(
                                'Error loading comments: ${snapshot.error}'),
                          ),
                        );
                      }

                      final comments = snapshot.data ?? [];

                      if (comments.isEmpty) {
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.all(20),
                            child: Text(
                                'No comments yet. Be the first to comment!'),
                          ),
                        );
                      }

                      return ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: comments.length,
                        separatorBuilder: (context, index) =>
                            const Divider(height: 1, indent: 72),
                        itemBuilder: (context, index) =>
                            _buildCommentTile(comments[index]),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),

          // Comment input
          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              boxShadow: [
                BoxShadow(
                  color: Theme.of(context)
                      .colorScheme
                      .surfaceContainerHighest
                      .withOpacity(0.3),
                  blurRadius: 4,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 8,
              bottom: MediaQuery.of(context).viewInsets.bottom + 8,
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _commentController,
                    decoration: const InputDecoration(
                      hintText: 'Write a comment...',
                      border: OutlineInputBorder(),
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                    maxLines: null,
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: _isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send),
                  onPressed: _isSubmitting ? null : _submitComment,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPostTypeBadge(PostType type) {
    Color color;
    String label;
    IconData icon;

    switch (type) {
      case PostType.announcement:
        color = Theme.of(context).colorScheme.tertiary;
        label = 'Announcement';
        icon = Icons.campaign;
        break;
      case PostType.event:
        color = Theme.of(context).colorScheme.primary;
        label = 'Event';
        icon = Icons.event;
        break;
      case PostType.poll:
        color = Theme.of(context).colorScheme.secondary;
        label = 'Poll';
        icon = Icons.poll;
        break;
      case PostType.general:
        return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(label,
              style: TextStyle(
                  fontSize: 10, color: color, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildCommentTile(ClubComment comment) {
    return ListTile(
      leading: CircleAvatar(
        radius: 18,
        child: Builder(builder: (context) {
          final tokens = context.tokens;
          return Text(comment.authorName[0].toUpperCase(),
              style: tokens.labelSmall.copyWith(fontSize: 14));
        }),
      ),
      title: Builder(builder: (context) {
        final tokens = context.tokens;
        return Text(comment.authorName,
            style: tokens.bodyLarge
                .copyWith(fontSize: 14, fontWeight: FontWeight.w600));
      }),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 4),
          Builder(builder: (context) {
            final tokens = context.tokens;
            return Text(comment.content, style: tokens.bodyMedium);
          }),
          const SizedBox(height: 4),
          Row(
            children: [
              Builder(builder: (context) {
                final tokens = context.tokens;
                return Text(comment.getRelativeTime(),
                    style: tokens.bodySmall.copyWith(fontSize: 12));
              }),
              const SizedBox(width: 16),
              InkWell(
                onTap: () => _toggleCommentLike(comment),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      comment.likes.contains(_currentUserId)
                          ? Icons.favorite
                          : Icons.favorite_border,
                      size: 16,
                      color: comment.likes.contains(_currentUserId)
                          ? Theme.of(context).colorScheme.error
                          : Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Builder(builder: (context) {
                      final tokens = context.tokens;
                      return Text('${comment.likes.length}',
                          style: tokens.bodySmall.copyWith(fontSize: 12));
                    }),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      trailing: (comment.authorId == _currentUserId || widget.isAdmin)
          ? IconButton(
              icon: const Icon(Icons.delete_outline, size: 20),
              onPressed: () => _deleteComment(comment),
            )
          : null,
    );
  }

  Future<void> _togglePostLike() async {
    try {
      await _postService.toggleLikePost(widget.post.id, _currentUserId);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _toggleCommentLike(ClubComment comment) async {
    try {
      await _postService.toggleLikeComment(comment.id, _currentUserId);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _submitComment() async {
    if (_commentController.text.trim().isEmpty) return;

    setState(() => _isSubmitting = true);

    try {
      await _postService.addComment(
        postId: widget.post.id,
        content: _commentController.text.trim(),
      );
      _commentController.clear();
      FocusScope.of(context).unfocus();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _deleteComment(ClubComment comment) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Comment'),
        content: const Text('Are you sure you want to delete this comment?'),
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
        await _postService.deleteComment(comment.id, widget.post.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Comment deleted')),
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
