import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../widgets/app_back_button.dart';
import 'package:image_picker/image_picker.dart';
import '../models/club_gallery_item.dart';
import '../services/club_gallery_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../widgets/shimmers.dart';
import '../widgets/empty_state.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';

class ClubGalleryScreen extends StatefulWidget {
  final String clubId;
  final String clubName;
  final bool isAdmin;

  const ClubGalleryScreen({
    super.key,
    required this.clubId,
    required this.clubName,
    required this.isAdmin,
  });

  @override
  State<ClubGalleryScreen> createState() => _ClubGalleryScreenState();
}

class _ClubGalleryScreenState extends State<ClubGalleryScreen>
    with SingleTickerProviderStateMixin {
  final ClubGalleryService _galleryService = ClubGalleryService();
  final String _currentUserId = FirebaseAuth.instance.currentUser!.uid;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text('${widget.clubName} Gallery'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.photo_library), text: 'All'),
            Tab(icon: Icon(Icons.image), text: 'Photos'),
            Tab(icon: Icon(Icons.videocam), text: 'Videos'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _GalleryTab(
            clubId: widget.clubId,
            isAdmin: widget.isAdmin,
            filterType: null,
            galleryService: _galleryService,
            currentUserId: _currentUserId,
            tileBuilder: (context, item) => _buildGalleryTile(item),
            onRetry: () => setState(() {}),
          ),
          _GalleryTab(
            clubId: widget.clubId,
            isAdmin: widget.isAdmin,
            filterType: GalleryItemType.image,
            galleryService: _galleryService,
            currentUserId: _currentUserId,
            tileBuilder: (context, item) => _buildGalleryTile(item),
            onRetry: () => setState(() {}),
          ),
          _GalleryTab(
            clubId: widget.clubId,
            isAdmin: widget.isAdmin,
            filterType: GalleryItemType.video,
            galleryService: _galleryService,
            currentUserId: _currentUserId,
            tileBuilder: (context, item) => _buildGalleryTile(item),
            onRetry: () => setState(() {}),
          ),
        ],
      ),
      floatingActionButton: widget.isAdmin // Only show FAB for admins
          ? FloatingActionButton(
              onPressed: _uploadMedia,
              child: const Icon(Icons.add),
            )
          : null,
    );
  }

  Widget _buildGalleryTile(ClubGalleryItem item) {
    return GestureDetector(
      onTap: () => _showFullScreen(item),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: (item.type == GalleryItemType.video &&
                    item.thumbnailUrl == null)
                ? Container(
                    color: Theme.of(context).dividerColor.withOpacity(0.2),
                    child: const Center(
                      child:
                          Icon(Icons.videocam, size: 40, color: Colors.white70),
                    ),
                  )
                : CachedNetworkImage(
                    imageUrl: item.type == GalleryItemType.video &&
                            item.thumbnailUrl != null
                        ? item.thumbnailUrl!
                        : item.url,
                    fit: BoxFit.cover,
                    fadeInDuration: const Duration(milliseconds: 200),
                    placeholder: (c, _) => Container(
                        color: Theme.of(context).dividerColor.withOpacity(0.2)),
                    errorWidget: (c, _, __) => const Icon(Icons.broken_image),
                  ),
          ),
          if (item.type == GalleryItemType.video)
            Center(
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  color: Colors.black54,
                  shape: BoxShape.circle,
                ),
                child:
                    const Icon(Icons.play_arrow, color: Colors.white, size: 24),
              ),
            ),
          Positioned(
            bottom: 4,
            right: 4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.favorite, size: 12, color: Colors.white),
                  const SizedBox(width: 2),
                  Text(
                    '${item.likes.length}',
                    style: const TextStyle(color: Colors.white, fontSize: 10),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showFullScreen(ClubGalleryItem item) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: EdgeInsets.zero,
        child: Stack(
          children: [
            // Full screen image/video
            Center(
              child: item.type == GalleryItemType.image
                  ? InteractiveViewer(
                      child: CachedNetworkImage(imageUrl: item.url),
                    )
                  : _InAppVideoPlayer(url: item.url),
            ),

            // Close button
            Positioned(
              top: 16,
              right: 16,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white, size: 32),
                onPressed: () => Navigator.pop(context),
              ),
            ),

            // Info overlay
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [Colors.black87, Colors.transparent],
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 16,
                          child: Text(item.uploaderName[0].toUpperCase()),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.uploaderName,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold),
                              ),
                              Text(
                                item.getRelativeTime(),
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            item.likes.contains(_currentUserId)
                                ? Icons.favorite
                                : Icons.favorite_border,
                            color: item.likes.contains(_currentUserId)
                                ? Colors.red
                                : Colors.white,
                          ),
                          onPressed: () => _toggleLike(item),
                        ),
                        Text(
                          '${item.likes.length}',
                          style: const TextStyle(color: Colors.white),
                        ),
                        if (item.uploaderId == _currentUserId || widget.isAdmin)
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.white),
                            onPressed: () async {
                              Navigator.pop(context);
                              await _deleteItem(item);
                            },
                          ),
                      ],
                    ),
                    if (item.caption.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        item.caption,
                        style: const TextStyle(color: Colors.white),
                      ),
                    ],
                    if (item.tags.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 4,
                        children: item.tags.map((tag) {
                          return Chip(
                            label:
                                Text(tag, style: const TextStyle(fontSize: 12)),
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                            padding: EdgeInsets.zero,
                            labelPadding:
                                const EdgeInsets.symmetric(horizontal: 8),
                          );
                        }).toList(),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _toggleLike(ClubGalleryItem item) async {
    try {
      await _galleryService.toggleLikeGalleryItem(item.id, _currentUserId);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _deleteItem(ClubGalleryItem item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Media'),
        content: const Text('Are you sure you want to delete this item?'),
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
        await _galleryService.deleteGalleryItem(item.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Media deleted')),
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

  Future<void> _uploadMedia() async {
    // Check if user is admin
    if (!widget.isAdmin) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Only admins can upload media')),
      );
      return;
    }

    final type = await showDialog<GalleryItemType>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Upload Media'),
        content: const Text('What would you like to upload?'),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.pop(context, GalleryItemType.image),
            icon: const Icon(Icons.image),
            label: const Text('Photo'),
          ),
          TextButton.icon(
            onPressed: () => Navigator.pop(context, GalleryItemType.video),
            icon: const Icon(Icons.videocam),
            label: const Text('Video'),
          ),
        ],
      ),
    );

    if (type == null) return;

    if (type == GalleryItemType.image) {
      await _uploadImage();
    } else if (type == GalleryItemType.video) {
      await _uploadVideo();
    }
  }

  Future<void> _uploadVideo() async {
    final ImagePicker picker = ImagePicker();
    final XFile? video = await picker.pickVideo(source: ImageSource.gallery);

    if (video == null) return;

    // Validate video file size (max 50MB)
    const maxVideoSizeMB = 50;
    const maxVideoSizeBytes = maxVideoSizeMB * 1024 * 1024;

    final videoFile = File(video.path);
    final fileSize = await videoFile.length();

    if (fileSize > maxVideoSizeBytes) {
      final sizeMB = (fileSize / (1024 * 1024)).toStringAsFixed(1);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Video size ($sizeMB MB) exceeds $maxVideoSizeMB MB limit. Please compress or choose a smaller video.'),
          duration: const Duration(seconds: 4),
        ),
      );
      return;
    }

    // Ask user if they want to add a thumbnail
    final addThumbnail = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Video Thumbnail'),
        content: const Text(
            'Would you like to add a custom thumbnail for the video?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Skip'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Add Thumbnail'),
          ),
        ],
      ),
    );

    File? thumbnailFile;
    if (addThumbnail == true) {
      final XFile? thumbnail =
          await picker.pickImage(source: ImageSource.gallery);
      if (thumbnail != null) {
        thumbnailFile = File(thumbnail.path);
      }
    }

    // Show caption dialog
    final captionController = TextEditingController();
    final tagsController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Upload Video'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: captionController,
              decoration: const InputDecoration(
                labelText: 'Caption (optional)',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: tagsController,
              decoration: const InputDecoration(
                labelText: 'Tags (comma-separated)',
                border: OutlineInputBorder(),
                hintText: 'e.g., event, sports, meeting',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Upload'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    // Show loading
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AlertDialog(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Uploading video...'),
            SizedBox(height: 8),
            Text('This may take a while', style: TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );

    try {
      final tags = tagsController.text
          .split(',')
          .map((tag) => tag.trim())
          .where((tag) => tag.isNotEmpty)
          .toList();

      await _galleryService.uploadGalleryItem(
        clubId: widget.clubId,
        file: videoFile,
        type: GalleryItemType.video,
        caption: captionController.text.trim().isEmpty
            ? null
            : captionController.text.trim(),
        tags: tags,
        thumbnail: thumbnailFile,
      );

      if (!mounted) return;
      Navigator.pop(context); // Close loading dialog

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Video uploaded successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context); // Close loading dialog
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error uploading video: $e')),
      );
    }
  }

  Future<void> _uploadImage() async {
    final ImagePicker picker = ImagePicker();
    final List<XFile> images = await picker.pickMultiImage();

    if (images.isEmpty) return;

    // Validate file sizes (max 10MB per image)
    const maxImageSizeMB = 10;
    const maxImageSizeBytes = maxImageSizeMB * 1024 * 1024;
    final validImages = <XFile>[];
    final oversizedFiles = <String>[];

    for (final xFile in images.take(5)) {
      final file = File(xFile.path);
      final fileSize = await file.length();

      if (fileSize > maxImageSizeBytes) {
        final sizeMB = (fileSize / (1024 * 1024)).toStringAsFixed(1);
        oversizedFiles.add('${xFile.name} ($sizeMB MB)');
      } else {
        validImages.add(xFile);
      }
    }

    if (validImages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'All selected images exceed $maxImageSizeMB MB limit. Please compress or choose smaller images.'),
          duration: Duration(seconds: 4),
        ),
      );
      return;
    }

    if (oversizedFiles.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              '${oversizedFiles.length} image(s) skipped (over $maxImageSizeMB MB). Uploading ${validImages.length} valid image(s).'),
          duration: const Duration(seconds: 4),
        ),
      );
    } else if (images.length > 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text(
                'Maximum 5 images allowed per upload. First 5 images selected.')),
      );
    }

    // Show caption dialog
    final captionController = TextEditingController();
    final tagsController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
            'Upload ${validImages.length} Image${validImages.length == 1 ? '' : 's'}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: captionController,
              decoration: const InputDecoration(
                labelText: 'Caption (optional)',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: tagsController,
              decoration: const InputDecoration(
                labelText: 'Tags (comma-separated)',
                border: OutlineInputBorder(),
                hintText: 'e.g., event, sports, meeting',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Upload'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    // Show loading
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(
                'Uploading ${validImages.length} image${validImages.length == 1 ? '' : 's'}...'),
          ],
        ),
      ),
    );

    try {
      final tags = tagsController.text
          .split(',')
          .map((tag) => tag.trim())
          .where((tag) => tag.isNotEmpty)
          .toList();

      // Upload all images
      int successCount = 0;
      for (final image in validImages) {
        try {
          await _galleryService.uploadGalleryItem(
            clubId: widget.clubId,
            file: File(image.path),
            type: GalleryItemType.image,
            caption: captionController.text.trim().isEmpty
                ? null
                : captionController.text.trim(),
            tags: tags,
          );
          successCount++;
        } catch (e) {
          // Continue with next image even if one fails
          print('Failed to upload image: $e');
        }
      }

      if (!mounted) return;
      Navigator.pop(context); // Close loading dialog

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Successfully uploaded $successCount of ${validImages.length} image${validImages.length == 1 ? '' : 's'}'),
          backgroundColor:
              successCount == validImages.length ? Colors.green : Colors.orange,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context); // Close loading dialog
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error uploading images: $e')),
      );
    }
  }
}

