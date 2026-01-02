import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../models/club_post.dart';
import '../services/club_post_service.dart';
import 'create_edit_event_screen.dart';
import '../theme/app_theme.dart';

class CreatePostScreen extends StatefulWidget {
  final String clubId;
  final String clubName;
  final String? eventId;

  const CreatePostScreen({
    super.key,
    required this.clubId,
    required this.clubName,
    this.eventId,
  });

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final TextEditingController _contentController = TextEditingController();
  final TextEditingController _pollOption1Controller = TextEditingController();
  final TextEditingController _pollOption2Controller = TextEditingController();
  final TextEditingController _pollOption3Controller = TextEditingController();
  final TextEditingController _pollOption4Controller = TextEditingController();
  final ClubPostService _postService = ClubPostService();
  final ImagePicker _picker = ImagePicker();

  PostType _selectedType = PostType.general;
  final List<File> _images = [];
  bool _isLoading = false;

  @override
  void dispose() {
    _contentController.dispose();
    _pollOption1Controller.dispose();
    _pollOption2Controller.dispose();
    _pollOption3Controller.dispose();
    _pollOption4Controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Builder(builder: (context) {
          final tokens = context.tokens;
          return Text('Create Post',
              style: tokens.headingXL.copyWith(fontWeight: FontWeight.w300));
        }),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Club info
            Builder(builder: (context) {
              final tokens = context.tokens;
              return Text('Posting to: ${widget.clubName}',
                  style:
                      tokens.bodyLarge.copyWith(fontWeight: FontWeight.w600));
            }),
            const SizedBox(height: 20),

            // Post type selector
            Builder(builder: (context) {
              final tokens = context.tokens;
              return Text('Post Type:',
                  style:
                      tokens.bodyLarge.copyWith(fontWeight: FontWeight.w600));
            }),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: PostType.values.map((type) {
                final isSelected = _selectedType == type;
                final theme = Theme.of(context);
                return ChoiceChip(
                  label: Builder(builder: (context) {
                    final tokens = context.tokens;
                    return Text(
                      _getPostTypeLabel(type),
                      style: tokens.labelSmall.copyWith(
                        color: isSelected
                            ? theme.colorScheme.onPrimary
                            : theme.colorScheme.onSurface,
                      ),
                    );
                  }),
                  avatar: Icon(
                    _getPostTypeIcon(type),
                    size: 18,
                    color: isSelected
                        ? theme.colorScheme.onPrimary
                        : theme.colorScheme.onSurface,
                  ),
                  selected: isSelected,
                  selectedColor: theme.colorScheme.primary,
                  backgroundColor: theme.colorScheme.surfaceContainerHighest,
                  onSelected: (selected) {
                    if (selected) {
                      if (type == PostType.event) {
                        // Navigate to event creation screen
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const CreateEditEventScreen(),
                          ),
                        ).then((_) {
                          // When returning from event screen, go back to feed
                          Navigator.pop(context);
                        });
                      } else {
                        setState(() => _selectedType = type);
                      }
                    }
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 24),

            // Dynamic content based on post type
            _buildPostTypeContent(),

            const SizedBox(height: 24),

            // Submit button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _createPost,
                style: ElevatedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : Builder(builder: (context) {
                        final tokens = context.tokens;
                        final theme = Theme.of(context);
                        return Text(
                          'Post',
                          style: tokens.labelLarge.copyWith(
                            color: theme.colorScheme.onPrimary,
                          ),
                        );
                      }),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPostTypeContent() {
    switch (_selectedType) {
      case PostType.announcement:
        return _buildAnnouncementContent();
      case PostType.general:
        return _buildGeneralContent();
      case PostType.poll:
        return _buildPollContent();
      case PostType.event:
        return const SizedBox.shrink(); // Should not reach here
    }
  }

  Widget _buildGeneralContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _contentController,
          maxLines: 8,
          decoration: const InputDecoration(
            hintText: 'What\'s on your mind?',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 16),

        // Images preview
        if (_images.isNotEmpty) ...[
          Builder(builder: (context) {
            final tokens = context.tokens;
            return Text('Images:',
                style: tokens.bodyLarge.copyWith(fontWeight: FontWeight.w600));
          }),
          const SizedBox(height: 8),
          SizedBox(
            height: 120,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _images.length,
              itemBuilder: (context, index) {
                return Stack(
                  children: [
                    Container(
                      margin: const EdgeInsets.only(right: 8),
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        image: DecorationImage(
                          image: FileImage(_images[index]),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    Positioned(
                      top: 4,
                      right: 12,
                      child: IconButton(
                        icon: const Icon(Icons.cancel, color: Colors.red),
                        onPressed: () {
                          setState(() => _images.removeAt(index));
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Add images button
        OutlinedButton.icon(
          onPressed: _images.length >= 5 ? null : _pickImages,
          icon: const Icon(Icons.add_photo_alternate),
          label: Builder(builder: (context) {
            final tokens = context.tokens;
            return Text(
              _images.length >= 5
                  ? 'Max 5 images reached'
                  : 'Add Images (${_images.length}/5)',
              style: tokens.labelLarge,
            );
          }),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          ),
        ),

        if (widget.eventId != null) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(Icons.event, color: Colors.blue),
                const SizedBox(width: 8),
                Expanded(
                  child: Builder(builder: (context) {
                    final tokens = context.tokens;
                    return Text('This post will be linked to the event',
                        style: tokens.labelSmall.copyWith(color: Colors.blue));
                  }),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildAnnouncementContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.orange.shade50,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.orange.shade200),
          ),
          child: const Row(
            children: [
              Icon(Icons.campaign, color: Colors.orange),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'This announcement will notify all club members',
                  style: TextStyle(
                      color: Colors.orange, fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _contentController,
          maxLines: 8,
          decoration: const InputDecoration(
            hintText: 'Write your announcement here...',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 16),

        // Images preview
        if (_images.isNotEmpty) ...[
          Builder(builder: (context) {
            final tokens = context.tokens;
            return Text('Images:',
                style: tokens.bodyLarge.copyWith(fontWeight: FontWeight.w600));
          }),
          const SizedBox(height: 8),
          SizedBox(
            height: 120,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _images.length,
              itemBuilder: (context, index) {
                return Stack(
                  children: [
                    Container(
                      margin: const EdgeInsets.only(right: 8),
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        image: DecorationImage(
                          image: FileImage(_images[index]),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    Positioned(
                      top: 4,
                      right: 12,
                      child: IconButton(
                        icon: const Icon(Icons.cancel, color: Colors.red),
                        onPressed: () {
                          setState(() => _images.removeAt(index));
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Add images button
        OutlinedButton.icon(
          onPressed: _images.length >= 5 ? null : _pickImages,
          icon: const Icon(Icons.add_photo_alternate),
          label: Builder(builder: (context) {
            final tokens = context.tokens;
            return Text(
              _images.length >= 5
                  ? 'Max 5 images reached'
                  : 'Add Images (${_images.length}/5)',
              style: tokens.labelLarge,
            );
          }),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          ),
        ),
      ],
    );
  }

  Widget _buildPollContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _contentController,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Ask a question...',
            border: OutlineInputBorder(),
            labelText: 'Poll Question',
          ),
        ),
        const SizedBox(height: 16),
        Builder(builder: (context) {
          final tokens = context.tokens;
          return Text('Poll Options:',
              style: tokens.bodyLarge.copyWith(fontWeight: FontWeight.w600));
        }),
        const SizedBox(height: 8),
        TextField(
          controller: _pollOption1Controller,
          decoration: const InputDecoration(
            hintText: 'Option 1',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.radio_button_unchecked),
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _pollOption2Controller,
          decoration: const InputDecoration(
            hintText: 'Option 2',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.radio_button_unchecked),
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _pollOption3Controller,
          decoration: const InputDecoration(
            hintText: 'Option 3 (Optional)',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.radio_button_unchecked),
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _pollOption4Controller,
          decoration: const InputDecoration(
            hintText: 'Option 4 (Optional)',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.radio_button_unchecked),
          ),
        ),
      ],
    );
  }

  String _getPostTypeLabel(PostType type) {
    switch (type) {
      case PostType.announcement:
        return 'Announcement';
      case PostType.general:
        return 'General';
      case PostType.event:
        return 'Event';
      case PostType.poll:
        return 'Poll';
    }
  }

  IconData _getPostTypeIcon(PostType type) {
    switch (type) {
      case PostType.announcement:
        return Icons.campaign;
      case PostType.general:
        return Icons.article;
      case PostType.event:
        return Icons.event;
      case PostType.poll:
        return Icons.poll;
    }
  }

  Future<void> _pickImages() async {
    // Check if already at max limit
    if (_images.length >= 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Maximum 5 images allowed per post')),
      );
      return;
    }

    final List<XFile> images = await _picker.pickMultiImage();
    if (images.isNotEmpty) {
      final remainingSlots = 5 - _images.length;
      final imagesToAdd = <File>[];
      final oversizedFiles = <String>[];

      // Validate file sizes (max 10MB per image)
      const maxImageSizeMB = 10;
      const maxImageSizeBytes = maxImageSizeMB * 1024 * 1024;

      for (final xFile in images.take(remainingSlots)) {
        final file = File(xFile.path);
        final fileSize = await file.length();

        if (fileSize > maxImageSizeBytes) {
          final sizeMB = (fileSize / (1024 * 1024)).toStringAsFixed(1);
          oversizedFiles.add('${xFile.name} ($sizeMB MB)');
        } else {
          imagesToAdd.add(file);
        }
      }

      setState(() {
        _images.addAll(imagesToAdd);
      });

      // Show appropriate messages
      if (oversizedFiles.isNotEmpty && imagesToAdd.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'All selected images exceed $maxImageSizeMB MB limit. Please compress or choose smaller images.'),
            duration: Duration(seconds: 4),
          ),
        );
      } else if (oversizedFiles.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                '${oversizedFiles.length} image(s) skipped (over $maxImageSizeMB MB): ${oversizedFiles.join(', ')}'),
            duration: const Duration(seconds: 4),
          ),
        );
      } else if (images.length > remainingSlots) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Only $remainingSlots image${remainingSlots == 1 ? '' : 's'} added. Maximum 5 images per post.'),
          ),
        );
      }
    }
  }

  Future<void> _createPost() async {
    if (_contentController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter some content')),
      );
      return;
    }

    // Validate poll options if post type is poll
    if (_selectedType == PostType.poll) {
      if (_pollOption1Controller.text.trim().isEmpty ||
          _pollOption2Controller.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Please provide at least 2 poll options')),
        );
        return;
      }
    }

    setState(() => _isLoading = true);

    try {
      // Upload images if any
      final List<String> imageUrls = [];
      if (_images.isNotEmpty) {
        for (var image in _images) {
          final fileName =
              '${DateTime.now().millisecondsSinceEpoch}_${image.path.split('/').last}';
          final ref = FirebaseStorage.instance
              .ref()
              .child('clubs/${widget.clubId}/posts/$fileName');
          await ref.putFile(image);
          final url = await ref.getDownloadURL();
          imageUrls.add(url);
        }
      }

      // Create post
      await _postService.createPost(
        clubId: widget.clubId,
        content: _contentController.text.trim(),
        type: _selectedType,
        imageUrls: imageUrls,
        eventId: widget.eventId,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Post created successfully!')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error creating post: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
}
