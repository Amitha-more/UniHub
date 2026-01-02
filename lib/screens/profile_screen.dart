import 'package:flutter/material.dart';
import '../widgets/app_back_button.dart';
import '../widgets/shimmer_loading.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'dashboard_screen.dart';
import 'notification_settings_screen.dart';

import '../services/user_service.dart';
import 'package:google_fonts/google_fonts.dart'; // Added for Retro styling

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  final _formKey = GlobalKey<FormState>();
  bool isLoading = true;
  bool isEditing = false;
  bool isFirstTime = false;

  // Text editing controllers
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _branchController = TextEditingController();
  String? email;

  @override
  void initState() {
    super.initState();
    fetchProfileData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _branchController.dispose();
    super.dispose();
  }

  Future<void> fetchProfileData() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        email = user.email;

        final userData = await UserService().getUserProfile();

        if (!mounted) return;

        if (userData != null) {
          setState(() {
            _nameController.text = userData['name'] ?? '';
            _phoneController.text = userData['phone'] ?? '';
            _branchController.text = userData['branch'] ?? '';
            isFirstTime = false;
            isLoading = false;
          });
        } else {
          setState(() {
            isFirstTime = true;
            isEditing = true;
            isLoading = false;
          });
        }
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $error')),
      );
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      isLoading = true;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await UserService().updateUserProfile(
          name: _nameController.text.trim(),
          phone: _phoneController.text.trim(),
          branch: _branchController.text.trim(),
          email: email,
        );

        if (!mounted) return;

        setState(() {
          isEditing = false;
          isFirstTime = false;
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Profile updated successfully')),
          );
        }
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error updating profile: $error')),
      );
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required String? Function(String?) validator,
    TextInputType? keyboardType,
    bool readOnly = false,
  }) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: GoogleFonts.jersey10(
              fontSize: 18,
              color: theme.colorScheme.primary,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: controller,
            readOnly: !isEditing || readOnly,
            style: GoogleFonts.robotoMono(
              fontSize: 14,
              color: theme.colorScheme.onSurface,
            ),
            decoration: InputDecoration(
              hintText: 'Enter $label',
              hintStyle: GoogleFonts.robotoMono(color: theme.hintColor),
              filled: true,
              fillColor: theme.cardColor,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: theme.colorScheme.outline.withOpacity(0.2),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: theme.colorScheme.outline.withOpacity(0.2),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: theme.colorScheme.primary,
                  width: 1.5,
                ),
              ),
            ),
            validator: validator,
            keyboardType: keyboardType,
          ),
        ],
      ),
    );
  }

  Widget _buildProfileField(String label, String value) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.colorScheme.outline.withOpacity(0.1),
        ),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor.withOpacity(0.05),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label.toUpperCase(),
            style: GoogleFonts.jersey10(
              fontSize: 16,
              color: theme.colorScheme.primary,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: GoogleFonts.robotoMono(
              fontSize: 15,
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileView() {
    return Column(
      children: [
        const SizedBox(height: 20),
        // Profile Avatar
        Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Theme.of(context).cardColor,
            border: Border.all(
                color: Theme.of(context).colorScheme.primary.withOpacity(0.5),
                width: 2),
            boxShadow: [
              BoxShadow(
                color: Theme.of(context).colorScheme.primary.withOpacity(0.2),
                blurRadius: 20,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Center(
            child: Text(
              _nameController.text.isNotEmpty
                  ? _nameController.text[0].toUpperCase()
                  : '?',
              style: GoogleFonts.jersey10(
                fontSize: 60,
                fontWeight: FontWeight.normal,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
        ),
        const SizedBox(height: 32),

        // Profile Fields
        _buildProfileField('Name', _nameController.text),
        _buildProfileField('Email', email ?? ''),
        _buildProfileField('Phone Number', _phoneController.text),
        _buildProfileField('Branch', _branchController.text),
        const SizedBox(height: 32),

        // Notification Settings Button
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const NotificationSettingsScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.notifications_outlined),
              label: Text(
                "NOTIFICATION SETTINGS",
                style: GoogleFonts.jersey10(
                  fontSize: 18,
                  fontWeight: FontWeight.normal,
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.onSurface,
                side: BorderSide(
                    color: Theme.of(context).colorScheme.onSurface, width: 1.5),
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Logout Button
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                FirebaseAuth.instance.signOut().then((_) {
                  if (!mounted) return;
                  Navigator.pushNamedAndRemoveUntil(
                      context, '/login', (route) => false);
                });
              },
              icon: const Icon(Icons.logout),
              label: Text(
                "LOG OUT",
                style: GoogleFonts.jersey10(
                  fontSize: 18,
                  color: Theme.of(context).colorScheme.onPrimary,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.primary,
                foregroundColor: Theme.of(context).colorScheme.onPrimary,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30)),
                elevation: 2,
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // Must call super for AutomaticKeepAliveClientMixin
    return Scaffold(
      appBar: AppBar(
        leading: AppBackButton(
          onPressed: () {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (context) => const DashboardScreen()),
            );
          },
        ),
        title: Text(
          'PROFILE',
          style: GoogleFonts.jersey10(
            fontSize: 32,
            fontWeight: FontWeight.normal,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        elevation: 0,
        scrolledUnderElevation: 0,
        actions: [
          if (!isFirstTime)
            IconButton(
              icon: Icon(
                isEditing ? Icons.save : Icons.edit,
              ),
              onPressed: () {
                if (isEditing) {
                  saveProfile();
                } else {
                  setState(() {
                    isEditing = true;
                  });
                }
              },
            ),
        ],
      ),
      body: isLoading
          ? const SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(height: 16),
                  // Avatar placeholder
                  Center(
                    child: ShimmerLoading(
                      width: 96,
                      height: 96,
                      borderRadius: BorderRadius.all(Radius.circular(48)),
                    ),
                  ),
                  SizedBox(height: 24),
                  // Name field placeholder
                  ShimmerLoading(width: double.infinity, height: 18),
                  SizedBox(height: 12),
                  // Email field placeholder
                  ShimmerLoading(width: double.infinity, height: 18),
                  SizedBox(height: 12),
                  // Phone field placeholder
                  ShimmerLoading(width: double.infinity, height: 18),
                  SizedBox(height: 12),
                  // Branch field placeholder
                  ShimmerLoading(width: double.infinity, height: 18),
                  SizedBox(height: 24),
                  // Save button placeholder
                  ShimmerLoading(
                      width: double.infinity,
                      height: 48,
                      borderRadius: BorderRadius.all(Radius.circular(12))),
                ],
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
              child: isEditing || isFirstTime
                  ? Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (isFirstTime)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 24),
                              child: Text(
                                'Please complete your profile to continue',
                                style: GoogleFonts.robotoMono(
                                  fontSize: 14,
                                  color:
                                      Theme.of(context).colorScheme.onSurface,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          _buildTextField(
                            label: 'Name',
                            controller: _nameController,
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter your name';
                              }
                              return null;
                            },
                          ),
                          _buildTextField(
                            label: 'Email',
                            controller: TextEditingController(text: email),
                            validator: (value) => null,
                            readOnly: true,
                          ),
                          _buildTextField(
                            label: 'Phone Number',
                            controller: _phoneController,
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter your phone number';
                              }
                              if (value.length != 10) {
                                return 'Please enter a valid 10-digit phone number';
                              }
                              return null;
                            },
                            keyboardType: TextInputType.phone,
                          ),
                          _buildTextField(
                            label: 'Branch',
                            controller: _branchController,
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter your branch';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 24),
                          ElevatedButton(
                            onPressed: saveProfile,
                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                                  Theme.of(context).colorScheme.primary,
                              foregroundColor:
                                  Theme.of(context).colorScheme.onPrimary,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Builder(builder: (context) {
                              return Text(
                                  isFirstTime
                                      ? 'COMPLETE PROFILE'
                                      : 'SAVE CHANGES',
                                  style: GoogleFonts.jersey10(
                                    fontSize: 18,
                                    color:
                                        Theme.of(context).colorScheme.onPrimary,
                                  ));
                            }),
                          ),
                        ],
                      ),
                    )
                  : _buildProfileView(),
            ),
    );
  }
}
