import 'dart:io';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../models/club.dart';
import '../services/club_service.dart';

class ClubCreateEditScreen extends StatefulWidget {
  final Club? club;

  const ClubCreateEditScreen({super.key, this.club});

  @override
  State<ClubCreateEditScreen> createState() => _ClubCreateEditScreenState();
}

class _ClubCreateEditScreenState extends State<ClubCreateEditScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _categoryController = TextEditingController();

  File? _pickedImageFile;
  String? _currentLogoUrl; // Stores the existing logo URL when editing

  bool _isLoading = false;
  String? _error;
  String? _currentUserId;

  final ClubService _clubService = ClubService();
  final ImagePicker _picker = ImagePicker();

  bool get _isEditMode => widget.club != null;

  @override
  void initState() {
    super.initState();
    _currentUserId = FirebaseAuth.instance.currentUser?.uid;

    if (_isEditMode && widget.club != null) {
      _nameController.text = widget.club!.name;
      _descriptionController.text = widget.club!.description;
      _categoryController.text = widget.club!.category;
      _currentLogoUrl = widget.club!.logoUrl;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _categoryController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    if (!canPerformAction) return;
    try {
      final pickedFile = await _picker.pickImage(
        source: source,
        maxWidth: 800, // Optional: Resize image
        imageQuality: 85, // Optional: Compress image
      );

      if (pickedFile != null) {
        setState(() {
          _pickedImageFile = File(pickedFile.path);
          // _currentLogoUrl = null; // Clear existing URL if new image is picked (optional, handled by _pickedImageFile taking precedence)
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = "Failed to pick image: $e");
      }
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    if (_currentUserId == null) {
      setState(() => _error = 'You must be logged in.');
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    String? finalLogoUrl = _currentLogoUrl;

    try {
      if (_pickedImageFile != null) {
        // Upload new image
        final storageRef = FirebaseStorage.instance
            .ref()
            .child('club_logos')
            .child(
                '${_currentUserId}_${DateTime.now().millisecondsSinceEpoch}');

        final UploadTask uploadTask = storageRef.putFile(_pickedImageFile!);
        final TaskSnapshot snapshot = await uploadTask;
        finalLogoUrl = await snapshot.ref.getDownloadURL();
      }

      final clubData = Club(
        id: _isEditMode
            ? widget.club!.id
            : '', // Service will generate ID if new
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim(),
        logoUrl: finalLogoUrl,
        category: _categoryController.text.trim(),
        members: _isEditMode ? widget.club!.members : [_currentUserId!],
        admins: _isEditMode ? widget.club!.admins : [_currentUserId!],
        joinRequests: _isEditMode ? widget.club!.joinRequests : [],
        createdAt: _isEditMode ? widget.club!.createdAt : DateTime.now(),
        // Ensure all fields from your Club model are covered
        // For example, if you added other fields like 'createdBy', 'updatedAt' etc.,
        // ensure they are initialized correctly here or in the service.
        // If your ClubService's createClub method sets `createdAt` and `id` automatically,
        // you might not need to pass them for new clubs here if `id` is empty.
      );

      if (_isEditMode) {
        if (!widget.club!.admins.contains(_currentUserId!)) {
          throw Exception('You do not have permission to edit this club.');
        }
        await _clubService.updateClub(clubData);
        if (mounted) Navigator.of(context).pop(clubData);
      } else {
        final String newClubId = await _clubService.createClub(clubData);
        if (mounted) {
          Navigator.of(context).pop(clubData.copyWith(id: newClubId));
        }
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  bool get canPerformAction {
    if (_isEditMode) {
      return widget.club != null &&
          _currentUserId != null &&
          widget.club!.admins.contains(_currentUserId!);
    } else {
      return _currentUserId != null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final String screenTitle = _isEditMode ? 'Edit Club' : 'Create New Club';
    final String buttonText = _isEditMode ? 'Save Changes' : 'Create Club';

    return Scaffold(
      appBar: AppBar(
        title: Text(screenTitle,
            style: GoogleFonts.oswald(fontWeight: FontWeight.bold)),
        elevation: 1,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                          labelText: 'Club Name',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.group_work)),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Required' : null,
                      enabled: canPerformAction,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _descriptionController,
                      decoration: const InputDecoration(
                          labelText: 'Description',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.description)),
                      maxLines: 4,
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Required' : null,
                      enabled: canPerformAction,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _categoryController,
                      decoration: const InputDecoration(
                          labelText: 'Category',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.category)),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Required' : null,
                      enabled: canPerformAction,
                    ),
                    const SizedBox(height: 20),
                    Text("Club Logo (Optional)",
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: Colors.grey[700])),
                    const SizedBox(height: 8),
                    Container(
                      height: 150,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade400),
                        borderRadius: BorderRadius.circular(8),
                        color: Colors.grey[50],
                      ),
                      child: Center(
                        child: _pickedImageFile != null
                            ? Image.file(_pickedImageFile!, fit: BoxFit.contain)
                            : (_currentLogoUrl != null &&
                                    _currentLogoUrl!.isNotEmpty)
                                ? CachedNetworkImage(
                                    imageUrl: _currentLogoUrl!,
                                    fit: BoxFit.contain,
                                    placeholder: (context, url) =>
                                        const CircularProgressIndicator(),
                                    errorWidget: (context, url, error) =>
                                        const Icon(Icons.error),
                                  )
                                : const Icon(Icons.image_search,
                                    size: 50, color: Colors.grey),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        ElevatedButton.icon(
                          icon: const Icon(Icons.photo_library),
                          label: const Text('From Gallery'),
                          onPressed: canPerformAction
                              ? () => _pickImage(ImageSource.gallery)
                              : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                Theme.of(context).colorScheme.primary,
                            foregroundColor:
                                Theme.of(context).colorScheme.onPrimary,
                          ),
                        ),
                        ElevatedButton.icon(
                          icon: const Icon(Icons.camera_alt),
                          label: const Text('Use Camera'),
                          onPressed: canPerformAction
                              ? () => _pickImage(ImageSource.camera)
                              : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                Theme.of(context).colorScheme.primary,
                            foregroundColor:
                                Theme.of(context).colorScheme.onPrimary,
                          ),
                        ),
                      ],
                    ),
                    if (_pickedImageFile != null ||
                        (_isEditMode && _currentLogoUrl != null))
                      TextButton.icon(
                        icon:
                            Icon(Icons.delete_outline, color: Colors.red[700]),
                        label: Text('Remove Logo',
                            style: TextStyle(color: Colors.red[700])),
                        onPressed: canPerformAction
                            ? () {
                                setState(() {
                                  _pickedImageFile = null;
                                  _currentLogoUrl =
                                      null; // This will effectively mark it for removal or set to null on update
                                });
                              }
                            : null,
                      ),
                    const SizedBox(height: 24),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12.0),
                        child: Text(_error!,
                            style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                                fontSize: 12),
                            textAlign: TextAlign.center),
                      ),
                    if (!canPerformAction &&
                        _currentUserId != null &&
                        _isEditMode)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12.0),
                        child: Text('Only administrators can edit this club.',
                            style: TextStyle(
                                color: Theme.of(context)
                                    .colorScheme
                                    .error
                                    .withOpacity(0.8)),
                            textAlign: TextAlign.center),
                      ),
                    if (_currentUserId == null)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12.0),
                        child: Text('You need to be logged in.',
                            style: TextStyle(
                                color: Theme.of(context)
                                    .colorScheme
                                    .error
                                    .withOpacity(0.8)),
                            textAlign: TextAlign.center),
                      ),
                    if (canPerformAction)
                      ElevatedButton.icon(
                        icon: Icon(_isEditMode
                            ? Icons.save_alt_outlined
                            : Icons.add_circle_outline),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          textStyle: GoogleFonts.lato(
                              fontSize: 18, fontWeight: FontWeight.bold),
                          backgroundColor: Theme.of(context).primaryColor,
                          foregroundColor:
                              Theme.of(context).colorScheme.onPrimary,
                        ),
                        onPressed: _isLoading ? null : _submit,
                        label: Text(buttonText),
                      ),
                  ],
                ),
              ),
            ),
    );
  }
}
