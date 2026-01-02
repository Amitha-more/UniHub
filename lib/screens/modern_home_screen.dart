import 'package:flutter/material.dart';

import 'dart:async';
import '../theme/app_theme.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/event.dart';
import '../services/event_service.dart';
import '../services/search_service.dart';
import '../services/user_service.dart';
import 'events_screen.dart';
import 'event_details_screen.dart';
import 'clubs_screen.dart';
import 'lost_found_screen.dart'; // Added for Lost & Found quick access navigation
import 'club_details_screen.dart' as club_detail_screen;
import 'registered_events_screen.dart';
import 'profile_screen.dart';
import 'notes_screen.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../widgets/shimmer_loading.dart';
import '../widgets/animated_interactive_card.dart';
import '../utils/page_transitions.dart';
import '../widgets/error_state.dart';
import '../utils/error_to_message.dart';
import '../core/errors/app_exception.dart';
import '../services/connectivity_service.dart';
import '../widgets/retry_on_reconnect.dart';

class ModernHomeScreen extends StatefulWidget {
  const ModernHomeScreen({super.key});

  @override
  State<ModernHomeScreen> createState() => _ModernHomeScreenState();
}

class _ModernHomeScreenState extends State<ModernHomeScreen> {
  final _eventService = EventService();
  final _searchService = SearchService();
  final _searchController = TextEditingController();
  Timer? _searchDebounce;
  List<Map<String, dynamic>> _searchResults = [];
  bool _isSearching = false;
  String? _userName;

  Stream<List<Event>>? _featuredEventsStream;

  @override
  void initState() {
    super.initState();
    _featuredEventsStream = _eventService.getUpcomingEvents(limit: 5);
    _loadUserName();
    _searchController
        .addListener(() => _onSearchChanged(_searchController.text));
  }