class _InAppVideoPlayer extends StatefulWidget {
  final String url;
  const _InAppVideoPlayer({required this.url});

  @override
  State<_InAppVideoPlayer> createState() => _InAppVideoPlayerState();
}

class _InAppVideoPlayerState extends State<_InAppVideoPlayer> {
  late final VideoPlayerController _controller;
  bool _initialized = false;
  bool _initError = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.url))
      ..addListener(() {
        if (mounted) setState(() {});
      })
      ..setLooping(true);
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      await _controller.initialize();
      await _controller.play();
      if (mounted) setState(() => _initialized = true);
    } catch (e) {
      if (mounted) setState(() => _initError = true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _format(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    final s = d.inSeconds.remainder(60);
    return h > 0 ? '${two(h)}:${two(m)}:${two(s)}' : '${two(m)}:${two(s)}';
  }

  @override
  Widget build(BuildContext context) {
    if (_initError) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, color: Colors.white70, size: 48),
          const SizedBox(height: 12),
          const Text('Could not load video',
              style: TextStyle(color: Colors.white70)),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: () async {
              final uri = Uri.parse(widget.url);
              try {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              } catch (_) {}
            },
            icon: const Icon(Icons.open_in_new),
            label: const Text('Open externally'),
          )
        ],
      );
    }

    if (!_initialized) {
      return const SizedBox(
        height: 200,
        child: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    final pos = _controller.value.position;
    final dur = _controller.value.duration;
    final aspect = _controller.value.aspectRatio == 0
        ? 16 / 9
        : _controller.value.aspectRatio;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AspectRatio(
          aspectRatio: aspect,
          child: Stack(
            alignment: Alignment.center,
            children: [
              VideoPlayer(_controller),
              GestureDetector(
                onTap: () {
                  if (_controller.value.isPlaying) {
                    _controller.pause();
                  } else {
                    _controller.play();
                  }
                },
                child: Container(
                  color: Colors.transparent,
                  child: Icon(
                    _controller.value.isPlaying
                        ? Icons.pause_circle
                        : Icons.play_circle,
                    size: 64,
                    color: Colors.white70,
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Text(_format(pos),
                  style: const TextStyle(color: Colors.white70, fontSize: 12)),
              Expanded(
                child: Slider(
                  value: dur.inMilliseconds == 0
                      ? 0
                      : pos.inMilliseconds
                          .clamp(0, dur.inMilliseconds)
                          .toDouble(),
                  max: dur.inMilliseconds.toDouble().clamp(1, double.infinity),
                  onChanged: (v) {
                    _controller.seekTo(Duration(milliseconds: v.toInt()));
                  },
                ),
              ),
              Text(_format(dur),
                  style: const TextStyle(color: Colors.white70, fontSize: 12)),
              IconButton(
                icon: const Icon(Icons.open_in_new, color: Colors.white70),
                tooltip: 'Open externally',
                onPressed: () async {
                  final uri = Uri.parse(widget.url);
                  try {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  } catch (_) {}
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GalleryTab extends StatefulWidget {
  final String clubId;
  final bool isAdmin;
  final GalleryItemType? filterType;
  final ClubGalleryService galleryService;
  final String currentUserId;
  final Widget Function(BuildContext, ClubGalleryItem) tileBuilder;
  final VoidCallback onRetry;

  const _GalleryTab({
    required this.clubId,
    required this.isAdmin,
    required this.filterType,
    required this.galleryService,
    required this.currentUserId,
    required this.tileBuilder,
    required this.onRetry,
  });

  @override
  State<_GalleryTab> createState() => _GalleryTabState();
}

class _GalleryTabState extends State<_GalleryTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final stream = widget.filterType == null
        ? widget.galleryService.getClubGallery(widget.clubId)
        : widget.galleryService
            .getClubGalleryByType(widget.clubId, widget.filterType!);

    return StreamBuilder<List<ClubGalleryItem>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const GalleryShimmerGrid();
        }
        if (snapshot.hasError) {
          return EmptyState(
            icon: Icons.wifi_off,
            title: 'Can\'t load gallery',
            subtitle: 'Check your connection and try again',
            action: OutlinedButton.icon(
              onPressed: widget.onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          );
        }
        final items = snapshot.data ?? [];
        if (items.isEmpty) {
          return EmptyState(
            icon: widget.filterType == GalleryItemType.video
                ? Icons.videocam_off
                : Icons.photo_library_outlined,
            title: widget.filterType == GalleryItemType.video
                ? 'No videos yet'
                : widget.filterType == GalleryItemType.image
                    ? 'No photos yet'
                    : 'No media yet',
            subtitle: widget.isAdmin ? 'Tap the + button to upload' : null,
          );
        }
        return GridView.builder(
          padding: const EdgeInsets.all(8),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
          ),
          itemCount: items.length,
          itemBuilder: (context, index) =>
              widget.tileBuilder(context, items[index]),
        );
      },
    );
  }
}
