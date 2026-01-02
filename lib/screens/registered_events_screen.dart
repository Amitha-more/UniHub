import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/event.dart';
import '../services/event_service.dart';
import '../widgets/app_back_button.dart';
import 'event_details_screen.dart';
import '../widgets/shimmer_loading.dart';
import '../theme/app_theme.dart';
import '../widgets/error_state_widget.dart';

class RegisteredEventsScreen extends StatefulWidget {
  const RegisteredEventsScreen({super.key});

  @override
  State<RegisteredEventsScreen> createState() => _RegisteredEventsScreenState();
}

class _RegisteredEventsScreenState extends State<RegisteredEventsScreen> {
  late Stream<List<Event>> _registeredEventsStream;

  @override
  void initState() {
    super.initState();
    _registeredEventsStream = EventService().getRegisteredEvents();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Please log in to view your events.')),
      );
    }
    return Scaffold(
      appBar: AppBar(
        scrolledUnderElevation: 0,
        leading: const AppBackButton(),
        title: Builder(builder: (context) {
          final tokens = context.tokens;
          return Text('My Events',
              style: tokens.headingXL.copyWith(fontWeight: FontWeight.w300));
        }),
      ),
      body: StreamBuilder<List<Event>>(
        stream: _registeredEventsStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: 8,
              itemBuilder: (_, __) => const ShimmerListItem(),
            );
          }
          if (snapshot.hasError) {
            return ErrorStateWidget(
              message: 'Failed to load events',
              details: snapshot.error.toString(),
              onRetry: () {
                setState(() {
                  _registeredEventsStream =
                      EventService().getRegisteredEvents();
                });
              },
            );
          }
          final events = snapshot.data ?? [];
          if (events.isEmpty) {
            return const EmptyStateWidget(
              title: 'No Events Yet',
              message: 'You haven\'t registered for any events.',
              icon: Icons.event_busy,
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: events.length,
            itemBuilder: (context, index) {
              final event = events[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                elevation: 3,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(16),
                  title: Builder(builder: (context) {
                    final tokens = context.tokens;
                    return Text(event.title,
                        style: tokens.headingSmall.copyWith(fontSize: 18));
                  }),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      Builder(builder: (context) {
                        final tokens = context.tokens;
                        return Text(_formatDate(event.dateTime),
                            style: tokens.bodySmall.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant));
                      }),
                      const SizedBox(height: 4),
                      Builder(builder: (context) {
                        final tokens = context.tokens;
                        return Text(event.location,
                            style: tokens.bodySmall.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant));
                      }),
                    ],
                  ),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => EventDetailsScreen(event: event),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}
