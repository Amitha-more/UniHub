import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../widgets/app_back_button.dart';
import 'dart:async';
import 'package:permission_handler/permission_handler.dart';
import 'dart:io';
import '../services/note_service.dart';
import '../models/note.dart';
import '../models/report.dart';
import '../widgets/shimmer_loading.dart';
import '../services/navigation_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/file_service.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import '../widgets/empty_state.dart';

class NotesScreen extends StatefulWidget {
  final VoidCallback? onBackAtRoot;

  const NotesScreen({super.key, this.onBackAtRoot});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen>
    with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  late TabController _tabController;
  final NoteService _noteService = NoteService();

  // Upload tab controllers
  final _titleController = TextEditingController();
  final _subjectController = TextEditingController();
  final _tagsController = TextEditingController();
  File? _selectedFile;
  bool _isUploading = false;
  double _uploadProgress = 0.0;

  // Browse tab state
  final _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _searchFocusNode = FocusNode();
  String? _selectedSubject;
  List<String> _selectedTags = [];
  List<Note> _notes = [];
  List<Note> _recommendedNotes = [];
  bool _isLoading = false;
  bool _showRecommendations = false;
  String _sortBy = 'recent';
  // Controls whether the user has actively triggered a search
  bool _hasSearched = false;
  // Pagination
  DocumentSnapshot? _lastDocument;
  bool _hasMoreResults = true;
  bool _isLoadingMore = false;
  static const int _pageSize = 20;

  List<String> _availableSubjects = [];
  List<String> _popularTags = [];
  // Search suggestions
  List<String> _searchSuggestions = [];
  bool _showSuggestions = false;
  Timer? _debounce;
  // Recent searches (in-memory)
  final List<String> _recentSearches = [];

