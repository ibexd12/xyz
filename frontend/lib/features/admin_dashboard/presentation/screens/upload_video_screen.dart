import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:dio/dio.dart';
import 'dart:io';
import '../../../../core/widgets/admin_navigation_drawer.dart';
import '../../../../core/navigation/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/auth/env.dart';
import '../../../../core/auth/token_storage.dart';
import '../../../rooms/data/datasources/subtitle_api_service.dart';
import '../../../rooms/data/datasources/audio_track_api_service.dart';

enum UploadContentType { regular, short }

class UploadVideoScreen extends StatefulWidget {
  const UploadVideoScreen({super.key});

  @override
  State<UploadVideoScreen> createState() => _UploadVideoScreenState();
}

class _UploadVideoScreenState extends State<UploadVideoScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  
  File? _selectedVideoFile;
  String? _selectedVideoName;
  File? _selectedThumbnailFile;
  String? _selectedThumbnailName;
  UploadContentType _contentType = UploadContentType.regular;
  double _uploadProgress = 0.0;
  bool _isUploading = false;
  bool _uploadComplete = false;
  
  // Subtitle and Audio Track services
  final SubtitleApiService _subtitleApiService = SubtitleApiService();
  final AudioTrackApiService _audioTrackApiService = AudioTrackApiService();
  final TokenStorage _tokenStorage = TokenStorage();
  
  // Subtitle files
  final List<SubtitleUpload> _subtitles = [];
  bool _autoGenerateSubtitlesIfMissing = true;
  
  // Audio track files
  final List<AudioTrackUpload> _audioTracks = [];

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickVideo() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.video,
        allowMultiple: false,
      );

      if (result != null && result.files.single.path != null) {
        setState(() {
          _selectedVideoFile = File(result.files.single.path!);
          _selectedVideoName = result.files.single.name;
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Video selected: ${result.files.single.name}'),
            backgroundColor: AppTheme.successColor,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error selecting video: $e'),
          backgroundColor: AppTheme.errorColor,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _pickThumbnail() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
      );

      if (result != null && result.files.single.path != null) {
        setState(() {
          _selectedThumbnailFile = File(result.files.single.path!);
          _selectedThumbnailName = result.files.single.name;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Thumbnail selected: ${result.files.single.name}'),
            backgroundColor: AppTheme.successColor,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error selecting thumbnail: $e'),
          backgroundColor: AppTheme.errorColor,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _uploadVideo() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedVideoFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a video file'),
          backgroundColor: AppTheme.errorColor,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() {
      _isUploading = true;
      _uploadProgress = 0.0;
    });

    try {
      // Get auth token from secure storage
      final token = await _tokenStorage.getAccessToken();
      
      if (token == null || token.isEmpty) {
        throw Exception('Not authenticated. Please login again.');
      }
      
      final dio = Dio(
        BaseOptions(
          connectTimeout: const Duration(minutes: 5),
          receiveTimeout: const Duration(minutes: 10),
          sendTimeout: const Duration(minutes: 10),
        ),
      );
      
      // Create multipart file
      final multipartFile = await MultipartFile.fromFile(
        _selectedVideoFile!.path,
        filename: _selectedVideoName,
      );
      
      // Debug print removed
      
      final formDataMap = <String, dynamic>{
        'Title': _titleController.text,
        'Description': _descriptionController.text,
        'IsShort': (_contentType == UploadContentType.short).toString(),
        'VideoFile': multipartFile,
      };

      if (_selectedThumbnailFile != null) {
        final thumbMultipart = await MultipartFile.fromFile(
          _selectedThumbnailFile!.path,
          filename: _selectedThumbnailName,
        );
        formDataMap['ThumbnailFile'] = thumbMultipart;
      }

      final formData = FormData.fromMap(formDataMap);

      // Debug print removed

      final baseUrl = Env.fallbackIp ?? '192.168.18.150';
      final uploadUrl = 'http://$baseUrl:5209/api/file';
      
      // Debug print removed

      final response = await dio.post(
        uploadUrl,
        data: formData,
        onSendProgress: (sent, total) {
          setState(() {
            _uploadProgress = sent / total;
          });
          // Debug print removed
        },
        options: Options(
          headers: {
            'Content-Type': 'multipart/form-data',
            'Authorization': 'Bearer $token',
          },
          validateStatus: (status) => status! < 500,
        ),
      );

      // Debug print removed
      // Debug print removed

      if (response.statusCode == 200 || response.statusCode == 201) {
        // Extract video ID from response
        String? videoId;
        try {
          if (response.data is Map) {
            videoId = response.data['id'] ?? response.data['data']?['id'];
          }
        } catch (e) {
          print('Error extracting video ID: $e');
        }
        
        // Upload subtitles if any
        if (videoId != null && _subtitles.isNotEmpty) {
          for (var subtitle in _subtitles) {
            try {
              await _subtitleApiService.uploadSubtitle(
                videoId: videoId,
                language: subtitle.language,
                languageName: subtitle.languageName,
                filePath: subtitle.file.path,
              );
            } catch (e) {
              print('Error uploading subtitle ${subtitle.languageName}: $e');
            }
          }
        }

        // Auto-generate English subtitles when none were uploaded manually
        if (videoId != null && _subtitles.isEmpty && _autoGenerateSubtitlesIfMissing) {
          try {
            await dio.post(
              'http://$baseUrl:5209/api/Admin/videos/$videoId/generate-subtitles',
              options: Options(
                headers: {
                  'Authorization': 'Bearer $token',
                },
              ),
            );
          } catch (e) {
            print('Error auto-generating subtitles for uploaded video: $e');
          }
        }
        
        // Upload audio tracks if any
        if (videoId != null && _audioTracks.isNotEmpty) {
          for (var audio in _audioTracks) {
            try {
              await _audioTrackApiService.uploadAudioTrack(
                videoId: videoId,
                language: audio.language,
                languageName: audio.languageName,
                filePath: audio.file.path,
              );
            } catch (e) {
              print('Error uploading audio track ${audio.languageName}: $e');
            }
          }
        }
        
        setState(() {
          _uploadComplete = true;
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Video uploaded successfully! ${_subtitles.isNotEmpty ? '${_subtitles.length} subtitle(s) ' : (_autoGenerateSubtitlesIfMissing ? 'auto subtitle generation started ' : '')}${_audioTracks.isNotEmpty ? '${_audioTracks.length} audio track(s) ' : ''}uploaded.',
              ),
              backgroundColor: AppTheme.successColor,
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 3),
            ),
          );
        }

        // Reset form after successful upload
        await Future.delayed(const Duration(seconds: 2));
        _resetForm();
      } else {
        throw Exception('Upload failed with status: ${response.statusCode}. Response: ${response.data}');
      }
    } catch (e) {
      // Debug print removed
      // Debug print removed
      
      setState(() {
        _isUploading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Upload failed: ${e.toString()}'),
          backgroundColor: AppTheme.errorColor,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  void _resetForm() {
    setState(() {
      _titleController.clear();
      _descriptionController.clear();
      _selectedVideoFile = null;
      _selectedVideoName = null;
      _selectedThumbnailFile = null;
      _selectedThumbnailName = null;
      _contentType = UploadContentType.regular;
      _uploadProgress = 0.0;
      _isUploading = false;
      _uploadComplete = false;
      _subtitles.clear();
      _audioTracks.clear();
      _autoGenerateSubtitlesIfMissing = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppTheme.backgroundColor,
      drawer: const AdminNavigationDrawer(currentRoute: AppRouter.uploadVideo),
      body: SafeArea(
        child: Column(
          children: [
            _buildTopHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppTheme.spacingL),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildPageTitle(),
                    const SizedBox(height: AppTheme.spacingXL),
                    _buildUploadForm(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopHeader() {
    return Container(
      height: 72,
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 8,
      ),
      decoration: const BoxDecoration(
        color: AppTheme.surfaceColor,
        border: Border(
          bottom: BorderSide(
            color: AppTheme.cardColor,
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => _scaffoldKey.currentState?.openDrawer(),
            icon: const Icon(Icons.menu, color: AppTheme.textPrimary),
            tooltip: 'Menu',
          ),
          const SizedBox(width: AppTheme.spacingS),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(AppTheme.radiusM),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.admin_panel_settings,
                    size: 18,
                    color: AppTheme.textPrimary,
                  ),
                  SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Admin Panel',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: AppTheme.spacingS),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: AppTheme.cardColor,
              borderRadius: BorderRadius.circular(AppTheme.radiusM),
              border: Border.all(
                color: AppTheme.borderColor,
                width: 1,
              ),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.upload_file,
                  size: 16,
                  color: AppTheme.primaryColor,
                ),
                SizedBox(width: 6),
                Text(
                  'Upload',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPageTitle() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(AppTheme.spacingM),
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(AppTheme.radiusM),
              ),
              child: const Icon(
                Icons.cloud_upload,
                color: AppTheme.textPrimary,
                size: 28,
              ),
            ),
            const SizedBox(width: AppTheme.spacingM),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Upload Video',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Add new video content to the platform',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.spacingM),
        Container(
          height: 1,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppTheme.primaryColor.withValues(alpha: 0.5),
                Colors.transparent,
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildUploadForm() {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(AppTheme.radiusL),
        border: Border.all(
          color: AppTheme.borderColor,
          width: 1,
        ),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Title Field
            _buildTextField(
              controller: _titleController,
              label: 'Video Title',
              hint: 'Enter video title',
              icon: Icons.title,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter a title';
                }
                return null;
              },
            ),
            const SizedBox(height: AppTheme.spacingL),

            // Description Field
            _buildTextField(
              controller: _descriptionController,
              label: 'Description',
              hint: 'Enter video description',
              icon: Icons.description,
              maxLines: 4,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter a description';
                }
                return null;
              },
            ),
            const SizedBox(height: AppTheme.spacingL),

            _buildContentTypeSelector(),

            const SizedBox(height: AppTheme.spacingL),

            // Video File Picker
            _buildFilePicker(),

            const SizedBox(height: AppTheme.spacingL),

            // Thumbnail Picker (optional)
            _buildThumbnailPicker(),
            
            const SizedBox(height: AppTheme.spacingXL),
            
            // Subtitle Section
            _buildSubtitleSection(),
            
            const SizedBox(height: AppTheme.spacingL),
            
            // Audio Track Section
            _buildAudioTrackSection(),
            
            const SizedBox(height: AppTheme.spacingXL),

            // Upload Progress
            if (_isUploading) _buildUploadProgress(),

            // Upload Button
            if (!_isUploading && !_uploadComplete)
              _buildUploadButton(),

            // Success Message
            if (_uploadComplete) _buildSuccessMessage(),
          ],
        ),
      ),
    );
  }

  Widget _buildThumbnailPicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Thumbnail (optional)',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: AppTheme.spacingS),
        Row(
          children: [
            ElevatedButton.icon(
              onPressed: _pickThumbnail,
              icon: const Icon(Icons.image),
              label: const Text('Select thumbnail'),
            ),
            const SizedBox(width: AppTheme.spacingM),
            if (_selectedThumbnailName != null)
              Expanded(
                child: Text(
                  _selectedThumbnailName!,
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 12,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildContentTypeSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Content Type',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: AppTheme.spacingS),
        SegmentedButton<UploadContentType>(
          segments: const [
            ButtonSegment<UploadContentType>(
              value: UploadContentType.regular,
              icon: Icon(Icons.movie_outlined),
              label: Text('Regular Video'),
            ),
            ButtonSegment<UploadContentType>(
              value: UploadContentType.short,
              icon: Icon(Icons.smart_display_outlined),
              label: Text('Short'),
            ),
          ],
          selected: <UploadContentType>{_contentType},
          onSelectionChanged: _isUploading
              ? null
              : (selection) {
                  if (selection.isNotEmpty) {
                    setState(() {
                      _contentType = selection.first;
                    });
                  }
                },
        ),
        const SizedBox(height: 6),
        Text(
          'Shorts are also auto-detected by backend when duration is under 60 seconds.',
          style: TextStyle(
            color: AppTheme.textSecondary.withValues(alpha: 0.8),
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: AppTheme.primaryColor),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.spacingS),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          style: const TextStyle(color: AppTheme.textPrimary),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: AppTheme.textSecondary.withValues(alpha: 0.5)),
            filled: true,
            fillColor: AppTheme.surfaceColor,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusM),
              borderSide: const BorderSide(color: AppTheme.borderColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusM),
              borderSide: const BorderSide(color: AppTheme.borderColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusM),
              borderSide: const BorderSide(color: AppTheme.primaryColor, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusM),
              borderSide: const BorderSide(color: AppTheme.errorColor),
            ),
            contentPadding: const EdgeInsets.all(AppTheme.spacingM),
          ),
          validator: validator,
        ),
      ],
    );
  }

  Widget _buildFilePicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.videocam, size: 16, color: AppTheme.primaryColor),
            SizedBox(width: 8),
            Text(
              'Video File',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.spacingS),
        InkWell(
          onTap: _isUploading ? null : _pickVideo,
          borderRadius: BorderRadius.circular(AppTheme.radiusM),
          child: Container(
            padding: const EdgeInsets.all(AppTheme.spacingL),
            decoration: BoxDecoration(
              color: AppTheme.surfaceColor,
              borderRadius: BorderRadius.circular(AppTheme.radiusM),
              border: Border.all(
                color: _selectedVideoFile != null
                    ? AppTheme.successColor
                    : AppTheme.borderColor,
                width: 2,
                style: BorderStyle.solid,
              ),
            ),
            child: Column(
              children: [
                Icon(
                  _selectedVideoFile != null
                      ? Icons.check_circle
                      : Icons.cloud_upload_outlined,
                  size: 48,
                  color: _selectedVideoFile != null
                      ? AppTheme.successColor
                      : AppTheme.primaryColor,
                ),
                const SizedBox(height: AppTheme.spacingM),
                Text(
                  _selectedVideoFile != null
                      ? _selectedVideoName ?? 'Video selected'
                      : 'Tap to select video file',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 16,
                    fontWeight: _selectedVideoFile != null
                        ? FontWeight.w600
                        : FontWeight.normal,
                  ),
                  textAlign: TextAlign.center,
                ),
                if (_selectedVideoFile != null) ...[
                  const SizedBox(height: AppTheme.spacingS),
                  Text(
                    '${(_selectedVideoFile!.lengthSync() / (1024 * 1024)).toStringAsFixed(2)} MB',
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 14,
                    ),
                  ),
                ],
                const SizedBox(height: AppTheme.spacingS),
                Text(
                  'Supported formats: MP4, MOV, AVI, MPEG',
                  style: TextStyle(
                    color: AppTheme.textSecondary.withValues(alpha: 0.7),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildUploadProgress() {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      margin: const EdgeInsets.only(bottom: AppTheme.spacingL),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
        border: Border.all(
          color: AppTheme.primaryColor,
          width: 1,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
                ),
              ),
              const SizedBox(width: AppTheme.spacingM),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Uploading video...',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${(_uploadProgress * 100).toStringAsFixed(0)}% complete',
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacingM),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppTheme.radiusS),
            child: LinearProgressIndicator(
              value: _uploadProgress,
              backgroundColor: AppTheme.borderColor,
              valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
              minHeight: 8,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUploadButton() {
    return ElevatedButton(
      onPressed: _uploadVideo,
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: AppTheme.spacingM),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: AppTheme.textPrimary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusM),
        ),
        elevation: 0,
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.cloud_upload),
          SizedBox(width: AppTheme.spacingS),
          Text(
            'Upload Video',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessMessage() {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      decoration: BoxDecoration(
        color: AppTheme.successColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
        border: Border.all(
          color: AppTheme.successColor,
          width: 1,
        ),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.check_circle,
            color: AppTheme.successColor,
            size: 48,
          ),
          const SizedBox(height: AppTheme.spacingM),
          const Text(
            'Video uploaded successfully!',
            style: TextStyle(
              color: AppTheme.successColor,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: AppTheme.spacingS),
          Text(
            'The video is now available to all users on the network',
            style: TextStyle(
              color: AppTheme.textSecondary.withValues(alpha: 0.9),
              fontSize: 14,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppTheme.spacingL),
          ElevatedButton(
            onPressed: _resetForm,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.successColor,
              foregroundColor: AppTheme.textPrimary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusM),
              ),
            ),
            child: const Text('Upload Another Video'),
          ),
        ],
      ),
    );
  }
  
  // Add subtitle file
  Future<void> _addSubtitle() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['srt', 'vtt'],
        allowMultiple: false,
      );

      if (result != null && result.files.single.path != null) {
        final language = await _showLanguageSelector();
        if (language != null) {
          setState(() {
            _subtitles.add(SubtitleUpload(
              file: File(result.files.single.path!),
              fileName: result.files.single.name,
              language: language['code']!,
              languageName: language['name']!,
            ));
          });
          
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Subtitle added: ${language['name']}'),
                backgroundColor: AppTheme.successColor,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error selecting subtitle: $e'),
            backgroundColor: AppTheme.errorColor,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }
  
  // Add audio track file
  Future<void> _addAudioTrack() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['mp3', 'aac', 'm4a'],
        allowMultiple: false,
      );

      if (result != null && result.files.single.path != null) {
        final language = await _showLanguageSelector();
        if (language != null) {
          setState(() {
            _audioTracks.add(AudioTrackUpload(
              file: File(result.files.single.path!),
              fileName: result.files.single.name,
              language: language['code']!,
              languageName: language['name']!,
            ));
          });
          
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Audio track added: ${language['name']}'),
                backgroundColor: AppTheme.successColor,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error selecting audio track: $e'),
            backgroundColor: AppTheme.errorColor,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }
  
  // Show language selector dialog
  Future<Map<String, String>?> _showLanguageSelector() async {
    final languages = [
      {'code': 'en', 'name': 'English'},
      {'code': 'hi', 'name': 'Hindi'},
      {'code': 'ur', 'name': 'Urdu'},
      {'code': 'es', 'name': 'Spanish'},
      {'code': 'fr', 'name': 'French'},
      {'code': 'de', 'name': 'German'},
      {'code': 'it', 'name': 'Italian'},
      {'code': 'pt', 'name': 'Portuguese'},
      {'code': 'ar', 'name': 'Arabic'},
      {'code': 'zh', 'name': 'Chinese'},
      {'code': 'ja', 'name': 'Japanese'},
      {'code': 'ko', 'name': 'Korean'},
    ];
    
    return showDialog<Map<String, String>>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.cardColor,
        title: const Text(
          'Select Language',
          style: TextStyle(color: AppTheme.textPrimary),
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: languages.length,
            itemBuilder: (context, index) {
              final lang = languages[index];
              return ListTile(
                title: Text(
                  lang['name']!,
                  style: const TextStyle(color: AppTheme.textPrimary),
                ),
                subtitle: Text(
                  lang['code']!,
                  style: const TextStyle(color: AppTheme.textSecondary),
                ),
                onTap: () => Navigator.pop(context, lang),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }
  
  // Build subtitle section
  Widget _buildSubtitleSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.closed_caption, size: 16, color: AppTheme.primaryColor),
            const SizedBox(width: 8),
            const Text(
              'Subtitles (Optional)',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
            const Spacer(),
            TextButton.icon(
              onPressed: _isUploading ? null : _addSubtitle,
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Add Subtitle'),
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.primaryColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.spacingS),
        SwitchListTile.adaptive(
          value: _autoGenerateSubtitlesIfMissing,
          onChanged: _isUploading
              ? null
              : (value) {
                  setState(() {
                    _autoGenerateSubtitlesIfMissing = value;
                  });
                },
          activeColor: AppTheme.primaryColor,
          title: const Text(
            'Auto-generate English subtitle if none uploaded',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          subtitle: const Text(
            'Uses Whisper after upload to create one subtitle track automatically.',
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 12,
            ),
          ),
          contentPadding: EdgeInsets.zero,
        ),
        const SizedBox(height: AppTheme.spacingS),
        if (_subtitles.isEmpty)
          Container(
            padding: const EdgeInsets.all(AppTheme.spacingM),
            decoration: BoxDecoration(
              color: AppTheme.surfaceColor,
              borderRadius: BorderRadius.circular(AppTheme.radiusM),
              border: Border.all(color: AppTheme.borderColor),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline, size: 16, color: AppTheme.textSecondary),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'No subtitles added. Click "Add Subtitle" to upload subtitle files.',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          Column(
            children: _subtitles.asMap().entries.map((entry) {
              final index = entry.key;
              final subtitle = entry.value;
              return Container(
                margin: const EdgeInsets.only(bottom: AppTheme.spacingS),
                padding: const EdgeInsets.all(AppTheme.spacingM),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceColor,
                  borderRadius: BorderRadius.circular(AppTheme.radiusM),
                  border: Border.all(color: AppTheme.successColor),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.subtitles, size: 20, color: AppTheme.successColor),
                    const SizedBox(width: AppTheme.spacingM),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            subtitle.languageName,
                            style: const TextStyle(
                              color: AppTheme.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            subtitle.fileName,
                            style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _isUploading ? null : () {
                        setState(() => _subtitles.removeAt(index));
                      },
                      icon: const Icon(Icons.delete, size: 20),
                      color: AppTheme.errorColor,
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
      ],
    );
  }
  
  // Build audio track section
  Widget _buildAudioTrackSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.audiotrack, size: 16, color: AppTheme.primaryColor),
            const SizedBox(width: 8),
            const Text(
              'Audio Tracks (Optional)',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
            const Spacer(),
            TextButton.icon(
              onPressed: _isUploading ? null : _addAudioTrack,
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Add Audio Track'),
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.primaryColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.spacingS),
        if (_audioTracks.isEmpty)
          Container(
            padding: const EdgeInsets.all(AppTheme.spacingM),
            decoration: BoxDecoration(
              color: AppTheme.surfaceColor,
              borderRadius: BorderRadius.circular(AppTheme.radiusM),
              border: Border.all(color: AppTheme.borderColor),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline, size: 16, color: AppTheme.textSecondary),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'No audio tracks added. Click "Add Audio Track" to upload audio files.',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          Column(
            children: _audioTracks.asMap().entries.map((entry) {
              final index = entry.key;
              final audio = entry.value;
              return Container(
                margin: const EdgeInsets.only(bottom: AppTheme.spacingS),
                padding: const EdgeInsets.all(AppTheme.spacingM),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceColor,
                  borderRadius: BorderRadius.circular(AppTheme.radiusM),
                  border: Border.all(color: AppTheme.successColor),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.music_note, size: 20, color: AppTheme.successColor),
                    const SizedBox(width: AppTheme.spacingM),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            audio.languageName,
                            style: const TextStyle(
                              color: AppTheme.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            audio.fileName,
                            style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _isUploading ? null : () {
                        setState(() => _audioTracks.removeAt(index));
                      },
                      icon: const Icon(Icons.delete, size: 20),
                      color: AppTheme.errorColor,
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
      ],
    );
  }
}

// Subtitle upload model
class SubtitleUpload {
  final File file;
  final String fileName;
  final String language;
  final String languageName;

  SubtitleUpload({
    required this.file,
    required this.fileName,
    required this.language,
    required this.languageName,
  });
}

// Audio track upload model
class AudioTrackUpload {
  final File file;
  final String fileName;
  final String language;
  final String languageName;

  AudioTrackUpload({
    required this.file,
    required this.fileName,
    required this.language,
    required this.languageName,
  });
}
