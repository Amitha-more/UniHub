import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/club.dart';
import '../services/club_service.dart';
import '../models/user_model.dart'; // For UserModel
import '../theme/app_theme.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'club_create_edit_screen.dart'; // For navigation
import '../widgets/app_back_button.dart';
import 'club_feed_screen.dart';
import 'club_gallery_screen.dart';
import '../widgets/shimmer_loading.dart';

const Color orangeRed = Color(0xFFFF4500);

class ClubDetailsScreen extends StatefulWidget {
  final String clubId; // Pass clubId for fresh data
  const ClubDetailsScreen({super.key, required this.clubId});

  @override
  State<ClubDetailsScreen> createState() => _ClubDetailsScreenState();
}

class _ClubDetailsScreenState extends State<ClubDetailsScreen> {
  Club? _club;
  final String? _currentUserId = FirebaseAuth.instance.currentUser?.uid;
  bool _isGlobalAdmin = false;
  bool _isAdminLoaded = false; // Prevents UI flicker before admin flag resolves
  bool _isLoading = true;
  String? _error;
  final ClubService _clubService = ClubService();
  StreamSubscription<Club?>? _clubSubscription;

  @override
  void initState() {
    super.initState();
    _listenToClubUpdates();
    _loadGlobalAdminFlag();
  }

  @override
  void dispose() {
    _clubSubscription?.cancel();
    super.dispose();
  }

  void _listenToClubUpdates() {
    if (widget.clubId.isEmpty) {
      setState(() {
        _error = "Club ID is invalid.";
        _isLoading = false;
      });
      return;
    }
    _isLoading = true; // Set loading true when starting to listen
    _clubSubscription?.cancel();
    _clubSubscription = _clubService.getClubStreamById(widget.clubId).listen(
      (updatedClub) {
        if (!mounted) return;
        setState(() {
          _club = updatedClub;
          _isLoading = false; // Data received or club doesn't exist
          _error = updatedClub == null && widget.clubId.isNotEmpty
              ? "Club not found."
              : null;
        });
      },
      onError: (error) {
        if (!mounted) return;
        setState(() {
          _error = "Error: ${error.toString()}";
          _isLoading = false;
        });
      },
    );
  }

  // Getters based on global admin flag
  bool get _isUserAdmin => _currentUserId != null && _isGlobalAdmin;
  bool get _isUserMember =>
      _currentUserId != null &&
      _club != null &&
      _club!.members.contains(_currentUserId);
  bool get _hasUserRequested =>
      _currentUserId != null &&
      _club != null &&
      _club!.joinRequests.contains(_currentUserId);