  // Download state
  final Map<String, bool> _downloadingNotes = {};
  final Map<String, double> _downloadProgress = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_onTabChanged);
    _scrollController.addListener(_onScroll);
    _loadInitialData();
    _requestPermissions();
  }

  void _onScroll() {
    if (!mounted) return;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      // Near bottom, load more if available
      if (!_isLoadingMore &&
          _hasMoreResults &&
          _hasSearched &&
          !_showRecommendations) {
        _loadMoreResults();
      }
    }
  }

  Future<void> _requestPermissions() async {
    await Permission.storage.request();
    if (Platform.isAndroid) {
      await Permission.manageExternalStorage.request();
    }
  }

  void _onTabChanged() {
    if (!mounted) return;
    // Unfocus keyboard when switching tabs to prevent lag
    _searchFocusNode.unfocus();
    // Don't auto-load results when switching to Browse.
    // We'll only show results after user searches or asks for recommendations.
  }

  Future<void> _loadInitialData() async {
    try {
      final subjects = await _noteService.getSubjects();
      final tags = await _noteService.getPopularTags();

      if (mounted) {
        setState(() {
          _availableSubjects = subjects;
          _popularTags = tags;
        });
      }
    } catch (e) {
      // Handle error silently
    }
  }

  Future<void> _searchNotes() async {
    if (_isLoading) return;

    final query = _searchController.text.trim();
    if (query.isEmpty && _selectedSubject == null && _selectedTags.isEmpty) {
      return;
    }

    print(
        '🔍 SEARCH: Starting search with query="$query", subject=$_selectedSubject, tags=$_selectedTags');

    setState(() {
      _isLoading = true;
      _notes = [];
      _recommendedNotes = [];
      _showRecommendations = false;
      _hasSearched = true;
      _lastDocument = null; // Reset pagination
      _hasMoreResults = true;
    });

    try {
      // Use paginated search
      print('🔍 SEARCH: Calling searchNotesWithBranchFilterPaginated...');
      final result = await _noteService.searchNotesWithBranchFilterPaginated(
        query: query.isNotEmpty ? query : null,
        subject: _selectedSubject,
        tags: _selectedTags,
        limit: _pageSize,
      );

      print(
          '🔍 SEARCH: Got ${result.items.length} results, hasMore=${result.hasMore}');

      if (mounted) {
        setState(() {
          _notes = result.items;
          _lastDocument = result.lastDocument;
          _hasMoreResults = result.hasMore;
          _isLoading = false;
          // Update recent searches (keep max 5)
          if (query.isNotEmpty) {
            _recentSearches.remove(query);
            _recentSearches.insert(0, query);
            if (_recentSearches.length > 5) {
              _recentSearches.removeLast();
            }
          }
          // Hide suggestions on commit
          _showSuggestions = false;
          _searchSuggestions.clear();
        });
      }
    } catch (e) {
      print('🔍 SEARCH ERROR: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        _showErrorSnackBar(
            'Search failed: ${e.toString().replaceAll('Exception: ', '')}');
      }
    }
  }

  void _onSearchTextChanged(String value) {
    // Debounce to limit API calls
    _debounce?.cancel();
    if (value.trim().isEmpty) {
      setState(() {
        _showSuggestions = false;
        _searchSuggestions = [];
      });
      return;
    }

    // Live Search: Trigger search after 600ms of inactivity
    _debounce = Timer(const Duration(milliseconds: 600), () {
      _searchNotes();
    });
  }

  void _applySuggestion(String text) {
    _searchController.text = text;
    _showSuggestions = false;
    _searchSuggestions.clear();
    _searchNotes();
  }

  Future<void> _loadMoreResults() async {
    if (_isLoadingMore || !_hasMoreResults || _lastDocument == null) return;

    setState(() {
      _isLoadingMore = true;
    });

    try {
      final query = _searchController.text.trim();
      final result = await _noteService.searchNotesWithBranchFilterPaginated(
        query: query.isNotEmpty ? query : null,
        subject: _selectedSubject,
        tags: _selectedTags,
        startAfter: _lastDocument,
        limit: _pageSize,
      );

      if (mounted) {
        setState(() {
          _notes.addAll(result.items);
          _lastDocument = result.lastDocument;
          _hasMoreResults = result.hasMore;
          _isLoadingMore = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingMore = false;
        });
        _showErrorSnackBar(
            'Failed to load more: ${e.toString().replaceAll('Exception: ', '')}');
      }
    }
  }

  Future<void> _getRecommendations() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      _showRecommendations = true;
      _recommendedNotes = [];
      _hasSearched = false; // switch to recommendations mode
    });

    try {
      final recommendations = await _noteService.getRecommendations(
        subject: _selectedSubject,
        tags: _selectedTags,
        limit: 10,
      );

      if (mounted) {
        setState(() {
          _recommendedNotes = recommendations;
          _isLoading = false;
        });

        if (recommendations.isEmpty) {
          _showErrorSnackBar(
              'No personalized recommendations found for your branch. Try adjusting filters.');
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _showRecommendations = false; // Go back to search mode
        });
        _showErrorSnackBar(
            'Could not load personalized recommendations: ${e.toString().replaceAll('Exception: ', '')}');
      }
    }
  }

  Future<void> _pickFile() async {
    try {
      final file = await FileService().pickFile();

      if (file != null) {
        setState(() {
          _selectedFile = file;
        });
      }
    } catch (e) {
      _showErrorSnackBar('Failed to pick file: $e');
    }
  }

  Future<void> _uploadNote() async {
    if (_titleController.text.trim().isEmpty ||
        _subjectController.text.trim().isEmpty ||
        _selectedFile == null) {
      _showErrorSnackBar('Please fill all required fields and select a file');
      return;
    }

    setState(() {
      _isUploading = true;
      _uploadProgress = 0.0;
    });

    try {
      final tags = _tagsController.text
          .split(',')
          .map((tag) => tag.trim())
          .where((tag) => tag.isNotEmpty)
          .toList();

      await _noteService.uploadNoteWithProgress(
        title: _titleController.text.trim(),
        subject: _subjectController.text.trim(),
        tags: tags,
        file: _selectedFile!,
        onProgress: (progress) {
          setState(() {
            _uploadProgress = progress;
          });
        },
      );

      // Clear form
      _titleController.clear();
      _subjectController.clear();
      _tagsController.clear();
      setState(() {
        _selectedFile = null;
        _isUploading = false;
        _uploadProgress = 0.0;
      });

      _showSuccessSnackBar('Note uploaded successfully!');
    } catch (e) {
      setState(() {
        _isUploading = false;
        _uploadProgress = 0.0;
      });
      _showErrorSnackBar('Upload failed: $e');
    }
  }

  Future<void> _downloadAndSaveNote(Note note) async {
    try {
      if (note.fileUrl.isEmpty) {
        _showErrorSnackBar('File URL not available');
        return;
      }

      if (_downloadingNotes[note.id] == true) {
        _showErrorSnackBar('Download already in progress');
        return;
      }

      setState(() {
        _downloadingNotes[note.id] = true;
        _downloadProgress[note.id] = 0.0;
      });

      _showSuccessSnackBar('Starting download...');

      try {
        final timestamp = DateTime.now().millisecondsSinceEpoch;
        final extension = FileService().getFileExtension(note.fileType);
        final safeTitle = FileService().sanitizeFileName(note.title);
        final fileName = '${safeTitle}_$timestamp.$extension';

        final file = await FileService().downloadFile(
          url: note.fileUrl,
          fileName: fileName,
          onProgress: (progress) {
            if (mounted) {
              setState(() {
                _downloadProgress[note.id] = progress;
              });
            }
          },
        );

        if (mounted) {
          setState(() {
            _downloadingNotes[note.id] = false;
            _downloadProgress.remove(note.id);
          });

          _showSuccessSnackBar('File downloaded successfully: $fileName');

          // Record interaction
          await _noteService.recordInteraction(note.id, 'download',
              subject: note.subject);

          // Try to open
          final opened = await FileService().openFile(file.path);
          if (opened) {
            _showSuccessSnackBar('File opened successfully');
          } else {
            _showSuccessSnackBar(
                'File downloaded but could not open automatically');
          }
        }
      } catch (e) {
        if (mounted) {
          setState(() {
            _downloadingNotes[note.id] = false;
            _downloadProgress.remove(note.id);
          });
          _showErrorSnackBar(e.toString().replaceAll('Exception: ', ''));
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _downloadingNotes[note.id] = false;
          _downloadProgress.remove(note.id);
        });
        _showErrorSnackBar('Download failed: $e');
      }
    }
  }

  Future<void> _openInBrowser(Note note) async {
    try {
      if (note.fileUrl.isEmpty) {
        _showErrorSnackBar('File URL not available');
        return;
      }

      final launched = await FileService().openUrl(note.fileUrl);

      if (launched) {
        await _noteService.recordInteraction(note.id, 'view',
            subject: note.subject);
        _showSuccessSnackBar('Opening file...');
      } else {
        _showErrorSnackBar('Could not open file. Try downloading instead.');
      }
    } catch (e) {
      _showErrorSnackBar('Failed to open file: $e');
    }
  }

  void _clearFilters() {
    setState(() {
      _selectedSubject = null;
      _selectedTags = [];
      _searchController.clear();
      // Clear any existing results and reset state so nothing shows until user searches
      _notes = [];
      _recommendedNotes = [];
      _showRecommendations = false;
      _hasSearched = false;
      _hasMoreResults = true;
    });
  }

  Future<void> _showReportDialog(Note note) async {
    String? selectedReason;
    final detailsController = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Report Note'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Reporting: ${note.title}',
                  style: TextStyle(
                    fontSize: 14,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Select reason:',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                ...ReportReason.all.map((reason) => RadioListTile<String>(
                      title: Text(reason, style: const TextStyle(fontSize: 14)),
                      value: reason,
                      groupValue: selectedReason,
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      onChanged: (value) {
                        setState(() {
                          selectedReason = value;
                        });
                      },
                    )),
                const SizedBox(height: 12),
                TextField(
                  controller: detailsController,
                  decoration: InputDecoration(
                    labelText: 'Additional details (optional)',
                    hintText: 'Provide more context...',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    contentPadding: const EdgeInsets.all(12),
                  ),
                  maxLines: 3,
                  maxLength: 200,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: selectedReason == null
                  ? null
                  : () async {
                      try {
                        await _noteService.reportNote(
                          noteId: note.id,
                          reason: selectedReason!,
                          details: detailsController.text.trim().isEmpty
                              ? null
                              : detailsController.text.trim(),
                        );
                        if (context.mounted) {
                          Navigator.pop(context, true);
                        }
                      } catch (e) {
                        if (context.mounted) {
                          Navigator.pop(context, false);
                          _showErrorSnackBar(
                              e.toString().replaceAll('Exception: ', ''));
                        }
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error,
                foregroundColor: Theme.of(context).colorScheme.onError,
              ),
              child: const Text('Submit Report'),
            ),
          ],
        ),
      ),
    );

    if (result == true && mounted) {
      // Show success message with option to hide
      _showReportSuccessDialog(note);
    }
  }

  Future<void> _showReportSuccessDialog(Note note) async {
    final hideNote = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.check_circle,
                color: Theme.of(context).colorScheme.primary, size: 28),
            const SizedBox(width: 12),
            const Text('Report Submitted'),
          ],
        ),
        content: const Text(
          'Thank you for helping keep our community safe.\n\n'
          'Would you like to hide this note from your view?',
          style: TextStyle(fontSize: 15),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('No, Keep Visible'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Theme.of(context).colorScheme.onPrimary,
            ),
            child: const Text('Yes, Hide It'),
          ),
        ],
      ),
    );

    if (hideNote == true && mounted) {
      try {
        await _noteService.hideNoteForUser(note.id);

        // Remove note from current display
        setState(() {
          _notes.removeWhere((n) => n.id == note.id);
          _recommendedNotes.removeWhere((n) => n.id == note.id);
        });

        _showSuccessSnackBar(
            'Note hidden successfully. You won\'t see it again.');
      } catch (e) {
        _showErrorSnackBar(
            'Failed to hide note: ${e.toString().replaceAll('Exception: ', '')}');
      }
    }
  }

  void _showErrorSnackBar(String message) {
    final ctx = NavigationService.navigatorKey.currentContext ?? context;
    ScaffoldMessenger.of(ctx).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(ctx).colorScheme.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showSuccessSnackBar(String message) {
    final ctx = NavigationService.navigatorKey.currentContext ?? context;
    ScaffoldMessenger.of(ctx).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(ctx).colorScheme.primary,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // Must call super for AutomaticKeepAliveClientMixin
    final theme = Theme.of(context);

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          // Clean up when actually popping
          _searchFocusNode.unfocus();
          _debounce?.cancel();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leading: AppBackButton(
            onPressed: _handleBackPressed,
          ),
          title: Text(
            'NOTES',
            style: GoogleFonts.oswald(
              fontWeight: FontWeight.bold,
              fontSize: 28,
              letterSpacing: 1.5,
            ),
          ),
          centerTitle: true,
          elevation: 0,
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(60),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color:
                    theme.colorScheme.surfaceContainerHighest.withOpacity(0.5),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: theme.colorScheme.outline.withOpacity(0.2),
                ),
              ),
              child: TabBar(
                controller: _tabController,
                indicatorSize: TabBarIndicatorSize.tab,
                indicator: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: theme.colorScheme.primary,
                  boxShadow: [
                    BoxShadow(
                      color: theme.colorScheme.primary.withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                labelColor: theme.colorScheme.onPrimary,
                unselectedLabelColor: theme.colorScheme.onSurfaceVariant,
                labelStyle: GoogleFonts.oswald(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  letterSpacing: 0.5,
                ),
                unselectedLabelStyle: GoogleFonts.oswald(
                  fontWeight: FontWeight.w500,
                  fontSize: 14,
                  letterSpacing: 0.5,
                ),
                dividerColor: Colors.transparent,
                padding: const EdgeInsets.all(4),
                tabs: const [
                  Tab(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.upload_file_outlined, size: 20),
                        SizedBox(width: 8),
                        Text('UPLOAD'),
                      ],
                    ),
                  ),
                  Tab(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.search, size: 20),
                        SizedBox(width: 8),
                        Text('BROWSE'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildUploadTab(),
            _buildBrowseTab(),
          ],
        ),
      ),
    );
  }

  void _handleBackPressed() async {
    // If this page can actually pop in the current navigator, pop it
    if (Navigator.of(context).canPop()) {
      _searchFocusNode.unfocus();
      _debounce?.cancel();
      Navigator.of(context).maybePop();
      return;
    }
    // Otherwise we're likely at the root (e.g., inside bottom navigation)
    // Ask Dashboard to switch tab if a handler is provided
    if (widget.onBackAtRoot != null) {
      widget.onBackAtRoot!();
      return;
    }
    // Fallback: no-op to avoid confusing dead button; optionally show a hint
  }

  Widget _buildUploadTab() {
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'UPLOAD NEW NOTE',
            style: GoogleFonts.oswald(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Share your knowledge with others',
            style: GoogleFonts.robotoMono(
              fontSize: 14,
              color: theme.hintColor,
            ),
          ),
          const SizedBox(height: 32),

          // Title Field
          _buildTextField(
            controller: _titleController,
            label: 'TITLE',
            hint: 'Enter note title',
            required: true,
          ),
          const SizedBox(height: 24),

          // Subject Field
          _buildTextField(
            controller: _subjectController,
            label: 'SUBJECT',
            hint: 'e.g., Computer Science, Mathematics',
            required: true,
          ),
          const SizedBox(height: 24),

          // Tags Field
          _buildTextField(
            controller: _tagsController,
            label: 'TAGS',
            hint: 'Enter tags separated by commas',
            maxLines: 2,
          ),
          const SizedBox(height: 32),

          // File Picker
          _buildFilePicker(),
          const SizedBox(height: 40),

          // Upload Progress
          if (_isUploading) ...[
            LinearProgressIndicator(
              value: _uploadProgress,
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
              valueColor:
                  AlwaysStoppedAnimation<Color>(theme.colorScheme.primary),
              minHeight: 6,
              borderRadius: BorderRadius.circular(3),
            ),
            const SizedBox(height: 12),
            Text(
              'UPLOADING... ${(_uploadProgress * 100).toStringAsFixed(1)}%',
              style: GoogleFonts.robotoMono(
                fontSize: 14,
                color: theme.hintColor,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 24),
          ],

          // Upload Button
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: _isUploading ? null : _uploadNote,
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: theme.colorScheme.onPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 4,
                shadowColor: theme.colorScheme.primary.withOpacity(0.4),
              ),
              child: _isUploading
                  ? SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        valueColor: AlwaysStoppedAnimation<Color>(
                            theme.colorScheme.onPrimary),
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.cloud_upload_outlined),
                        const SizedBox(width: 12),
                        Text(
                          'UPLOAD NOTE',
                          style: GoogleFonts.oswald(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBrowseTab() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      children: [
        // Search and Filters
        Container(
          color: isDark
              ? theme.scaffoldBackgroundColor
              : theme.colorScheme.surfaceContainerLowest,
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          child: Column(
            children: [
              // Search Bar + Suggestions
              Container(
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: theme.shadowColor.withOpacity(0.08),
                      blurRadius: 15,
                      offset: const Offset(0, 5),
                    ),
                  ],
                  border: Border.all(
                    color: theme.colorScheme.outline.withOpacity(0.1),
                  ),
                ),
                child: Column(
                  children: [
                    TextField(
                      controller: _searchController,
                      focusNode: _searchFocusNode,
                      textInputAction: TextInputAction.search,
                      style: GoogleFonts.roboto(fontSize: 16),
                      decoration: InputDecoration(
                        hintText: 'SEARCH NOTES...',
                        hintStyle: GoogleFonts.oswald(
                          color: theme.hintColor,
                          fontSize: 14,
                          letterSpacing: 1,
                        ),
                        prefixIcon: Icon(Icons.search, color: theme.hintColor),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, size: 20),
                                onPressed: () {
                                  setState(() {
                                    _searchController.clear();
                                    _showSuggestions = false;
                                    _searchSuggestions.clear();
                                  });
                                },
                                color: theme.hintColor,
                              )
                            : null,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                        filled: true,
                        fillColor: theme.cardColor,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 16),
                      ),
                      onSubmitted: (_) => _searchNotes(),
                      onChanged: (value) {
                        setState(() {}); // Rebuild to show/hide clear button
                        _onSearchTextChanged(value);
                      },
                    ),
                    if (_showSuggestions && _searchSuggestions.isNotEmpty)
                      Container(
                        decoration: BoxDecoration(
                          color: theme.cardColor,
                          borderRadius: const BorderRadius.vertical(
                              bottom: Radius.circular(16)),
                          border: Border(
                            top: BorderSide(color: theme.dividerColor),
                          ),
                        ),
                        constraints: const BoxConstraints(maxHeight: 240),
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: _searchSuggestions.length,
                          separatorBuilder: (_, __) =>
                              Divider(height: 1, color: theme.dividerColor),
                          itemBuilder: (context, index) {
                            final text = _searchSuggestions[index];
                            return ListTile(
                              dense: true,
                              leading: const Icon(Icons.history, size: 18),
                              title: Text(
                                text,
                                style: GoogleFonts.roboto(
                                    fontSize: 14, fontWeight: FontWeight.w500),
                              ),
                              onTap: () =>
                                  setState(() => _applySuggestion(text)),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Filter Row
              Row(
                children: [
                  // Subject Dropdown
                  Expanded(
                    child: _buildSubjectDropdown(),
                  ),
                  const SizedBox(width: 12),

                  // Sort Dropdown
                  Expanded(
                    child: _buildSortDropdown(),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Active Filters Chips
              if (_selectedSubject != null || _selectedTags.isNotEmpty)
                Container(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (_selectedSubject != null)
                        Chip(
                          label: Text(_selectedSubject!.toUpperCase()),
                          deleteIcon: const Icon(Icons.close, size: 16),
                          onDeleted: () {
                            setState(() {
                              _selectedSubject = null;
                            });
                          },
                          backgroundColor: theme.colorScheme.primary,
                          labelStyle: GoogleFonts.oswald(
                            color: theme.colorScheme.onPrimary,
                            fontSize: 12,
                            letterSpacing: 0.5,
                          ),
                          deleteIconColor: theme.colorScheme.onPrimary,
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8)),
                        ),
                      ..._selectedTags.map((tag) => Chip(
                            label: Text(tag.toUpperCase()),
                            deleteIcon: const Icon(Icons.close, size: 16),
                            onDeleted: () {
                              setState(() {
                                _selectedTags.remove(tag);
                              });
                            },
                            backgroundColor: theme.colorScheme.secondary,
                            labelStyle: GoogleFonts.oswald(
                              color: theme.colorScheme.onSecondary,
                              fontSize: 12,
                              letterSpacing: 0.5,
                            ),
                            deleteIconColor: theme.colorScheme.onSecondary,
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8)),
                          )),
                    ],
                  ),
                ),

              // Quick Action Chips (always visible)
              Row(
                children: [
                  Expanded(
                    child: ActionChip(
                      onPressed: _searchNotes,
                      avatar: Icon(Icons.search,
                          size: 18, color: theme.colorScheme.onPrimary),
                      label: Text('SEARCH',
                          style: GoogleFonts.oswald(
                              color: theme.colorScheme.onPrimary,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1)),
                      backgroundColor: theme.colorScheme.primary,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ActionChip(
                      onPressed: _getRecommendations,
                      avatar: Icon(Icons.auto_awesome,
                          size: 18, color: theme.colorScheme.onSurface),
                      label: Text('RECOMMEND',
                          style: GoogleFonts.oswald(
                              color: theme.colorScheme.onSurface,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1)),
                      backgroundColor: theme.cardColor,
                      side: BorderSide(
                          color: theme.colorScheme.outline, width: 1),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  if (_selectedSubject != null ||
                      _selectedTags.isNotEmpty ||
                      _searchController.text.isNotEmpty) ...[
                    const SizedBox(width: 12),
                    InkWell(
                      onTap: _clearFilters,
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.errorContainer,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.refresh,
                            size: 20,
                            color: theme.colorScheme.onErrorContainer),
                      ),
                    ),
                  ],
                ],
              ),

              // Popular tags selection
              if (_popularTags.isNotEmpty) ...[
                const SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 12),
                  child: Text(
                    'TRENDING TOPICS',
                    style: GoogleFonts.oswald(
                      fontSize: 14,
                      color: theme.hintColor,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1,
                    ),
                  ),
                ),
                SizedBox(
                  height: 36,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _popularTags.take(15).length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final tag = _popularTags[index];
                      final selected = _selectedTags.contains(tag);
                      return FilterChip(
                        label: Text(tag.toUpperCase()),
                        selected: selected,
                        onSelected: (value) {
                          setState(() {
                            if (value) {
                              _selectedTags.add(tag);
                            } else {
                              _selectedTags.remove(tag);
                            }
                          });
                        },
                        backgroundColor: theme.cardColor,
                        selectedColor: theme.colorScheme.primaryContainer,
                        checkmarkColor: theme.colorScheme.primary,
                        labelStyle: GoogleFonts.robotoMono(
                          color: selected
                              ? theme.colorScheme.primary
                              : theme.colorScheme.onSurfaceVariant,
                          fontSize: 12,
                          fontWeight:
                              selected ? FontWeight.w600 : FontWeight.normal,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: BorderSide(
                            color: selected
                                ? theme.colorScheme.primary.withOpacity(0.5)
                                : theme.dividerColor,
                          ),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        ),

        // Results
        Expanded(
          child: _buildResults(),
        ),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    bool required = false,
    int maxLines = 1,
  }) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: GoogleFonts.oswald(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.5,
              ),
            ),
            if (required)
              Text(
                ' *',
                style: TextStyle(color: theme.colorScheme.error),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: theme.shadowColor.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: TextField(
            controller: controller,
            maxLines: maxLines,
            style: GoogleFonts.roboto(fontSize: 16),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: GoogleFonts.roboto(color: theme.hintColor),
              filled: true,
              fillColor: theme.cardColor,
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
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 16,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFilePicker() {
    final theme = Theme.of(context);
    final hasFile = _selectedFile != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'FILE',
              style: GoogleFonts.oswald(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.5,
              ),
            ),
            Text(
              ' *',
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ],
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: _pickFile,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              border: Border.all(
                color: hasFile
                    ? theme.colorScheme.primary
                    : theme.colorScheme.outline.withOpacity(0.3),
                width: hasFile ? 1.5 : 1,
              ),
              borderRadius: BorderRadius.circular(16),
              color: hasFile
                  ? theme.colorScheme.primary.withOpacity(0.05)
                  : theme.colorScheme.surfaceContainerHighest.withOpacity(0.3),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: hasFile
                        ? theme.colorScheme.primary.withOpacity(0.1)
                        : theme.colorScheme.surface,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    hasFile ? Icons.check_circle_outline : Icons.cloud_upload,
                    size: 32,
                    color:
                        hasFile ? theme.colorScheme.primary : theme.hintColor,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  hasFile
                      ? _selectedFile!.path.split('/').last
                      : 'TAP TO SELECT FILE',
                  style: GoogleFonts.oswald(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: hasFile
                        ? theme.colorScheme.onSurface
                        : theme.colorScheme.onSurfaceVariant,
                    letterSpacing: 0.5,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  hasFile
                      ? 'Re-tap to change file'
                      : 'PDF, DOC, JPG • Max 50MB',
                  style: GoogleFonts.robotoMono(
                    fontSize: 12,
                    color: theme.hintColor,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSubjectDropdown() {
    return DropdownButtonFormField<String>(
      isExpanded: true,
      value: _selectedSubject,
      style: GoogleFonts.roboto(
        fontSize: 14,
        color: Theme.of(context).colorScheme.onSurface,
      ),
      decoration: InputDecoration(
        labelText: 'FILTER BY SUBJECT',
        labelStyle: GoogleFonts.oswald(
          fontSize: 12,
          letterSpacing: 0.5,
          color: Theme.of(context).hintColor,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        filled: true,
        fillColor: Theme.of(context).cardColor,
      ),
      icon: const Icon(Icons.arrow_drop_down, size: 24),
      items: [
        DropdownMenuItem<String>(
          value: null,
          child: Text(
            'ALL SUBJECTS',
            style: GoogleFonts.oswald(fontWeight: FontWeight.w500),
          ),
        ),
        ..._availableSubjects.map((subject) => DropdownMenuItem<String>(
              value: subject,
              child: Text(
                subject,
                overflow: TextOverflow.ellipsis,
              ),
            )),
      ],
      onChanged: (value) {
        setState(() {
          _selectedSubject = value;
        });
      },
    );
  }

  Widget _buildSortDropdown() {
    return DropdownButtonFormField<String>(
      isExpanded: true,
      value: _sortBy,
      style: GoogleFonts.roboto(
        fontSize: 14,
        color: Theme.of(context).colorScheme.onSurface,
      ),
      decoration: InputDecoration(
        labelText: 'SORT BY',
        labelStyle: GoogleFonts.oswald(
          fontSize: 12,
          letterSpacing: 0.5,
          color: Theme.of(context).hintColor,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        filled: true,
        fillColor: Theme.of(context).cardColor,
      ),
      icon: const Icon(Icons.sort, size: 20),
      items: const [
        DropdownMenuItem(value: 'recent', child: Text('MOST RECENT')),
        DropdownMenuItem(value: 'title', child: Text('TITLE A-Z')),
        DropdownMenuItem(value: 'subject', child: Text('SUBJECT')),
      ],
      onChanged: (value) {
        setState(() {
          _sortBy = value!;
        });
      },
    );
  }

  Widget _buildResults() {
    final theme = Theme.of(context);

    if (_isLoading) {
      return ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: 8,
        itemBuilder: (_, __) => const ShimmerListItem(),
      );
    }

    final displayNotes = _showRecommendations ? _recommendedNotes : _notes;

    // If the user hasn't searched or requested recommendations, show the empty guidance
    if (displayNotes.isEmpty || (!_showRecommendations && !_hasSearched)) {
      if (_showRecommendations) {
        return const EmptyState(
          icon: Icons.auto_awesome_outlined,
          title: 'NO RECOMMENDATIONS',
          subtitle:
              'Try different filters or search terms\nto find notes that match your interests',
        );
      } else {
        return EmptyState(
          icon: Icons.search,
          title: 'START DISCOVERING',
          subtitle:
              'Search for notes or get AI-powered\nrecommendations based on your branch',
          action: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer.withOpacity(0.3),
              borderRadius: BorderRadius.circular(16),
              border:
                  Border.all(color: theme.colorScheme.primary.withOpacity(0.3)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.lightbulb_outline,
                    color: theme.colorScheme.primary, size: 24),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    'Use filters and search to find specific notes, or tap RECOMMEND for personalized suggestions',
                    style: GoogleFonts.roboto(
                      fontSize: 14,
                      color: theme.colorScheme.onPrimaryContainer,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }
    }

    return Column(
      children: [
        // Results Header
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            color: theme.cardColor,
            border: Border(
              bottom: BorderSide(color: theme.dividerColor, width: 1),
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _showRecommendations
                      ? theme.colorScheme.secondaryContainer
                      : theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _showRecommendations ? Icons.auto_awesome : Icons.search,
                  color: _showRecommendations
                      ? theme.colorScheme.secondary
                      : theme.colorScheme.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _showRecommendations
                          ? 'RECOMMENDED FOR YOU'
                          : 'SEARCH RESULTS',
                      style: GoogleFonts.oswald(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        letterSpacing: 1,
                      ),
                    ),
                    Text(
                      '${displayNotes.length} ${displayNotes.length == 1 ? 'NOTE' : 'NOTES'} FOUND',
                      style: GoogleFonts.robotoMono(
                        fontSize: 12,
                        color: theme.hintColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Notes List
        Expanded(
          child: AnimationLimiter(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              itemCount: displayNotes.length + (_isLoadingMore ? 1 : 0),
              cacheExtent: 1000,
              itemBuilder: (context, index) {
                if (index == displayNotes.length) {
                  // Loading more indicator -> show a couple shimmer rows
                  return const Column(
                    children: [
                      ShimmerListItem(
                          padding: EdgeInsets.symmetric(
                              horizontal: 16, vertical: 6)),
                      ShimmerListItem(
                          padding: EdgeInsets.symmetric(
                              horizontal: 16, vertical: 6)),
                    ],
                  );
                }
                return AnimationConfiguration.staggeredList(
                  position: index,
                  duration: const Duration(milliseconds: 375),
                  child: SlideAnimation(
                    verticalOffset: 50.0,
                    child: FadeInAnimation(
                      child: RepaintBoundary(
                        key: ValueKey(displayNotes[index].id),
                        child: _buildNoteCard(displayNotes[index]),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNoteCard(Note note) {
    final theme = Theme.of(context);
    final isDownloading = _downloadingNotes[note.id] == true;
    final downloadProgress = _downloadProgress[note.id] ?? 0.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.colorScheme.outline.withOpacity(0.2),
        ),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            _noteService.recordInteraction(note.id, 'view',
                subject: note.subject);
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Row
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildHighlightedText(
                            note.title,
                            _searchController.text.trim(),
                            GoogleFonts.oswald(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              height: 1.3,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Icon(Icons.school_outlined,
                                  size: 14, color: theme.hintColor),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  note.subject.toUpperCase(),
                                  style: GoogleFonts.robotoMono(
                                    fontSize: 12,
                                    color: theme.hintColor,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    if (note.score != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: theme.colorScheme.primary.withOpacity(0.3),
                          ),
                        ),
                        child: Text(
                          '${(note.score! * 100).round()}% MATCH',
                          style: GoogleFonts.robotoMono(
                            color: theme.colorScheme.primary,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),

                // File Info
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color:
                            _getFileTypeColor(note.fileType).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color:
                              _getFileTypeColor(note.fileType).withOpacity(0.5),
                        ),
                      ),
                      child: Text(
                        note.fileType.toUpperCase(),
                        style: GoogleFonts.robotoMono(
                          fontSize: 11,
                          color: _getFileTypeColor(note.fileType),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '${note.fileSizeMB.toStringAsFixed(1)} MB',
                      style: GoogleFonts.robotoMono(
                        fontSize: 12,
                        color: theme.hintColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Tags
                if (note.tags.isNotEmpty)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: note.tags
                        .take(4)
                        .map((tag) => Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color:
                                    theme.colorScheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '#${tag.toUpperCase()}',
                                style: GoogleFonts.roboto(
                                  fontSize: 11,
                                  color: theme.colorScheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ))
                        .toList(),
                  ),
                if (note.tags.isNotEmpty) const SizedBox(height: 16),

                // Divider
                Divider(height: 1, color: theme.dividerColor.withOpacity(0.5)),
                const SizedBox(height: 12),

                // Download Progress (if downloading)
                if (isDownloading) ...[
                  LinearProgressIndicator(
                    value: downloadProgress,
                    backgroundColor: theme.colorScheme.surfaceContainerHighest,
                    valueColor: AlwaysStoppedAnimation<Color>(
                        theme.colorScheme.primary),
                    borderRadius: BorderRadius.circular(2),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'DOWNLOADING... ${(downloadProgress * 100).toStringAsFixed(0)}%',
                    style: GoogleFonts.robotoMono(
                      fontSize: 10,
                      color: theme.hintColor,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                // Footer
                Row(
                  children: [
                    CircleAvatar(
                      radius: 10,
                      backgroundColor: theme.colorScheme.primaryContainer,
                      child: Icon(Icons.person,
                          size: 12, color: theme.colorScheme.primary),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        note.uploaderName,
                        style: GoogleFonts.roboto(
                          fontSize: 12,
                          color: theme.colorScheme.onSurface,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    // Actions
                    Row(
                      children: [
                        // Report button
                        IconButton(
                          onPressed: () => _showReportDialog(note),
                          icon: const Icon(Icons.flag_outlined, size: 18),
                          color: theme.hintColor,
                          tooltip: 'Report',
                          constraints: const BoxConstraints(),
                          padding: const EdgeInsets.all(8),
                          style: IconButton.styleFrom(
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                        const SizedBox(width: 4),
                        // Open button
                        OutlinedButton(
                          onPressed: () => _openInBrowser(note),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: theme.colorScheme.primary,
                            side: BorderSide(
                                color:
                                    theme.colorScheme.primary.withOpacity(0.5)),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 0),
                            minimumSize: const Size(0, 32),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: Text(
                            'OPEN',
                            style: GoogleFonts.oswald(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Download button
                        FilledButton.tonal(
                          onPressed: isDownloading
                              ? null
                              : () => _downloadAndSaveNote(note),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 0),
                            minimumSize: const Size(0, 32),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: Icon(
                            isDownloading ? Icons.downloading : Icons.download,
                            size: 16,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Color _getFileTypeColor(String fileType) {
    final theme = Theme.of(context);
    switch (fileType.toLowerCase()) {
      case 'pdf':
        return theme.colorScheme.error;
      case 'docx':
      case 'doc':
        return theme.colorScheme.primary;
      case 'jpg':
      case 'jpeg':
      case 'png':
        return theme.colorScheme.secondary;
      default:
        return theme.colorScheme.onSurfaceVariant;
    }
  }

  Widget _buildHighlightedText(String text, String query, TextStyle style) {
    if (query.isEmpty) {
      return Text(text,
          style: style, maxLines: 2, overflow: TextOverflow.ellipsis);
    }

    final lowerText = text.toLowerCase();
    final lowerQuery = query.toLowerCase();
    final matches = <_MatchRange>[];

    // Find all matches
    int start = 0;
    while (true) {
      final index = lowerText.indexOf(lowerQuery, start);
      if (index == -1) break;
      matches.add(_MatchRange(index, index + lowerQuery.length));
      start = index + lowerQuery.length;
    }

    if (matches.isEmpty) {
      return Text(text,
          style: style, maxLines: 2, overflow: TextOverflow.ellipsis);
    }

    final spans = <TextSpan>[];
    int currentPos = 0;

    for (final match in matches) {
      if (match.start > currentPos) {
        spans.add(TextSpan(text: text.substring(currentPos, match.start)));
      }
      spans.add(TextSpan(
        text: text.substring(match.start, match.end),
        style: style.copyWith(
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          color: Theme.of(context).colorScheme.onPrimaryContainer,
        ),
      ));
      currentPos = match.end;
    }

    if (currentPos < text.length) {
      spans.add(TextSpan(text: text.substring(currentPos)));
    }

    return RichText(
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      text: TextSpan(
        style: style,
        children: spans,
      ),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _titleController.dispose();
    _subjectController.dispose();
    _tagsController.dispose();
    _searchController.dispose();
    _scrollController.dispose();
    _searchFocusNode.dispose();
    _debounce?.cancel();
    super.dispose();
  }
}

class _MatchRange {
  final int start;
  final int end;
  _MatchRange(this.start, this.end);
}