  Future<void> _loadUserName() async {
    try {
      final name = await UserService().getCurrentUserName();
      if (mounted) {
        setState(() {
          _userName = name;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _userName = 'Student';
        });
      }
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    // Cancel previous debounce timer
    _searchDebounce?.cancel();

    if (value.isEmpty) {
      if (_isSearching || _searchResults.isNotEmpty) {
        setState(() {
          _searchResults = [];
          _isSearching = false;
        });
      }
      return;
    }

    // Set loading state only if not already searching
    if (!_isSearching) {
      setState(() {
        _isSearching = true;
      });
    }

    // Debounce search to avoid too many API calls
    _searchDebounce = Timer(const Duration(milliseconds: 500), () async {
      try {
        final results = await _searchService.searchEventsAndClubs(value);
        if (mounted) {
          setState(() {
            _searchResults = results;
            _isSearching = false;
          });
        }
      } catch (e, st) {
        final message = errorToMessage(AppException.from(e, st));
        if (mounted) {
          setState(() {
            _searchResults = [];
            _isSearching = false;
          });
          showGlobalErrorSnackbar(message);
        }
      }
    });
  }

  void _navigateToDetails(Map<String, dynamic> item, String? itemType) {
    try {
      if (itemType == "event") {
        // Create Event object from the search result data
        final event = Event(
          id: item["id"] ?? "",
          title: item["title"] ?? "Unnamed Event",
          description: item["description"] ?? "No description",
          dateTime:
              (item["dateTime"] as Timestamp?)?.toDate() ?? DateTime.now(),
          location: item["location"] ?? "",
          bannerUrl: item["bannerUrl"],
          clubId: item["clubId"],
          organizer: item["organizer"] ?? "",
          venue: item["venue"] ?? "",
          categories: List<String>.from(item["categories"] ?? []),
          isFree: item["isFree"] ?? true,
          maxSeats: item["maxSeats"] ?? 0,
          registeredCount: item["registeredCount"] ?? 0,
          registeredUserIds: List<String>.from(item["registeredUserIds"] ?? []),
          registeredUsers: List<String>.from(item["registeredUsers"] ?? []),
          status: item["status"] ?? "upcoming",
          notificationEnabledUsers:
              List<String>.from(item["notificationEnabledUsers"] ?? []),
          isNotificationEnabled: item["isNotificationEnabled"] ?? false,
          createdBy: item["createdBy"] ?? "",
          maxParticipants: item["maxParticipants"],
          attendedUserIds: [], // Added for analytics
          createdAt: item["createdAt"] ?? Timestamp.now(),
          updatedAt: item["updatedAt"] ?? Timestamp.now(),
        );

        Navigator.push(
          context,
          MaterialPageRoute(
              builder: (context) => EventDetailsScreen(event: event)),
        );
      } else if (itemType == "club") {
        // Navigate to club details using clubId
        final clubId = item["id"] ?? "";
        if (clubId.isNotEmpty) {
          Navigator.push(
            context,
            MaterialPageRoute(
                builder: (context) =>
                    club_detail_screen.ClubDetailsScreen(clubId: clubId)),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Club ID not found. Cannot open details.'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open details. Please try again.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _buildAppBar()),
            SliverToBoxAdapter(child: _buildGreeting()),
            SliverToBoxAdapter(child: _buildSearchBar()),

            // Dynamic content section
            if (_searchResults.isNotEmpty || _isSearching)
              ..._buildSearchResults()
            else
              ..._buildHomeContent(),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    final theme = Theme.of(context);
    final tokens = context.tokens;
    final textColor = theme.colorScheme.onSurface;

    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good Morning,'
        : hour < 17
            ? 'Good Afternoon,'
            : 'Good Evening,';

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Greeting & Date
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                greeting,
                style: tokens.bodyMedium.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                _userName ?? 'Student',
                style: tokens.headingMedium.copyWith(
                  height: 1.1,
                  color: textColor,
                ),
              ),
            ],
          ),

          // Profile Avatar
          InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ProfileScreen()),
              );
            },
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.all(2), // border width
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(14),
                    image: const DecorationImage(
                      // Placeholder or user image
                      image: AssetImage('assets/images/avatar_placeholder.png'),
                      fit: BoxFit.cover,
                    )),
                child: _userName != null
                    ? Center(
                        child: Text(_userName![0].toUpperCase(),
                            style: tokens.headingSmall))
                    : const Icon(Icons.person),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGreeting() {
    // Merged into AppBar for cleaner layout
    return const SizedBox.shrink();
  }

  Widget _buildSearchBar() {
    final theme = Theme.of(context);
    final tokens = context.tokens;
    final isDark = theme.brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Material(
        elevation: isDark ? 8 : 2,
        shadowColor: isDark
            ? Colors.white.withValues(alpha: 0.3)
            : Colors.black.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
        color: isDark ? Colors.grey[850] : Colors.grey[100],
        child: ValueListenableBuilder<TextEditingValue>(
          valueListenable: _searchController,
          builder: (context, value, child) {
            return TextField(
              controller: _searchController,
              style: TextStyle(color: theme.colorScheme.onSurface),
              decoration: InputDecoration(
                hintText: 'Search upcoming events, clubs...',
                hintStyle: tokens.bodySmall.copyWith(
                  fontSize: 12,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                prefixIcon: Icon(
                  Icons.search,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                suffixIcon: value.text.isNotEmpty
                    ? IconButton(
                        icon: Icon(
                          Icons.clear,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        onPressed: () {
                          _searchController.clear();
                          _searchDebounce?.cancel();
                          // Ensure UI updates when cleared
                          if (_isSearching || _searchResults.isNotEmpty) {
                            setState(() {
                              _searchResults = [];
                              _isSearching = false;
                            });
                          }
                        },
                      )
                    : null,
                border: InputBorder.none,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            );
          },
        ),
      ),
    );
  }

  List<Widget> _buildHomeContent() {
    return [
      SliverToBoxAdapter(child: _buildFeaturedEvents()),
      ..._buildQuickAccess(),
    ];
  }

  List<Widget> _buildSearchResults() {
    final theme = Theme.of(context);
    final tokens = context.tokens;

    if (_isSearching) {
      return [
        SliverFillRemaining(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 16),
                Text('Searching...',
                    style: tokens.bodyMedium.copyWith(color: theme.hintColor)),
              ],
            ),
          ),
        )
      ];
    }

    if (_searchResults.isEmpty) {
      return [
        SliverFillRemaining(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.search_off, size: 64, color: theme.disabledColor),
                const SizedBox(height: 16),
                Text(
                  'No results found',
                  style: tokens.bodyLarge.copyWith(
                    fontWeight: FontWeight.w500,
                    color: theme.textTheme.bodyMedium?.color
                        ?.withValues(alpha: 0.6),
                  ),
                ),
                const SizedBox(height: 8),
                Text('Try different keywords',
                    style: tokens.bodyMedium.copyWith(color: theme.hintColor)),
              ],
            ),
          ),
        )
      ];
    }

    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Search Results',
                  style: tokens.headingSmall.copyWith(fontSize: 18)),
              Text(
                '${_searchResults.length} result${_searchResults.length == 1 ? '' : 's'}',
                style: tokens.bodySmall.copyWith(
                  fontSize: 12,
                  color:
                      theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.6),
                ),
              ),
            ],
          ),
        ),
      ),
      SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final item = _searchResults[index];
            final itemType = item["type"] as String?;
            final itemName = item["name"] as String? ??
                item["title"] as String? ??
                "Unnamed";
            final itemDescription =
                item["description"] as String? ?? "No description";

            IconData leadingIcon = Icons.help_outline;
            Color iconColor = Colors.grey;
            String? eventDate;

            if (itemType == "event") {
              leadingIcon = Icons.event;
              iconColor = Colors.blue;

              // Format event date
              final dateTime = (item["dateTime"] as Timestamp?)?.toDate();
              if (dateTime != null) {
                eventDate = _formatDate(dateTime);
              }
            } else if (itemType == "club") {
              leadingIcon = Icons.group;
              iconColor = Colors.green;
            }

            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              elevation: 1,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: iconColor.withAlpha((255 * 0.1).round()),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(leadingIcon, color: iconColor, size: 20),
                ),
                title: Text(itemName,
                    style: tokens.headingSmall.copyWith(fontSize: 16)),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 4),
                    Text(
                      itemDescription,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: tokens.bodySmall.copyWith(
                        fontSize: 12,
                        color: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.color
                            ?.withValues(alpha: 0.6),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: iconColor.withAlpha((255 * 0.1).round()),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            itemType?.toUpperCase() ?? '',
                            style: tokens.labelSmall.copyWith(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: iconColor,
                            ),
                          ),
                        ),
                        if (eventDate != null) ...[
                          const SizedBox(width: 8),
                          Icon(Icons.calendar_today,
                              size: 12, color: Theme.of(context).hintColor),
                          const SizedBox(width: 4),
                          Text(
                            eventDate,
                            style: tokens.bodySmall.copyWith(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.color
                                  ?.withValues(alpha: 0.6),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
                onTap: () {
                  _navigateToDetails(item, itemType);
                },
              ),
            );
          },
          childCount: _searchResults.length,
        ),
      ),
    ];
  }

  Widget _buildFeaturedEvents() {
    final tokens = context.tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
              16, 12, 16, 8), // Reduced top padding from 24 to 12
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Upcoming Events',
                  style: tokens.headingSmall.copyWith(fontSize: 18)),
              TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => const EventsScreen()),
                  );
                },
                child: Text(
                  'See All',
                  style: tokens.labelMedium.copyWith(
                    fontSize: 14,
                    color: Theme.of(context).primaryColor,
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 24.0),
          child: Container(
            height: 220, // Increased height slightly for shadow/padding
            margin: const EdgeInsets.symmetric(vertical: 8),
            child: StreamBuilder<List<Event>>(
              stream: _featuredEventsStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  final message =
                      errorToMessage(AppException.from(snapshot.error!));
                  final online = ConnectivityService.I.lastOnline;
                  return RetryOnReconnect(
                    onReconnect: () => setState(() {}),
                    child: ErrorState(
                      message: message,
                      onRetry: () => setState(() {}),
                      retryEnabled: online,
                    ),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: 3,
                    itemBuilder: (_, __) =>
                        const ShimmerCard(width: 280, height: 200),
                  );
                }

                final events = snapshot.data ?? [];
                if (events.isEmpty) {
                  return Center(
                    child: Text(
                      'No upcoming events',
                      style: tokens.bodyMedium.copyWith(
                        color: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.color
                            ?.withValues(alpha: 0.6),
                      ),
                    ),
                  );
                }

                // Only show first 3 events in preview
                final previewEvents = events.take(3).toList();

                return ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: previewEvents.length,
                  itemBuilder: (context, index) {
                    final event = previewEvents[index];
                    return AnimatedInteractiveCard(
                      onTap: () {
                        if (event.bannerUrl != null &&
                            event.bannerUrl!.isNotEmpty) {
                          // Fire-and-forget pre-cache to avoid delaying navigation
                          try {
                            precacheImage(
                                NetworkImage(event.bannerUrl!), context);
                          } catch (_) {}
                        }
                        Navigator.push(
                          context,
                          SlideUpPageRoute(
                              page: EventDetailsScreen(event: event)),
                        );
                      },
                      child: Container(
                        width: 280,
                        margin: const EdgeInsets.only(right: 16),
                        child: Card(
                          elevation:
                              Theme.of(context).brightness == Brightness.dark
                                  ? 8
                                  : 2,
                          shadowColor:
                              Theme.of(context).brightness == Brightness.dark
                                  ? Colors.white.withValues(alpha: 0.3)
                                  : null,
                          color: Theme.of(context).cardColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(12)),
                                  child: event.bannerUrl != null &&
                                          event.bannerUrl!.isNotEmpty
                                      ? Container(
                                          width: double.infinity,
                                          color: Theme.of(context).cardColor,
                                          child: CachedNetworkImage(
                                            imageUrl: event.bannerUrl!,
                                            fit: BoxFit.contain,
                                            placeholder: (context, url) =>
                                                const Center(
                                              child: SizedBox(
                                                height: 24,
                                                width: 24,
                                                child:
                                                    CircularProgressIndicator(
                                                        strokeWidth: 2),
                                              ),
                                            ),
                                            errorWidget:
                                                (context, url, error) =>
                                                    Container(
                                              color: Theme.of(context)
                                                  .primaryColor
                                                  .withAlpha(
                                                      (255 * 0.1).round()),
                                              child: Icon(Icons.broken_image,
                                                  size: 48,
                                                  color: Theme.of(context)
                                                      .disabledColor),
                                            ),
                                          ),
                                        )
                                      : Container(
                                          width: double.infinity,
                                          color: Theme.of(context)
                                              .primaryColor
                                              .withAlpha((255 * 0.1).round()),
                                          child: Icon(Icons.event,
                                              size: 48,
                                              color: Theme.of(context)
                                                  .disabledColor),
                                        ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 10),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      event.title,
                                      style: tokens.headingSmall
                                          .copyWith(fontSize: 16),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Icon(Icons.calendar_today,
                                            size: 14,
                                            color: Theme.of(context).hintColor),
                                        const SizedBox(width: 4),
                                        Text(
                                          _formatDate(event.dateTime),
                                          style: tokens.bodySmall.copyWith(
                                            fontSize: 12,
                                            color: Theme.of(context)
                                                .textTheme
                                                .bodyMedium
                                                ?.color
                                                ?.withValues(alpha: 0.6),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _buildQuickAccess() {
    final theme = Theme.of(context);

    // Retro Palette
    final items = [
      _QuickAccessItem(
        icon: Icons.search,
        label: 'Lost & Found',
        color: Colors.cyanAccent,
        onTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const LostFoundScreen())),
      ),
      _QuickAccessItem(
        icon: Icons.book_outlined,
        label: 'Notes',
        color: Colors.purpleAccent,
        onTap: () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => const NotesScreen())),
      ),
      _QuickAccessItem(
        icon: Icons.groups_outlined,
        label: 'Clubs',
        color: Colors.pinkAccent,
        onTap: () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => const ClubsScreen())),
      ),
      _QuickAccessItem(
        icon: Icons.event_available, // Changed icon
        label: 'My Events', // Changed label
        color: Colors.tealAccent, // Changed color to distinguish
        onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) =>
                    const RegisteredEventsScreen())), // Changed target
      ),
    ];

    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
              20, 8, 20, 8), // Reduced top padding from 24 to 8
          child: Builder(builder: (context) {
            final tokens = context.tokens;
            return Text('Quick Access',
                style: tokens.headingSmall.copyWith(fontSize: 18));
          }),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        sliver: SliverGrid(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.6, // Wider cards
          ),
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              final item = items[index];
              final isDark = theme.brightness == Brightness.dark;

              return AnimatedInteractiveCard(
                onTap: item.onTap,
                child: Container(
                  decoration: BoxDecoration(
                    color: item.color.withOpacity(isDark ? 0.1 : 0.05),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: item.color.withOpacity(0.3),
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(item.icon, size: 28, color: item.color),
                      const SizedBox(height: 8),
                      Builder(builder: (context) {
                        return Text(
                          item.label,
                          style: context.tokens.labelMedium.copyWith(
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.onSurface,
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              );
            },
            childCount: items.length,
          ),
        ),
      ),
      // Padding for Floating Glass Nav
      const SliverToBoxAdapter(child: SizedBox(height: 100)),
    ];
  }

  String _formatDate(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
  }
}

class _QuickAccessItem {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickAccessItem({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });
}