  Future<void> _loadGlobalAdminFlag() async {
    if (_currentUserId == null) {
      // No user; mark as loaded so UI can proceed without gating
      if (mounted) setState(() => _isAdminLoaded = true);
      return;
    }
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(_currentUserId)
          .get();
      if (mounted) {
        if (doc.exists) {
          final isAdmin = (doc.data()?['isGlobalAdmin'] ?? false) as bool;
          _isGlobalAdmin = isAdmin;
        }
        _isAdminLoaded = true;
        setState(() {});
      }
    } catch (e) {
      // Even on error, consider it loaded to avoid blocking UI indefinitely
      if (mounted) setState(() => _isAdminLoaded = true);
    }
  }

  Future<void> _performClubAction(Future<void> Function() action) async {
    if (_club == null || _currentUserId == null) {
      setState(() =>
          _error = "Cannot perform action: Data missing or not logged in.");
      return;
    }
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      await action();
      // Data will refresh via the stream, so no explicit setState for _club here
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      //isLoading will be set to false by stream update
      //However, if stream doesn't update quickly or action fails before stream,
      // it might be good to ensure isLoading is false if no stream update comes.
      // For simplicity now, relying on stream.
      if (mounted && _error != null) setState(() => _isLoading = false);
    }
  }

  void _requestToJoin() => _performClubAction(
      () => _clubService.requestToJoinClub(_club!.id, _currentUserId!));
  void _leaveClub() => _performClubAction(
      () => _clubService.leaveClub(_club!.id, _currentUserId!));
  void _approveRequest(String uid) =>
      _performClubAction(() => _clubService.approveJoinRequest(_club!.id, uid));
  void _rejectRequest(String uid) =>
      _performClubAction(() => _clubService.rejectJoinRequest(_club!.id, uid));
  void _cancelJoinRequest() => _performClubAction(() => _clubService
      .rejectJoinRequest(_club!.id, _currentUserId!)); // Reject uses same logic
  void _removeMember(String uid) => _performClubAction(
      () => _clubService.removeMemberFromClub(_club!.id, uid));

  Future<void> _deleteClub() async {
    if (_club == null || !_isUserAdmin) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Club?'),
        content: Text(
            'Are you sure you want to permanently delete "${_club!.name}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text('Delete',
                  style:
                      TextStyle(color: Theme.of(context).colorScheme.error))),
        ],
      ),
    );
    if (confirm == true) {
      _performClubAction(() async {
        await _clubService.deleteClub(_club!.id);
        if (mounted) {
          Navigator.of(context).pop(); // Pop after successful deletion
        }
      });
    }
  }

  void _navigateToEditClub() {
    if (_club != null && _isUserAdmin) {
      Navigator.of(context).push(
        MaterialPageRoute(
            builder: (context) => ClubCreateEditScreen(club: _club)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _club == null) {
      // Initial full screen load
      return Scaffold(
        appBar: AppBar(),
        body: ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: 8,
          itemBuilder: (_, __) => const ShimmerListItem(),
        ),
      );
    }
    if (_error != null && _club == null) {
      // Critical error, club not found
      return Scaffold(
        appBar: AppBar(title: const Text("Error")),
        body: Center(
            child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text(_error!,
              style: TextStyle(
                  color: Theme.of(context).colorScheme.error, fontSize: 16),
              textAlign: TextAlign.center),
        )),
      );
    }
    if (_club == null) {
      // Should not happen if error handling is correct, but as a fallback
      return Scaffold(
          appBar: AppBar(),
          body: const Center(child: Text("Club data not available.")));
    }

    // Main content build using _club!
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Builder(builder: (context) {
          final tokens = context.tokens;
          return Text(_club!.name,
              style: tokens.headingMedium.copyWith(fontSize: 24));
        }),
        actions: [
          if (_isUserAdmin)
            IconButton(
                icon: const Icon(Icons.edit_note),
                onPressed: _navigateToEditClub,
                tooltip: 'Edit Club'),
          if (_isUserAdmin)
            IconButton(
                icon: Icon(Icons.delete_forever,
                    color: Theme.of(context).colorScheme.error),
                onPressed: _isLoading ? null : _deleteClub,
                tooltip: 'Delete Club'),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          _listenToClubUpdates();
        },
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Hero(
                tag: 'clubLogo_${_club!.id}',
                child: (_club!.logoUrl != null && _club!.logoUrl!.isNotEmpty)
                    ? Container(
                        width: double.infinity,
                        constraints: const BoxConstraints(
                            maxHeight: 300, minHeight: 180),
                        child: CachedNetworkImage(
                          imageUrl: _club!.logoUrl!,
                          fit: BoxFit.contain,
                          placeholder: (context, url) => Container(
                            height: 200,
                            color: Theme.of(context).cardColor,
                            child: const ShimmerLoading(
                                width: double.infinity,
                                height: double.infinity,
                                borderRadius: BorderRadius.zero),
                          ),
                          errorWidget: (context, url, error) => Container(
                            height: 200,
                            color: Theme.of(context).cardColor,
                            child: Center(
                              child: Icon(Icons.group,
                                  size: 80, color: Theme.of(context).hintColor),
                            ),
                          ),
                        ),
                      )
                    : Container(
                        height: 200,
                        width: double.infinity,
                        color: Theme.of(context).cardColor,
                        child: Center(
                            child: Icon(Icons.group,
                                size: 80, color: Theme.of(context).hintColor)),
                      ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Builder(builder: (context) {
                      final tokens = context.tokens;
                      return Center(
                          child: Text(_club!.name,
                              style:
                                  tokens.headingMedium.copyWith(fontSize: 22)));
                    }),
                    Builder(builder: (context) {
                      final tokens = context.tokens;
                      return Center(
                          child: Text(_club!.category,
                              style: tokens.bodySmall.copyWith(
                                  fontSize: 14,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant)));
                    }),
                    const SizedBox(height: 16),
                    Builder(builder: (context) {
                      final tokens = context.tokens;
                      return Text(_club!.description,
                          style: tokens.bodyLarge.copyWith(height: 1.4));
                    }),
                    const SizedBox(height: 16),
                    Row(children: [
                      Icon(Icons.people_alt_outlined,
                          color:
                              Theme.of(context).colorScheme.onSurfaceVariant),
                      const SizedBox(width: 8),
                      Builder(builder: (context) {
                        final tokens = context.tokens;
                        return Text('Members: ${_club!.members.length}',
                            style: tokens.bodyMedium.copyWith(fontSize: 14));
                      }),
                    ]),
                    const SizedBox(height: 24),
                    if (_isUserMember || (_isAdminLoaded && _isUserAdmin)) ...[
                      Builder(builder: (context) {
                        final tokens = context.tokens;
                        return Text('Club Features',
                            style: tokens.headingSmall.copyWith(fontSize: 18));
                      }),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => ClubFeedScreen(
                                      clubId: _club!.id,
                                      clubName: _club!.name,
                                      isAdmin: _isUserAdmin,
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.feed),
                              label: const Text('Feed'),
                              style: OutlinedButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                foregroundColor:
                                    Theme.of(context).colorScheme.onSurface,
                                side: BorderSide(
                                    color:
                                        Theme.of(context).colorScheme.outline,
                                    width: 1.2),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => ClubGalleryScreen(
                                      clubId: _club!.id,
                                      clubName: _club!.name,
                                      isAdmin: _isUserAdmin,
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.photo_library),
                              label: const Text('Gallery'),
                              style: OutlinedButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                foregroundColor:
                                    Theme.of(context).colorScheme.onSurface,
                                side: BorderSide(
                                    color:
                                        Theme.of(context).colorScheme.outline,
                                    width: 1.2),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12)),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                    ],
                    if (_isLoading && _club != null)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8.0),
                        child: Center(
                            child: ShimmerLoading(
                                width: 20,
                                height: 20,
                                borderRadius:
                                    BorderRadius.all(Radius.circular(10)))),
                      ),
                    if (_error != null && _club != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12, top: 5),
                        child: Text(_error!,
                            style: TextStyle(
                                color: Theme.of(context).colorScheme.error),
                            textAlign: TextAlign.center),
                      ),
                    if (_currentUserId != null && _isAdminLoaded) ...[
                      if (!_isUserAdmin && !_isUserMember && !_hasUserRequested)
                        _buildFullWidthButton(
                            icon: Icons.person_add_alt_1,
                            text: 'Request to Join',
                            onPressed: _requestToJoin),
                      if (_hasUserRequested)
                        Column(children: [
                          Builder(builder: (context) {
                            final tokens = context.tokens;
                            return Text(
                                'Join request sent. Waiting for approval.',
                                style: tokens.bodyMedium.copyWith(
                                    color: Theme.of(context).primaryColor));
                          }),
                          const SizedBox(height: 8),
                          _buildFullWidthButton(
                              icon: Icons.cancel_outlined,
                              text: 'Cancel Join Request',
                              onPressed: _cancelJoinRequest,
                              color: Theme.of(context).colorScheme.tertiary),
                        ]),
                      if (_isUserMember && !_isUserAdmin)
                        _buildFullWidthButton(
                            icon: Icons.exit_to_app,
                            text: 'Leave Club',
                            onPressed: _leaveClub,
                            color: Theme.of(context).colorScheme.error),
                    ],
                    if (_currentUserId == null)
                      Builder(builder: (context) {
                        final tokens = context.tokens;
                        return Center(
                            child: Padding(
                                padding: const EdgeInsets.all(8.0),
                                child: Text('Login to interact with this club.',
                                    style: tokens.bodySmall.copyWith(
                                        fontStyle: FontStyle.italic))));
                      }),
                  ],
                ),
              ),
            ),
            if (_isUserAdmin) ...[
              const SliverToBoxAdapter(
                  child: Divider(height: 32, thickness: 1)),
              SliverToBoxAdapter(
                  child: _buildSectionTitle(
                      'Pending Join Requests (${_club!.joinRequests.length})')),
              if (_club!.joinRequests.isEmpty)
                const SliverToBoxAdapter(
                    child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 20),
                        child: Text('No pending requests.'))),
              if (_club!.joinRequests.isNotEmpty)
                _buildUsersSliverList(_club!.joinRequests, isRequest: true),
              const SliverToBoxAdapter(
                  child: Divider(height: 32, thickness: 1)),
              SliverToBoxAdapter(
                  child: _buildSectionTitle(
                      'Club Members (${_club!.members.length})')),
              if (_club!.members.isEmpty)
                const SliverToBoxAdapter(
                    child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 20),
                        child: Text('No members yet.'))),
              if (_club!.members.isNotEmpty)
                _buildUsersSliverList(_club!.members, isRequest: false),
            ],
            if (!_isUserAdmin && _club!.members.isNotEmpty) ...[
              const SliverToBoxAdapter(
                  child: Divider(height: 32, thickness: 1)),
              SliverToBoxAdapter(
                  child: _buildSectionTitle(
                      'Club Members (${_club!.members.length})')),
              _buildUsersSliverList(_club!.members,
                  isRequest: false, publicView: true),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFullWidthButton(
      {required IconData icon,
      required String text,
      required VoidCallback onPressed,
      Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: ElevatedButton.icon(
        icon: Icon(icon),
        label: Text(text),
        onPressed: _isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          minimumSize: const Size(double.infinity, 45),
          textStyle: const TextStyle(fontSize: 16),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    final tokens = context.tokens;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Text(title, style: tokens.headingSmall.copyWith(fontSize: 18)),
    );
  }

  Widget _buildUsersSliverList(List<String> uids,
      {required bool isRequest, bool publicView = false}) {
    return SliverToBoxAdapter(
      child: FutureBuilder<Map<String, UserModel?>>(
        future: _clubService.fetchUsersByIds(uids),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Column(
              children: uids.map((uid) => const ShimmerListItem()).toList(),
            );
          }
          if (snapshot.hasError) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Text('Error loading users',
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
            );
          }
          final data = snapshot.data ?? {};
          return Column(
            children: uids.map((uid) {
              final user = data[uid];
              return Card(
                margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 20),
                child: ListTile(
                  leading: CircleAvatar(
                    child: Text(
                      (user?.name.isNotEmpty == true ? user!.name[0] : '?')
                          .toUpperCase(),
                    ),
                  ),
                  title: Builder(builder: (context) {
                    final tokens = context.tokens;
                    return Text(
                        user?.name.isNotEmpty == true
                            ? user!.name
                            : 'Unknown User',
                        style: tokens.bodyLarge);
                  }),
                  subtitle: Builder(builder: (context) {
                    final tokens = context.tokens;
                    return Text(
                        user?.branch.isNotEmpty == true
                            ? user!.branch
                            : 'No branch info',
                        style: tokens.bodySmall);
                  }),
                  trailing: (_isUserAdmin && !publicView)
                      ? Row(
                          mainAxisSize: MainAxisSize.min,
                          children: isRequest
                              ? [
                                  IconButton(
                                    icon: const Icon(Icons.check_circle_outline,
                                        color: Colors.green),
                                    tooltip: 'Approve Request',
                                    onPressed: _isLoading
                                        ? null
                                        : () => _approveRequest(uid),
                                  ),
                                  IconButton(
                                    icon: Icon(Icons.cancel_outlined,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .error),
                                    tooltip: 'Reject Request',
                                    onPressed: _isLoading
                                        ? null
                                        : () => _rejectRequest(uid),
                                  ),
                                ]
                              : [
                                  if (_currentUserId != uid)
                                    IconButton(
                                      icon: const Icon(
                                          Icons.remove_circle_outline,
                                          color: orangeRed),
                                      tooltip: 'Remove Member',
                                      onPressed: _isLoading
                                          ? null
                                          : () => _removeMember(uid),
                                    ),
                                ],
                        )
                      : null,
                ),
              );
            }).toList(),
          );
        },
      ),
    );
  }
}
