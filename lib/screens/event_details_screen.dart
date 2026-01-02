import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // Ensure this is imported for _checkAdminStatus
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:add_2_calendar/add_2_calendar.dart' as calendar;
import 'package:add_2_calendar/add_2_calendar.dart' show Add2Calendar;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import '../models/event.dart';
import '../services/event_service.dart';
import '../services/notification_service.dart';
import 'package:google_fonts/google_fonts.dart';
import 'create_edit_event_screen.dart';
import '../widgets/app_back_button.dart';
import 'event_analytics_screen.dart';

// Helper enum for PopupMenuButton item values
enum _EventAction { share, addToCalendar, edit, delete, notifyAttendees }

class EventDetailsScreen extends StatefulWidget {
  final Event event;

  const EventDetailsScreen({
    super.key,
    required this.event,
  });

  @override
  State<EventDetailsScreen> createState() => _EventDetailsScreenState();
}

class _EventDetailsScreenState extends State<EventDetailsScreen> {
  bool _isRegistering = false;
  bool _isRegistered = false;
  bool _isNotificationEnabled = false;
  final _eventService = EventService();
  final _notificationService = NotificationService();

  String? _currentUserId;
  bool _isCurrentUserAdmin = false;
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    _currentUserId = FirebaseAuth.instance.currentUser?.uid;
    _checkRegistrationStatus();
    _checkNotificationStatus();
    _checkAdminStatus(); // This will now use the Firestore logic
  }

  Future<void> _checkAdminStatus() async {
    if (_currentUserId == null) {
      if (mounted) {
        setState(() {
          _isCurrentUserAdmin = false;
        });
      }
      return;
    }

    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users') // Collection name for user profiles
          .doc(_currentUserId)
          .get();

      if (mounted) {
        if (userDoc.exists && userDoc.data()?['isGlobalAdmin'] == true) {
          setState(() {
            _isCurrentUserAdmin = true;
          });
        } else {
          setState(() {
            _isCurrentUserAdmin = false;
          });
        }
      }
    } catch (e) {
      print('Error checking admin status: $e');
      if (mounted) {
        setState(() {
          _isCurrentUserAdmin = false;
        });
      }
    }
  }

  Future<void> _checkRegistrationStatus() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId != null) {
      final isRegistered =
          await _eventService.isUserRegistered(widget.event.id);
      if (mounted) {
        setState(() {
          _isRegistered = isRegistered;
        });
      }
    }
  }

  Future<void> _checkNotificationStatus() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId != null) {
      // Use the new method name for local notifications
      final isEnabled =
          await _notificationService.isLocalReminderScheduled(widget.event.id);
      if (mounted) {
        setState(() {
          _isNotificationEnabled = isEnabled;
        });
      }
    }
  }

  Future<void> _toggleRegistration() async {
    if (_isRegistering) return;

    setState(() {
      _isRegistering = true;
    });

    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please login to register for events')),
        );
        return;
      }

      if (_isRegistered) {
        await _eventService.cancelRegistration(widget.event.id);
        setState(() {
          _isRegistered = false;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Registration cancelled successfully')),
          );
        }
      } else {
        await _eventService.registerForEvent(widget.event.id);
        setState(() {
          _isRegistered = true;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('✅ Registered successfully')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isRegistering = false;
        });
      }
    }
  }

  Future<void> _toggleNotification() async {
    try {
      if (_isNotificationEnabled) {
        // Use the new method name for local notifications
        await _notificationService.cancelLocalEventReminder(widget.event.id);
        await _notificationService.disableServerSideEventReminder(
            eventId: widget.event.id);
      } else {
        // Use the new method name for local notifications
        await _notificationService.scheduleLocalEventReminder(
          eventId: widget.event.id,
          title: widget.event.title,
          body: '''Your event "${widget.event.title}" starts in 1 hour!''',
          eventDateTime: widget.event.dateTime,
        );
        await _notificationService.enableServerSideEventReminder(
            eventId: widget.event.id);
      }
      // Refresh the notification status
      await _checkNotificationStatus();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error toggling notification: $e')),
        );
      }
    }
  }

  Future<void> _addToCalendar() async {
    try {
      // Try native calendar first with INSERT intent
      final calendarEvent = calendar.Event(
        title: widget.event.title,
        description: widget.event.description,
        location: widget.event.location,
        startDate: widget.event.dateTime,
        endDate: widget.event.dateTime.add(const Duration(hours: 2)),
        allDay: false,
      );

      // Show loading briefly
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Opening calendar...'),
            duration: Duration(milliseconds: 800),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }

      final result = await Add2Calendar.addEvent2Cal(calendarEvent);

      if (mounted) {
        // Note: result may be null on some devices even when it works
        if (result == true) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.white),
                  SizedBox(width: 12),
                  Expanded(child: Text('Event opened in calendar app')),
                ],
              ),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
            ),
          );
        } else if (result == false) {
          // Only if explicitly false, try web fallback
          await _openGoogleCalendarFallback();
        }
        // If result is null, the intent was fired but we don't know the outcome—assume success
      }
    } catch (e) {
      // If the plugin throws, try web fallback
      if (mounted) {
        await _openGoogleCalendarFallback();
      }
    }
  }

  // Try to open Google Calendar web template as a lightweight fallback
  Future<void> _openGoogleCalendarFallback() async {
    try {
      final startUtc = widget.event.dateTime.toUtc();
      final endUtc =
          widget.event.dateTime.add(const Duration(hours: 2)).toUtc();

      String fmt(DateTime dt) =>
          DateFormat("yyyyMMdd'T'HHmmss'Z'").format(dt); // UTC format

      final params = {
        'action': 'TEMPLATE',
        'text': widget.event.title,
        'dates': '${fmt(startUtc)}/${fmt(endUtc)}',
        'details': widget.event.description,
        'location': widget.event.location,
      };

      final uri = Uri.https('calendar.google.com', '/calendar/render', params);

      final launched =
          await launchUrl(uri, mode: LaunchMode.externalApplication);

      if (mounted) {
        if (launched) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Row(
                children: [
                  Icon(Icons.open_in_browser, color: Colors.white),
                  SizedBox(width: 12),
                  Expanded(child: Text('Opening Google Calendar...')),
                ],
              ),
              backgroundColor: Colors.blue,
              duration: Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
            ),
          );
        } else {
          // If web calendar can't open, fall back to ICS share
          await _createAndShareIcs();
        }
      }
    } catch (e) {
      if (mounted) {
        // If web calendar fails, fall back to ICS share
        await _createAndShareIcs();
      }
    }
  }

  // Create an ICS file and share it so user can import into any calendar app
  Future<void> _createAndShareIcs() async {
    try {
      String fmtIcs(DateTime dt) =>
          DateFormat("yyyyMMdd'T'HHmmss'Z'").format(dt.toUtc());

      String escape(String? s) {
        final v = s ?? '';
        return v
            .replaceAll('\\', r'\\')
            .replaceAll(';', r'\;')
            .replaceAll(',', r'\,')
            .replaceAll('\n', r'\n');
      }

      final now = DateTime.now();
      final uid = '${now.millisecondsSinceEpoch}@unihub';
      final dtStart = fmtIcs(widget.event.dateTime);
      final dtEnd = fmtIcs(widget.event.dateTime.add(const Duration(hours: 2)));
      final dtStamp = fmtIcs(now);

      final ics = [
        'BEGIN:VCALENDAR',
        'VERSION:2.0',
        'PRODID:-//UniHub//EN',
        'CALSCALE:GREGORIAN',
        'METHOD:PUBLISH',
        'BEGIN:VEVENT',
        'UID:$uid',
        'DTSTAMP:$dtStamp',
        'DTSTART:$dtStart',
        'DTEND:$dtEnd',
        'SUMMARY:${escape(widget.event.title)}',
        'DESCRIPTION:${escape(widget.event.description)}',
        'LOCATION:${escape(widget.event.location)}',
        'END:VEVENT',
        'END:VCALENDAR',
      ].join('\n');

      final dir = await getTemporaryDirectory();
      final file =
          File('${dir.path}/unihub_event_${now.millisecondsSinceEpoch}.ics');
      await file.writeAsString(ics, flush: true);

      await Share.shareXFiles([
        XFile(
          file.path,
          mimeType: 'text/calendar',
          name: 'event.ics',
        )
      ],
          subject: 'Add to Calendar: ${widget.event.title}',
          text: 'Tap to import the event into your calendar.');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Couldn\'t open calendar directly. Shared an .ics instead.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Calendar fallback failed: $e'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _shareEvent() {
    final message = '''
${widget.event.title}

📅 ${DateFormat('''MMM d, y • h:mm a''').format(widget.event.dateTime)}
📍 ${widget.event.location}

${widget.event.description}

Organized by: ${widget.event.organizer}
''';
    Share.share(message);
  }

  void _navigateToEditEventScreen() {
    if (!_isCurrentUserAdmin) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreateEditEventScreen(event: widget.event),
      ),
    ).then((_) {
      // Optional: Refresh or handle result after edit screen pops
    });
  }

  Future<void> _showDeleteConfirmationDialog() async {
    if (_isDeleting) return;

    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Confirm Delete'),
          content: SingleChildScrollView(
            child: ListBody(
              children: <Widget>[
                Text(
                    '''Are you sure you want to delete the event "${widget.event.title}"?'''),
                const Text('This action cannot be undone.'),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancel'),
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
            ),
            TextButton(
              style: TextButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error),
              child: _isDeleting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Delete'),
              onPressed: () {
                Navigator.of(dialogContext).pop();
                _deleteEvent();
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _deleteEvent() async {
    if (!mounted) return;
    setState(() {
      _isDeleting = true;
    });

    try {
      await _eventService.deleteEvent(widget.event.id, widget.event.bannerUrl);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(
                  '''Event "${widget.event.title}" deleted successfully.''')),
        );
        Navigator.of(context).pop(); // Pop current screen after delete
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('''Error deleting event: ${e.toString()}''')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isDeleting = false;
        });
      }
    }
  }

  Widget _buildDetailRow(IconData icon, String label, String? value) {
    if (value == null || value.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 20,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.7),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showNotifyDialog() async {
    final titleController = TextEditingController();
    final messageController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    return showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Notify Attendees'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: titleController,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  hintText: 'e.g., Room Change',
                ),
                validator: (value) =>
                    value?.isEmpty ?? true ? 'Please enter a title' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: messageController,
                decoration: const InputDecoration(
                  labelText: 'Message',
                  hintText: 'Enter your message to attendees...',
                ),
                maxLines: 3,
                validator: (value) =>
                    value?.isEmpty ?? true ? 'Please enter a message' : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.pop(context);
                await _sendBroadcast(
                  titleController.text.trim(),
                  messageController.text.trim(),
                );
              }
            },
            child: const Text('Send'),
          ),
        ],
      ),
    );
  }

  Future<void> _sendBroadcast(String title, String message) async {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Sending notification...')),
    );

    try {
      // 1. Get registered users
      // We need to fetch the event again to get the latest registeredUserIds
      // or assume widget.event.registeredUserIds is up to date if we are not streaming it.
      // Better to fetch fresh list.
      // Since EventService doesn't have a direct "getRegisteredUserIds" method exposed easily
      // without fetching the whole event, we'll fetch the event.

      // However, for this implementation, let's use the list we have or fetch the event doc.
      // However, for this implementation, let's use the list we have or fetch it.
      // Assuming widget.event might be stale, let's fetch fresh data if possible.
      // But EventService.getById returns a Stream or Future<Event>.
      // Let's assume we can use the current event's list for now, or fetch it.

      // Actually, let's use the service to get the event to be safe.
      final freshEvent =
          await _eventService.getEventDetails(widget.event.id).first;

      final recipients = freshEvent.registeredUserIds;

      if (recipients.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No attendees to notify.')),
          );
        }
        return;
      }

      await _notificationService.sendEventBroadcast(
        eventId: widget.event.id,
        title: title,
        message: message,
        recipientIds: recipients,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Sent to ${recipients.length} attendees!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error sending broadcast: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: const Text(
          '''Event Details''',
          style: TextStyle(
            fontFamily: '''Jersey10''',
            fontSize: 30,
            fontWeight: FontWeight.w300,
          ),
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (_isCurrentUserAdmin) ...[
            IconButton(
              icon: const Icon(Icons.analytics_outlined),
              tooltip: 'Event Analytics',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        EventAnalyticsScreen(event: widget.event),
                  ),
                );
              },
            ),
          ],
          IconButton(
            icon: Icon(
              _isNotificationEnabled
                  ? Icons.notifications_active
                  : Icons.notifications_none,
              color: _isNotificationEnabled
                  ? Theme.of(context).primaryColor
                  : null,
            ),
            tooltip: _isNotificationEnabled
                ? '''Disable Notifications'''
                : '''Enable Notifications''',
            onPressed: () async {
              await _toggleNotification();
            },
          ),
          if (!_isDeleting)
            PopupMenuButton<_EventAction>(
              onSelected: (_EventAction action) {
                switch (action) {
                  case _EventAction.share:
                    _shareEvent();
                    break;
                  case _EventAction.addToCalendar:
                    _addToCalendar();
                    break;
                  case _EventAction.edit:
                    _navigateToEditEventScreen();
                    break;
                  case _EventAction.delete:
                    _showDeleteConfirmationDialog();
                    break;
                  case _EventAction.notifyAttendees:
                    _showNotifyDialog();
                    break;
                }
              },
              itemBuilder: (BuildContext context) {
                final List<PopupMenuEntry<_EventAction>> items = [];
                items.add(
                  const PopupMenuItem<_EventAction>(
                    value: _EventAction.share,
                    child: ListTile(
                        leading: Icon(Icons.share),
                        title: Text('''Share Event''')),
                  ),
                );
                items.add(
                  const PopupMenuItem<_EventAction>(
                    value: _EventAction.addToCalendar,
                    child: ListTile(
                        leading: Icon(Icons.calendar_today),
                        title: Text('''Add to Calendar''')),
                  ),
                );
                if (_isCurrentUserAdmin) {
                  // This now correctly uses the Firestore check
                  items.add(const PopupMenuDivider());
                  items.add(
                    const PopupMenuItem<_EventAction>(
                      value: _EventAction.edit,
                      child: ListTile(
                          leading: Icon(Icons.edit_note_outlined),
                          title: Text('''Edit Event''')),
                    ),
                  );
                  items.add(
                    const PopupMenuItem<_EventAction>(
                      value: _EventAction.notifyAttendees,
                      child: ListTile(
                          leading: Icon(Icons.campaign),
                          title: Text('Notify Attendees')),
                    ),
                  );
                  items.add(
                    PopupMenuItem<_EventAction>(
                      value: _EventAction.delete,
                      child: ListTile(
                          leading: Icon(Icons.delete_outline,
                              color: Theme.of(context).colorScheme.error),
                          title: const Text('''Delete Event''')),
                    ),
                  );
                }
                return items;
              },
              icon: const Icon(Icons.more_vert),
              tooltip: '''More options''',
            ),
          if (_isDeleting)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                    strokeWidth: 2.0, color: Theme.of(context).primaryColor),
              ),
            ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.event.bannerUrl != null)
              Container(
                width: double.infinity,
                constraints: const BoxConstraints(
                  maxHeight: 300,
                  minHeight: 180,
                ),
                child: Hero(
                  tag: 'event_banner_${widget.event.id}',
                  child: CachedNetworkImage(
                    imageUrl: widget.event.bannerUrl!,
                    width: double.infinity,
                    fit: BoxFit.contain,
                    placeholder: (context, url) => Container(
                      height: 200,
                      color: Theme.of(context).cardColor,
                      child: const Center(child: CircularProgressIndicator()),
                    ),
                    errorWidget: (context, url, error) => Container(
                      height: 200,
                      color: Theme.of(context).cardColor,
                      child: Center(
                        child: Icon(
                          Icons.event,
                          size: 64,
                          color: Theme.of(context).hintColor,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.event.title,
                    style: GoogleFonts.poppins(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildDetailRow(
                    Icons.calendar_today,
                    '''Date & Time''',
                    DateFormat('''EEEE, MMMM d, y • h:mm a''')
                        .format(widget.event.dateTime),
                  ),
                  _buildDetailRow(
                    Icons.location_on,
                    '''Location''',
                    widget.event.location,
                  ),
                  _buildDetailRow(
                    Icons.group,
                    '''Organizer''',
                    widget.event.organizer,
                  ),
                  _buildDetailRow(
                    Icons.description,
                    '''Description''',
                    widget.event.description,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(16),
        child: ElevatedButton(
          onPressed: _isRegistering ? null : _toggleRegistration,
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: _isRegistering
              ? const CircularProgressIndicator()
              : Text(
                  _isRegistered
                      ? '''Cancel Registration'''
                      : '''Register Now''',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
        ),
      ),
    );
  }
}
