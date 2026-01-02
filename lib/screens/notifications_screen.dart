import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/shimmer_loading.dart';
import '../models/app_notification.dart';
import '../services/notification_service.dart';
import 'notification_settings_screen.dart';
import '../widgets/error_state_widget.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _notificationService = NotificationService();
  NotificationType? _filterType;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        scrolledUnderElevation: 0,
        title: Builder(builder: (context) {
          final tokens = context.tokens;
          return Text('Notifications',
              style: tokens.headingXL.copyWith(fontWeight: FontWeight.w300));
        }),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const NotificationSettingsScreen(),
                ),
              );
            },
            tooltip: 'Settings',
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (value) async {
              if (value == 'mark_all_read') {
                await _notificationService.markAllNotificationsAsRead();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('All notifications marked as read')),
                  );
                }
              } else if (value == 'clear_all') {
                final confirm = await _showClearConfirmation();
                if (confirm == true) {
                  await _notificationService.clearAllNotifications();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('All notifications cleared')),
                    );
                  }
                }
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'mark_all_read',
                child: ListTile(
                  leading: Icon(Icons.done_all),
                  title: Text('Mark all as read'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              PopupMenuItem(
                value: 'clear_all',
                child: ListTile(
                  leading: Icon(Icons.delete_sweep,
                      color: Theme.of(context).colorScheme.error),
                  title: const Text('Clear all'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          _buildFilterChips(),
          Expanded(
            child: StreamBuilder<List<AppNotification>>(
              stream: _notificationService.getNotificationHistory(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: 8,
                    itemBuilder: (_, __) => const ShimmerListItem(),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline,
                            size: 64, color: Colors.red),
                        const SizedBox(height: 16),
                        Builder(builder: (context) {
                          final tokens = context.tokens;
                          return Column(
                            children: [
                              Text('Error loading notifications',
                                  style: tokens.bodyLarge),
                              Text(
                                snapshot.error.toString(),
                                style: tokens.bodySmall.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                              ),
                            ],
                          );
                        }),
                      ],
                    ),
                  );
                }

                var notifications = snapshot.data ?? [];

                // Apply filter
                if (_filterType != null) {
                  notifications = notifications
                      .where((n) => n.type == _filterType)
                      .toList();
                }

                if (notifications.isEmpty) {
                  return _buildEmptyState();
                }

                return ListView.builder(
                  itemCount: notifications.length,
                  itemBuilder: (context, index) {
                    return _buildNotificationCard(notifications[index]);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _buildFilterChip('All', null),
            const SizedBox(width: 8),
            _buildFilterChip('Events', NotificationType.eventCreated),
            const SizedBox(width: 8),
            _buildFilterChip('Reminders', NotificationType.eventReminder),
            const SizedBox(width: 8),
            _buildFilterChip('Updates', NotificationType.eventUpdated),
            const SizedBox(width: 8),
            _buildFilterChip('Notes', NotificationType.noteUploaded),
            const SizedBox(width: 8),
            _buildFilterChip(
                'Announcements', NotificationType.clubAnnouncement),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, NotificationType? type) {
    final isSelected = _filterType == type;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          _filterType = selected ? type : null;
        });
      },
      selectedColor: Theme.of(context).primaryColor.withOpacity(0.3),
      checkmarkColor: Theme.of(context).primaryColor,
    );
  }

  Widget _buildEmptyState() {
    return const EmptyStateWidget(
      title: 'No notifications yet',
      message: 'You\'ll see notifications here',
      icon: Icons.notifications_none,
    );
  }

  Widget _buildNotificationCard(AppNotification notification) {
    return Dismissible(
      key: Key(notification.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: Theme.of(context).colorScheme.error,
        child: Icon(Icons.delete, color: Theme.of(context).colorScheme.onError),
      ),
      onDismissed: (direction) {
        _notificationService.deleteNotification(notification.id);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Notification deleted'),
            action: SnackBarAction(
              label: 'Undo',
              onPressed: () {
                // Would need to implement undo functionality
              },
            ),
          ),
        );
      },
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        color: notification.isRead
            ? null
            : Theme.of(context).colorScheme.primaryContainer.withOpacity(0.25),
        child: InkWell(
          onTap: () async {
            if (!notification.isRead) {
              await _notificationService
                  .markNotificationAsRead(notification.id);
            }
            // Handle navigation based on actionUrl or data
            if (notification.actionUrl != null) {
              // Navigate to appropriate screen
              // Navigator.pushNamed(context, notification.actionUrl!);
            }
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildNotificationIcon(
                    notification.type, notification.priority),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Builder(builder: (context) {
                              final tokens = context.tokens;
                              return Text(
                                notification.title,
                                style: tokens.bodyLarge.copyWith(
                                  fontSize: 15,
                                  fontWeight: notification.isRead
                                      ? FontWeight.normal
                                      : FontWeight.w600,
                                ),
                              );
                            }),
                          ),
                          if (!notification.isRead)
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: Theme.of(context).primaryColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Builder(builder: (context) {
                        final tokens = context.tokens;
                        return Text(
                          notification.body,
                          style: tokens.bodySmall.copyWith(
                            fontSize: 13,
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        );
                      }),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: _getTypeColor(notification.type)
                                  .withOpacity(0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Builder(builder: (context) {
                              final tokens = context.tokens;
                              return Text(
                                notification.getTypeDisplayName(),
                                style: tokens.labelSmall.copyWith(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: _getTypeColor(notification.type),
                                ),
                              );
                            }),
                          ),
                          const Spacer(),
                          Builder(builder: (context) {
                            final tokens = context.tokens;
                            return Text(
                              notification.getRelativeTime(),
                              style: tokens.bodySmall.copyWith(
                                fontSize: 12,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant
                                    .withOpacity(0.8),
                              ),
                            );
                          }),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNotificationIcon(
      NotificationType type, NotificationPriority priority) {
    IconData icon;
    Color color;

    switch (type) {
      case NotificationType.eventCreated:
        icon = Icons.event;
        color = Colors.blue;
        break;
      case NotificationType.eventReminder:
        icon = Icons.alarm;
        color = Colors.orange;
        break;
      case NotificationType.eventUpdated:
        icon = Icons.update;
        color = Colors.purple;
        break;
      case NotificationType.eventCancelled:
        icon = Icons.cancel;
        color = Colors.red;
        break;
      case NotificationType.registrationConfirmed:
        icon = Icons.check_circle;
        color = Colors.green;
        break;
      case NotificationType.registrationCancelled:
        icon = Icons.remove_circle;
        color = Colors.orange;
        break;
      case NotificationType.noteUploaded:
        icon = Icons.note_add;
        color = Colors.teal;
        break;
      case NotificationType.clubAnnouncement:
        icon = Icons.campaign;
        color = Colors.indigo;
        break;
      case NotificationType.eventStartingSoon:
        icon = Icons.access_time;
        color = Colors.deepOrange;
        break;
      case NotificationType.system:
        icon = Icons.info;
        color = Colors.grey;
        break;
    }

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: color, size: 24),
    );
  }

  Color _getTypeColor(NotificationType type) {
    switch (type) {
      case NotificationType.eventCreated:
        return Colors.blue;
      case NotificationType.eventReminder:
        return Colors.orange;
      case NotificationType.eventUpdated:
        return Colors.purple;
      case NotificationType.eventCancelled:
        return Colors.red;
      case NotificationType.registrationConfirmed:
        return Colors.green;
      case NotificationType.registrationCancelled:
        return Colors.orange;
      case NotificationType.noteUploaded:
        return Colors.teal;
      case NotificationType.clubAnnouncement:
        return Colors.indigo;
      case NotificationType.eventStartingSoon:
        return Colors.deepOrange;
      case NotificationType.system:
        return Colors.grey;
    }
  }

  Future<bool?> _showClearConfirmation() {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Builder(builder: (context) {
          final tokens = context.tokens;
          return Text('Clear All Notifications',
              style: tokens.bodyLarge.copyWith(fontWeight: FontWeight.w600));
        }),
        content: Text(
          'Are you sure you want to delete all notifications? This action cannot be undone.',
          style: context.tokens.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );
  }
}
