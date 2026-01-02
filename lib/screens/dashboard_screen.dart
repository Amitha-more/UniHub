import 'package:flutter/material.dart';
import 'package:unihub_frontend/screens/modern_home_screen.dart';
import 'package:unihub_frontend/screens/events_screen.dart';
import 'package:unihub_frontend/screens/clubs_screen.dart';

import 'package:unihub_frontend/screens/profile_screen.dart';
import 'package:unihub_frontend/screens/more_screen.dart';
import '../widgets/glass_bottom_nav.dart';
import '../widgets/offline_banner.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedIndex = 0;

  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _screens = [
      const ModernHomeScreen(),
      const EventsScreen(),
      const ClubsScreen(),
      const MoreScreen(),
      const ProfileScreen(),
    ];
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true, // Critical for glass effect
      body: Stack(
        children: [
          // Content
          IndexedStack(
            index: _selectedIndex,
            children: _screens,
          ),

          // Offline Banner
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: OfflineBanner(),
          ),

          // Floating Glass Nav Bar
          Align(
            alignment: Alignment.bottomCenter,
            child: GlassBottomNavBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: _onItemTapped,
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home),
                  label: 'Home',
                ),
                NavigationDestination(
                  icon: Icon(Icons.calendar_today_outlined),
                  selectedIcon: Icon(Icons.calendar_today),
                  label: 'Events',
                ),
                NavigationDestination(
                  icon: Icon(Icons.groups_outlined),
                  selectedIcon: Icon(Icons.groups),
                  label: 'Clubs',
                ),
                NavigationDestination(
                  icon: Icon(Icons.grid_view),
                  selectedIcon: Icon(Icons.grid_view_rounded),
                  label: 'More',
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_outline),
                  selectedIcon: Icon(Icons.person),
                  label: 'Profile',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
