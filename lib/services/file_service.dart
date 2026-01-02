import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:http/http.dart' as http;
import 'package:device_info_plus/device_info_plus.dart';

class FileService {
  // Singleton pattern
  static final FileService _instance = FileService._internal();
  factory FileService() => _instance;
  FileService._internal();

  /// Pick a file with allowed extensions
  Future<File?> pickFile({
    List<String> allowedExtensions = const [
      'pdf',
      'doc',
      'docx',
      'png',
      'jpg',
      'jpeg'
    ],
  }) async {
    try {
      final FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: allowedExtensions,
      );

      if (result != null && result.files.single.path != null) {
        return File(result.files.single.path!);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to pick file: $e');
    }
  }

  /// Request storage permissions based on Android version
  Future<bool> requestStoragePermission() async {
    if (Platform.isAndroid) {
      final androidInfo = await DeviceInfoPlugin().androidInfo;

      if (androidInfo.version.sdkInt >= 30) {
        // Android 11+ (API 30+) - Use MANAGE_EXTERNAL_STORAGE
        var status = await Permission.manageExternalStorage.status;
        if (!status.isGranted) {
          status = await Permission.manageExternalStorage.request();
        }
        return status.isGranted;
      } else {
        // Android 10 and below - Use legacy storage permissions
        var status = await Permission.storage.status;
        if (!status.isGranted) {
          status = await Permission.storage.request();
        }
        return status.isGranted;
      }
    } else {
      // iOS doesn't need explicit permission for app documents
      return true;
    }
  }

  /// Download a file from a URL and save it to the device
  /// Returns the downloaded File object
  Future<File> downloadFile({
    required String url,
    required String fileName,
    Function(double)? onProgress,
  }) async {
    if (url.isEmpty) {
      throw Exception('File URL is empty');
    }

    final hasPermission = await requestStoragePermission();
    if (!hasPermission) {
      throw Exception('Storage permission denied');
    }

    try {
      // Get downloads directory
      Directory? directory;

      if (Platform.isAndroid) {
        // Try multiple download locations
        final possibleDirs = [
          Directory('/storage/emulated/0/Download'),
          Directory('/storage/emulated/0/Downloads'),
        ];

        for (final dir in possibleDirs) {
          if (await dir.exists()) {
            directory = dir;
            break;
          }
        }

        // Fallback to external storage
        if (directory == null) {
          directory = await getExternalStorageDirectory();
          if (directory != null) {
            directory = Directory('${directory.path}/Downloads');
            if (!await directory.exists()) {
              await directory.create(recursive: true);
            }
          }
        }
      } else {
        directory = await getApplicationDocumentsDirectory();
      }

      if (directory == null) {
        throw Exception('Could not find download directory');
      }

      final filePath = '${directory.path}/$fileName';
      final file = File(filePath);

      // Create HTTP client for tracking progress
      final client = http.Client();
      final request = http.Request('GET', Uri.parse(url));
      final response = await client.send(request);

      if (response.statusCode == 200) {
        final sink = file.openWrite();
        int downloadedBytes = 0;
        final totalBytes = response.contentLength ?? 0;

        await for (var chunk in response.stream) {
          sink.add(chunk);
          downloadedBytes += chunk.length;

          if (totalBytes > 0 && onProgress != null) {
            onProgress(downloadedBytes / totalBytes);
          }
        }

        await sink.close();
        client.close();
        return file;
      } else {
        client.close();
        throw Exception('Failed to download file: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Download failed: $e');
    }
  }

  /// Try to open a file using available apps
  Future<bool> openFile(String filePath) async {
    try {
      final Uri fileUri = Uri.file(filePath);
      bool opened = false;

      try {
        opened = await launchUrl(fileUri, mode: LaunchMode.externalApplication);
      } catch (e) {
        print('External app launch failed: $e');
      }

      if (!opened) {
        try {
          opened = await launchUrl(fileUri, mode: LaunchMode.platformDefault);
        } catch (e) {
          print('Platform default launch failed: $e');
        }
      }

      return opened;
    } catch (e) {
      print('Could not open file: $e');
      return false;
    }
  }

  /// Open a URL in the browser or appropriate app
  Future<bool> openUrl(String url) async {
    try {
      if (url.isEmpty) return false;
      final Uri uri = Uri.parse(url);

      bool launched = false;

      // First try: External browser
      try {
        launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (_) {}

      // Second try: Platform default
      if (!launched) {
        try {
          launched = await launchUrl(uri, mode: LaunchMode.platformDefault);
        } catch (_) {}
      }

      // Third try: In-app web view
      if (!launched) {
        try {
          launched = await launchUrl(uri, mode: LaunchMode.inAppWebView);
        } catch (_) {}
      }

      return launched;
    } catch (e) {
      print('Failed to open URL: $e');
      return false;
    }
  }

  /// Helper to sanitize filenames
  String sanitizeFileName(String name) {
    return name
        .replaceAll(RegExp(r'[^\w\s-]'), '')
        .replaceAll(RegExp(r'\s+'), '_')
        .trim();
  }

  /// Helper to get file extension
  String getFileExtension(String fileType) {
    switch (fileType.toLowerCase()) {
      case 'pdf':
        return 'pdf';
      case 'docx':
        return 'docx';
      case 'doc':
        return 'doc';
      case 'jpg':
      case 'jpeg':
        return 'jpg';
      case 'png':
        return 'png';
      default:
        return 'pdf';
    }
  }
}
