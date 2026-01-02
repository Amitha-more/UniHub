import 'package:flutter/material.dart';
import '../widgets/app_back_button.dart';
import '../theme/app_theme.dart';
import '../models/notification_preferences.dart';
import '../services/notification_service.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  final _notificationService = NotificationService();
  NotificationPreferences? _preferences;
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await _notificationService.getUserPreferences();
      if (mounted) {
        setState(() {
          _preferences = prefs;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading preferences: $e')),
        );
      }
    }
  }

  Future<void> _savePreferences() async {
    if (_preferences == null || _isSaving) return;

    setState(() => _isSaving = true);
    try {
      await _notificationService.updateUserPreferences(_preferences!);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✅ Preferences saved successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving preferences: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Widget _buildSwitchTile({
    required String title,
    required String subtitle,
    required bool value,
    required Function(bool) onChanged,
    IconData? icon,
  }) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: SwitchListTile(
        title: Builder(builder: (context) {
          final tokens = context.tokens;
          return Text(title,
              style: tokens.bodyLarge.copyWith(fontWeight: FontWeight.w500));
        }),
        subtitle: Builder(builder: (context) {
          final tokens = context.tokens;
          return Text(subtitle,
              style: tokens.bodySmall.copyWith(color: theme.hintColor));
        }),
        value: value,
        onChanged: onChanged,
        secondary: icon != null
            ? Icon(
                icon,
                color: theme.colorScheme.onSurface,
              )
            : null,
      ),
    );
  }

  Widget _buildQuietHoursSection() {
    if (_preferences == null) return const SizedBox.shrink();

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Builder(builder: (context) {
                  final tokens = context.tokens;
                  return Text('Quiet Hours',
                      style: tokens.headingSmall.copyWith(fontSize: 16));
                }),
                Switch(
                  value: _preferences!.quietHoursEnabled,
                  onChanged: (value) {
                    setState(() {
                      _preferences =
                          _preferences!.copyWith(quietHoursEnabled: value);
                    });
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            Builder(builder: (context) {
              final tokens = context.tokens;
              return Text('Suppress notifications during specified hours',
                  style: tokens.bodySmall
                      .copyWith(color: Theme.of(context).hintColor));
            }),
            if (_preferences!.quietHoursEnabled) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Builder(builder: (context) {
                          final tokens = context.tokens;
                          return Text('Start Time',
                              style: tokens.labelMedium
                                  .copyWith(fontWeight: FontWeight.w600));
                        }),
                        const SizedBox(height: 8),
                        InkWell(
                          onTap: () => _selectTime(context, true),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 12),
                            decoration: BoxDecoration(
                              border: Border.all(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .outlineVariant),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.access_time, size: 20),
                                const SizedBox(width: 8),
                                Builder(builder: (context) {
                                  final tokens = context.tokens;
                                  return Text(
                                    _formatHour(_preferences!.quietHoursStart),
                                    style: tokens.bodyMedium,
                                  );
                                }),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Builder(builder: (context) {
                          final tokens = context.tokens;
                          return Text('End Time',
                              style: tokens.labelMedium
                                  .copyWith(fontWeight: FontWeight.w600));
                        }),
                        const SizedBox(height: 8),
                        InkWell(
                          onTap: () => _selectTime(context, false),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 12),
                            decoration: BoxDecoration(
                              border: Border.all(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .outlineVariant),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.access_time, size: 20),
                                const SizedBox(width: 8),
                                Builder(builder: (context) {
                                  final tokens = context.tokens;
                                  return Text(
                                    _formatHour(_preferences!.quietHoursEnd),
                                    style: tokens.bodyMedium,
                                  );
                                }),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatHour(int hour) {
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    return '$displayHour:00 $period';
  }

  Future<void> _selectTime(BuildContext context, bool isStart) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: isStart
            ? _preferences!.quietHoursStart
            : _preferences!.quietHoursEnd,
        minute: 0,
      ),
    );

    if (picked != null) {
      setState(() {
        if (isStart) {
          _preferences = _preferences!.copyWith(quietHoursStart: picked.hour);
        } else {
          _preferences = _preferences!.copyWith(quietHoursEnd: picked.hour);
        }
      });
    }
  }

  Widget _buildReminderTimingsSection() {
    if (_preferences == null) return const SizedBox.shrink();

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Builder(builder: (context) {
              final tokens = context.tokens;
              return Text('Event Reminder Timings',
                  style: tokens.headingSmall.copyWith(fontSize: 16));
            }),
            const SizedBox(height: 8),
            Builder(builder: (context) {
              final tokens = context.tokens;
              return Text('When to remind you before events',
                  style: tokens.bodySmall
                      .copyWith(color: Theme.of(context).hintColor));
            }),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildTimingChip('15 min', 15),
                _buildTimingChip('30 min', 30),
                _buildTimingChip('1 hour', 60),
                _buildTimingChip('2 hours', 120),
                _buildTimingChip('1 day', 1440),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimingChip(String label, int minutes) {
    final isSelected = _preferences!.reminderTimings.contains(minutes);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return FilterChip(
      label: Builder(builder: (context) {
        final tokens = context.tokens;
        return Text(label,
            style: tokens.labelSmall.copyWith(
              color: isSelected
                  ? theme.colorScheme.onPrimary
                  : theme.colorScheme.onSurface,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            ));
      }),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          final timings = List<int>.from(_preferences!.reminderTimings);
          if (selected) {
            timings.add(minutes);
          } else {
            timings.remove(minutes);
          }
          timings.sort();
          _preferences = _preferences!.copyWith(reminderTimings: timings);
        });
      },
      selectedColor: theme.colorScheme.primary,
      backgroundColor: isDark ? theme.cardColor : null,
      checkmarkColor: theme.colorScheme.onPrimary,
      side: BorderSide(
        color: isSelected ? theme.colorScheme.primary : theme.dividerColor,
        width: 1.5,
      ),
    );
  }

  Widget _buildTestNotificationButton() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: OutlinedButton.icon(
        onPressed: () async {
          await _notificationService.sendTestNotification();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Test notification sent!')),
            );
          }
        },
        icon: const Icon(Icons.notifications_active),
        label: const Text('Send Test Notification'),
        style: OutlinedButton.styleFrom(
          foregroundColor: Theme.of(context).colorScheme.onSurface,
          side: BorderSide(
            color: Theme.of(context).colorScheme.outline,
            width: 1.5,
          ),
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Builder(builder: (context) {
          final tokens = context.tokens;
          return Text('Notification Settings',
              style: tokens.headingXL.copyWith(fontSize: 30));
        }),
        actions: [
          if (!_isLoading && _preferences != null)
            IconButton(
              icon: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check),
              onPressed: _isSaving ? null : _savePreferences,
              tooltip: 'Save',
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Builder(builder: (context) {
                      final tokens = context.tokens;
                      return Text('Event Notifications',
                          style: tokens.bodyLarge.copyWith(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withOpacity(0.7)));
                    }),
                  ),
                  _buildSwitchTile(
                    title: 'New Events',
                    subtitle:
                        'Get notified when new events are created (Opt-in)',
                    value: _preferences!.eventCreated,
                    onChanged: (value) {
                      setState(() {
                        _preferences =
                            _preferences!.copyWith(eventCreated: value);
                      });
                    },
                    icon: Icons.event,
                  ),
                  _buildSwitchTile(
                    title: 'Event Reminders',
                    subtitle: 'Remind me before events start',
                    value: _preferences!.eventReminder,
                    onChanged: (value) {
                      setState(() {
                        _preferences =
                            _preferences!.copyWith(eventReminder: value);
                      });
                    },
                    icon: Icons.alarm,
                  ),
                  _buildSwitchTile(
                    title: 'Event Updates',
                    subtitle: 'Notify when registered events are updated',
                    value: _preferences!.eventUpdated,
                    onChanged: (value) {
                      setState(() {
                        _preferences =
                            _preferences!.copyWith(eventUpdated: value);
                      });
                    },
                    icon: Icons.update,
                  ),
                  _buildSwitchTile(
                    title: 'Event Cancellations',
                    subtitle: 'Alert when events are cancelled',
                    value: _preferences!.eventCancelled,
                    onChanged: (value) {
                      setState(() {
                        _preferences =
                            _preferences!.copyWith(eventCancelled: value);
                      });
                    },
                    icon: Icons.cancel,
                  ),
                  _buildSwitchTile(
                    title: 'Event Starting Soon',
                    subtitle: 'Notify when events are about to start',
                    value: _preferences!.eventStartingSoon,
                    onChanged: (value) {
                      setState(() {
                        _preferences =
                            _preferences!.copyWith(eventStartingSoon: value);
                      });
                    },
                    icon: Icons.access_time,
                  ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Builder(builder: (context) {
                      final tokens = context.tokens;
                      return Text('Other Notifications',
                          style: tokens.bodyLarge.copyWith(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withOpacity(0.7)));
                    }),
                  ),
                  _buildSwitchTile(
                    title: 'Registration Confirmations',
                    subtitle: 'Confirm when you register for events',
                    value: _preferences!.registrationConfirmed,
                    onChanged: (value) {
                      setState(() {
                        _preferences = _preferences!
                            .copyWith(registrationConfirmed: value);
                      });
                    },
                    icon: Icons.check_circle,
                  ),
                  _buildSwitchTile(
                    title: 'New Notes',
                    subtitle: 'Alert when new study notes are uploaded',
                    value: _preferences!.noteUploaded,
                    onChanged: (value) {
                      setState(() {
                        _preferences =
                            _preferences!.copyWith(noteUploaded: value);
                      });
                    },
                    icon: Icons.note_add,
                  ),
                  _buildSwitchTile(
                    title: 'Club Announcements',
                    subtitle: 'Receive announcements from clubs',
                    value: _preferences!.clubAnnouncement,
                    onChanged: (value) {
                      setState(() {
                        _preferences =
                            _preferences!.copyWith(clubAnnouncement: value);
                      });
                    },
                    icon: Icons.campaign,
                  ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Builder(builder: (context) {
                      final tokens = context.tokens;
                      return Text('Reminder Settings',
                          style: tokens.bodyLarge.copyWith(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withOpacity(0.7)));
                    }),
                  ),
                  _buildReminderTimingsSection(),
                  _buildQuietHoursSection(),
                  const SizedBox(height: 16),
                  _buildTestNotificationButton(),
                  const SizedBox(height: 32),
                ],
              ),
            ),
    );
  }
}
