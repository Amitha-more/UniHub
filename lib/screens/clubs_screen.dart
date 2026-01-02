import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/club.dart';
import '../services/club_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../theme/app_theme.dart';
import 'club_create_edit_screen.dart';
import '../widgets/app_back_button.dart';
import '../widgets/shimmer_loading.dart';
import '../utils/page_transitions.dart';
import 'club_details_screen.dart';
import '../widgets/error_state_widget.dart';

import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import '../widgets/empty_state.dart';
import '../widgets/club_card.dart'; // New ClubCard widget

// Renamed to avoid conflict with the stream-based ClubDetailsScreen in club_details_screen.dart

class ClubsScreen extends StatefulWidget {
  const ClubsScreen({super.key});

  @override
  State<ClubsScreen> createState() => _ClubsScreenState();
}

class _ClubsScreenState extends State<ClubsScreen> {
  String? _currentUserId;
  bool _isAdminOfAnyClub = false;
  late Stream<List<Club>> _clubsStream;

  @override
  void initState() {
    super.initState();
    _currentUserId = FirebaseAuth.instance.currentUser?.uid;
    _clubsStream = ClubService().getAllClubsStream();
    _checkIfAdminOfAnyClub();
  }

  Future<void> _checkIfAdminOfAnyClub() async {
    if (_currentUserId == null) {
      return;
    }
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(_currentUserId)
          .get();
      final isAdmin =
          doc.exists ? (doc.data()?['isGlobalAdmin'] ?? false) as bool : false;
      if (mounted) {
        setState(() => _isAdminOfAnyClub = isAdmin);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Builder(builder: (context) {
          final tokens = context.tokens;
          return Text('Clubs', style: tokens.headingXL.copyWith(fontSize: 30));
        }),
        actions: [
          if (_isAdminOfAnyClub)
            IconButton(
              icon: const Icon(Icons.add_circle_outline),
              tooltip: 'Create Club',
              onPressed: () async {
                await Navigator.of(context).push(
                  SlideUpPageRoute(page: const ClubCreateEditScreen()),
                );
                setState(() {}); // Refresh after returning
              },
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: StreamBuilder<List<Club>>(
        stream: _clubsStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Padding(
              padding: const EdgeInsets.all(12.0),
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.85,
                ),
                itemCount: 6,
                itemBuilder: (context, index) => const ShimmerCard(
                  height: 200,
                  width: double.infinity,
                ),
              ),
            );
          }
          if (snapshot.hasError) {
            return ErrorStateWidget(
              message: 'Failed to load clubs',
              details: snapshot.error.toString(),
              onRetry: () => setState(() {}),
            );
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return EmptyState(
              title: 'No Clubs Yet',
              subtitle:
                  'Be the first to create a club and bring students together!',
              icon: Icons.groups_outlined,
              action: _isAdminOfAnyClub
                  ? ElevatedButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          SlideUpPageRoute(
                            page: const ClubCreateEditScreen(),
                          ),
                        );
                      },
                      child: const Text('Create Club'),
                    )
                  : null,
            );
          }

          final clubs = snapshot.data!;
          return AnimationLimiter(
            child: GridView.builder(
              padding: const EdgeInsets.all(12),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.85,
              ),
              itemCount: clubs.length,
              itemBuilder: (context, index) {
                final club = clubs[index];
                return AnimationConfiguration.staggeredGrid(
                  position: index,
                  duration: const Duration(milliseconds: 375),
                  columnCount: 2,
                  child: ScaleAnimation(
                    child: FadeInAnimation(
                      child: ClubCard(
                        club: club,
                        onTap: () {
                          Navigator.of(context).push(
                            SlideUpPageRoute(
                                page: ClubDetailsScreen(clubId: club.id)),
                          );
                        },
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
      floatingActionButton: null,
    );
  }
}
