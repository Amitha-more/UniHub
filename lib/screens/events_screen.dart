import 'package:flutter/material.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:async';
import '../theme/app_theme.dart';
import '../models/event.dart';
import '../services/event_service.dart';
import '../services/user_service.dart';
import '../widgets/app_back_button.dart';
import '../widgets/cinematic_event_card.dart'; // New Widget
import '../widgets/shimmer_loading.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_state.dart';
import '../utils/page_transitions.dart';
import '../core/errors/app_exception.dart';
import '../utils/error_to_message.dart';
import '../services/connectivity_service.dart';
import '../widgets/retry_on_reconnect.dart';
import 'event_details_screen.dart';
import 'create_edit_event_screen.dart';

class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key});

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  final EventService _eventService = EventService();
  List<Event> upcomingEvents = [];
  bool isLoading = true;
  String? errorMessage;

  StreamSubscription<List<Event>>? _upcomingEventsSubscription;
  String? _currentUserId;
  bool _isCurrentUserAdmin = false;

  @override
  void initState() {
    super.initState();
    _currentUserId = FirebaseAuth.instance.currentUser?.uid;
    _subscribeToEvents();
    _checkAdminStatus();
  }

  Future<void> _checkAdminStatus() async {
    if (_currentUserId == null) return;
    try {
      final isAdmin = await UserService().isGlobalAdmin();
      if (mounted) setState(() => _isCurrentUserAdmin = isAdmin);
    } catch (_) {}
  }

  @override
  void dispose() {
    _upcomingEventsSubscription?.cancel();
    super.dispose();
  }

  Future<void> _subscribeToEvents() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    _upcomingEventsSubscription = _eventService.getUpcomingEvents().listen(
      (events) {
        if (mounted) {
          setState(() {
            upcomingEvents = events;
            isLoading = false;
          });
        }
      },
      onError: (error) {
        if (mounted) {
          setState(() {
            errorMessage = errorToMessage(AppException.from(error));
            isLoading = false;
          });
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final tokens = context.tokens;

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text('Events',
            style: tokens.headingLarge.copyWith(fontSize: 28)), // Retro styling
        actions: [
          if (_isCurrentUserAdmin)
            IconButton(
              icon: const Icon(Icons.add_circle_outline),
              tooltip: 'Create Event',
              onPressed: () {
                Navigator.of(context).push(
                  SlideUpPageRoute(page: const CreateEditEventScreen()),
                );
              },
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (isLoading) {
      return ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: 4,
        itemBuilder: (_, __) => const Padding(
          padding: EdgeInsets.only(bottom: 16),
          child: ShimmerCard(height: 220, width: double.infinity),
        ),
      );
    }

    if (errorMessage != null) {
      final online = ConnectivityService.I.lastOnline;
      return RetryOnReconnect(
        onReconnect: _subscribeToEvents,
        child: ErrorState(
          message: errorMessage!,
          onRetry: _subscribeToEvents,
          retryEnabled: online,
        ),
      );
    }

    if (upcomingEvents.isEmpty) {
      return EmptyState(
        title: 'No Gigs Yet',
        subtitle: 'Stay tuned! Campus is quiet for now.',
        icon: Icons.event_busy,
        action: _isCurrentUserAdmin
            ? ElevatedButton(
                onPressed: () => Navigator.of(context).push(
                    SlideUpPageRoute(page: const CreateEditEventScreen())),
                child: const Text("Create First Event"),
              )
            : null,
      );
    }

    return AnimationLimiter(
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        itemCount: upcomingEvents.length,
        separatorBuilder: (context, index) => const SizedBox(height: 20),
        itemBuilder: (context, index) {
          final event = upcomingEvents[index];
          return AnimationConfiguration.staggeredList(
            position: index,
            duration: const Duration(milliseconds: 375),
            child: SlideAnimation(
              verticalOffset: 50.0,
              child: FadeInAnimation(
                child: CinematicEventCard(
                  event: event,
                  onTap: () {
                    Navigator.of(context).push(
                      SlideUpPageRoute(page: EventDetailsScreen(event: event)),
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
