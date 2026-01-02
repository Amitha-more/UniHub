import 'package:flutter/material.dart';
import 'faculty_contact.dart';
import 'clubs_screen.dart';
import 'sgpa_calculator.dart';
import 'notification_settings_screen.dart';
import 'lost_found_screen.dart';
import 'notes_screen.dart';
import '../theme/app_theme.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Define the list of items for clarity
    final List<Map<String, dynamic>> moreScreenItems = [
      {
        'icon': Icons.notifications_outlined,
        'title': 'Notification Settings',
        'onTap': () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) => const NotificationSettingsScreen()),
            ),
      },
      {
        'icon': Icons.book_outlined,
        'title': 'Notes',
        'onTap': () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const NotesScreen()),
            ),
      },
      {
        'icon': Icons
            .label_outline, // Using outline icons for a potentially cleaner look
        'title': 'Lost & Found',
        'onTap': () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const LostFoundScreen()),
            ),
      },
      {
        'icon': Icons.groups_outlined,
        'title': 'Clubs',
        'onTap': () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ClubsScreen()),
            ),
      },
      {
        'icon': Icons.calculate_outlined,
        'title': 'SGPA Calculator',
        'onTap': () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const SGPACalculator()),
            ),
      },
      {
        'icon': Icons.contact_mail_outlined,
        'title': 'Faculty Contact',
        'onTap': () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) => const FacultyContactScreen()),
            ),
      },
    ];

    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        scrolledUnderElevation: 0,
        backgroundColor:
            theme.appBarTheme.backgroundColor ?? theme.colorScheme.surface,
        title: Builder(builder: (context) {
          final tokens = context.tokens;
          return Text(
            'More',
            style: tokens.headingXL.copyWith(
              fontWeight: FontWeight.w300,
              color: theme.colorScheme.onSurface,
            ),
          );
        }),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: moreScreenItems.length,
        separatorBuilder: (context, index) =>
            const SizedBox(height: 10), // Space between cards
        itemBuilder: (context, index) {
          final item = moreScreenItems[index];
          final isDark = theme.brightness == Brightness.dark;
          return Card(
            elevation: isDark ? 8 : 2,
            shadowColor: isDark ? Colors.white.withOpacity(0.3) : null,
            margin: const EdgeInsets.symmetric(vertical: 5),
            child: ListTile(
              leading: Icon(
                item['icon'] as IconData,
                color: theme.colorScheme.primary,
                size: 28,
              ),
              title: Builder(builder: (context) {
                final tokens = context.tokens;
                return Text(
                  item['title'] as String,
                  style: tokens.bodyLarge.copyWith(
                    fontWeight: FontWeight.w500,
                    color: theme.colorScheme.onSurface,
                  ),
                );
              }),
              trailing: Icon(
                Icons.arrow_forward_ios,
                color: theme.colorScheme.onSurface.withOpacity(0.5),
                size: 16,
              ),
              onTap: item['onTap'] as void Function(),
            ),
          );
        },
      ),
    );
  }
}
