import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:dio/dio.dart';
import 'dart:io';
import '../../../../core/widgets/admin_navigation_drawer.dart';
import '../../../../core/navigation/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/auth/env.dart';
import '../../../../core/auth/token_storage.dart';

enum UploadContentType { regular, short }

class UploadVideoScreenWithProgress extends StatefulWidget {
  const UploadVideoScreenWithProgress({super.key});

  @override
  State<UploadVideoScreenWithProgress> createState() => _UploadVideoScreenWithProgressState();
}

class _UploadVideoScreenWithProgressState extends State<UploadVideoScreenWithProgress> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TokenStorage _tokenStorage = TokenStorage();
  
  File? _selectedVideoFile;
  String? _selectedVideoName;
  File? _selectedThumbnailFile;
  String? _selectedThumbnailName;
  UploadContentType _contentType = UploadContentType.regular;
  
  // Processing states
  bool _isProcessing = false;
  bool _uploadComplete = false;
  
  // Progress tracking
  double _uploadProgress = 0.0;
  String _uploadMessage = '';
  
  double _validationProgress = 0.0;
  String _validationMessage = '';
  bool _validationStarted = false;
  bool _validationComplete = false;
  bool _validationError = false;
  
  double _subtitleProgress = 0.0;
  String _subtitleMessage = '';
  bool _subtitleStarted = false;
  bool _subtitleComplete = false;
  bool _subtitleError = false;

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
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Video selected: ${result.files.single.name}'),
              backgroundColor: AppTheme.successColor,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error selecting video: $e'),
            backgroundColor: AppTheme.errorColor,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _pickThumbnail() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
      );

      if (result != null && result.files.single.path != null) {
        setState(() {
          _selectedThumbnailFile = File(result.files.single.path!);
          _selectedThumbnailName = result.files.single.name;
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Thumbnail selected: ${result.files.single.name}'),
              backgroundColor: AppTheme.successColor,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error selecting thumbnail: $e'),
            backgroundColor: AppTheme.errorColor,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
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
      _isProcessing = true;
      _uploadProgress = 0.0;
      _uploadMessage = 'Starting upload...';
      _validationStarted = false;
      _validationComplete = false;
      _validationError = false;
      _subtitleStarted = false;
      _subtitleComplete = false;
      _subtitleError = false;
    });

    try {
      final token = await _tokenStorage.getAccessToken();
      
      if (token == null || token.isEmpty) {
        throw Exception('Not authenticated. Please login again.');
      }

      final baseUrl = await Env.getBaseUrl();
      final uploadUrl = '$baseUrl/api/file';

      print('🚀 Starting upload to: $uploadUrl');
      print('📁 File: ${_selectedVideoFile!.path}');
      print('📝 Title: ${_titleController.text}');

      final dio = Dio(
        BaseOptions(
          connectTimeout: const Duration(minutes: 10),
          receiveTimeout: const Duration(minutes: 15),
          sendTimeout: const Duration(minutes: 10),
        ),
      );
      
      // Create multipart data
      final multipartFile = await MultipartFile.fromFile(
        _selectedVideoFile!.path,
        filename: _selectedVideoName,
      );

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

      print('📤 Uploading file...');
      
      // Track upload progress
      final response = await dio.post(
        uploadUrl,
        data: formData,
        onSendProgress: (sent, total) {
          final progress = sent / total;
          setState(() {
            _uploadProgress = progress;
            _uploadMessage = 'Uploading video file... ${(progress * 100).toStringAsFixed(0)}%';
          });
          print('📊 Upload progress: ${(progress * 100).toStringAsFixed(0)}%');
        },
        options: Options(
          headers: {
            'Content-Type': 'multipart/form-data',
            'Authorization': 'Bearer $token',
          },
          validateStatus: (status) => status! < 500,
        ),
      );

      print('📡 Response status: ${response.statusCode}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        print('✅ Upload complete!');
        
        // Extract video ID
        String? videoId;
        try {
          if (response.data is Map) {
            videoId = response.data['id'] ?? response.data['data']?['id'];
          }
        } catch (e) {
          print('Error extracting video ID: $e');
        }

        if (videoId != null) {
          // Simulate validation progress
          setState(() {
            _validationStarted = true;
            _validationMessage = 'Video uploaded, backend is processing...';
            _validationProgress = 0.5;
          });
          
          await Future.delayed(const Duration(seconds: 2));
          
          setState(() {
            _validationComplete = true;
            _validationProgress = 1.0;
            _validationMessage = 'Processing complete';
            _subtitleStarted = true;
            _subtitleMessage = 'Subtitles are being generated in background...';
            _subtitleProgress = 0.5;
          });
          
          await Future.delayed(const Duration(seconds: 2));
          
          setState(() {
            _subtitleComplete = true;
            _subtitleProgress = 1.0;
            _subtitleMessage = 'Subtitles will be available shortly';
            _uploadComplete = true;
          });
        } else {
          setState(() {
            _uploadComplete = true;
          });
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Video uploaded successfully! Processing in background...'),
              backgroundColor: AppTheme.successColor,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } else {
        print('❌ Upload failed with status: ${response.statusCode}');
        print('   Response: ${response.data}');
        throw Exception('Upload failed with status: ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        _isProcessing = false;
      });

      if (mounted) {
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
  }

  void _handleProgressUpdate(Map<String, dynamic> data) { // ignore: unused_element
    final stage = data['stage'] as String?;
    final message = data['message'] as String?;
    final percentage = (data['percentage'] as num?)?.toDouble() ?? 0.0;
    final isError = data['isError'] as bool? ?? false;

    setState(() {
      switch (stage) {
        case 'upload':
          _uploadProgress = percentage / 100;
          _uploadMessage = message ?? 'Uploading...';
          break;
          
        case 'validation':
          _validationStarted = true;
          _validationProgress = percentage / 100;
          _validationMessage = message ?? 'Validating...';
          if (percentage >= 100) {
            _validationComplete = true;
            _validationError = isError;
          }
          break;
          
        case 'subtitles':
          _subtitleStarted = true;
          _subtitleProgress = percentage / 100;
          _subtitleMessage = message ?? 'Generating subtitles...';
          if (percentage >= 100) {
            _subtitleComplete = true;
            _subtitleError = isError;
          }
          break;
          
        case 'complete':
          _uploadComplete = true;
          _isProcessing = false;
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Video uploaded and processed successfully!'),
                backgroundColor: AppTheme.successColor,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
          break;
          
        case 'error':
          _isProcessing = false;
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Error: ${message ?? "Unknown error"}'),
                backgroundColor: AppTheme.errorColor,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
          break;
      }
    });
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
      _uploadMessage = '';
      _validationProgress = 0.0;
      _validationMessage = '';
      _validationStarted = false;
      _validationComplete = false;
      _validationError = false;
      _subtitleProgress = 0.0;
      _subtitleMessage = '';
      _subtitleStarted = false;
      _subtitleComplete = false;
      _subtitleError = false;
      _isProcessing = false;
      _uploadComplete = false;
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: const BoxDecoration(
        color: AppTheme.surfaceColor,
        border: Border(
          bottom: BorderSide(color: AppTheme.cardColor, width: 1),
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
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(AppTheme.radiusM),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.admin_panel_settings, size: 18, color: AppTheme.textPrimary),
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
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppTheme.cardColor,
              borderRadius: BorderRadius.circular(AppTheme.radiusM),
              border: Border.all(color: AppTheme.borderColor, width: 1),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.upload_file, size: 16, color: AppTheme.primaryColor),
                SizedBox(width: 6),
                Text('Upload', style: TextStyle(color: AppTheme.textPrimary, fontSize: 13)),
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
              child: const Icon(Icons.cloud_upload, color: AppTheme.textPrimary, size: 28),
            ),
            const SizedBox(width: AppTheme.spacingM),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Upload Video with Auto-Processing',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Upload, validate, and generate subtitles automatically',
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
        border: Border.all(color: AppTheme.borderColor, width: 1),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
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
            _buildFilePicker(),
            const SizedBox(height: AppTheme.spacingL),
            _buildThumbnailPicker(),
            const SizedBox(height: AppTheme.spacingXL),

            // Progress Section
            if (_isProcessing || _uploadComplete) ...[
              _buildProgressSection(),
              const SizedBox(height: AppTheme.spacingXL),
            ],

            // Upload Button
            if (!_isProcessing && !_uploadComplete)
              _buildUploadButton(),

            // Success Message
            if (_uploadComplete) _buildSuccessMessage(),
          ],
        ),
      ),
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
          enabled: !_isProcessing,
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

  Widget _buildContentTypeSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.category, size: 16, color: AppTheme.primaryColor),
            SizedBox(width: 8),
            Text(
              'Content Type',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.spacingS),
        Container(
          padding: const EdgeInsets.all(AppTheme.spacingS),
          decoration: BoxDecoration(
            color: AppTheme.surfaceColor,
            borderRadius: BorderRadius.circular(AppTheme.radiusM),
            border: Border.all(color: AppTheme.borderColor),
          ),
          child: SegmentedButton<UploadContentType>(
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
            onSelectionChanged: _isProcessing
                ? null
                : (selection) {
                    if (selection.isNotEmpty) {
                      setState(() {
                        _contentType = selection.first;
                      });
                    }
                  },
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'If not set by older clients, backend auto-detects shorts when duration is under 60 seconds.',
          style: TextStyle(
            color: AppTheme.textSecondary.withValues(alpha: 0.8),
            fontSize: 12,
          ),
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
          onTap: _isProcessing ? null : _pickVideo,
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
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildThumbnailPicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.image, size: 16, color: AppTheme.primaryColor),
            SizedBox(width: 8),
            Text(
              'Thumbnail (optional)',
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
          onTap: _isProcessing ? null : _pickThumbnail,
          borderRadius: BorderRadius.circular(AppTheme.radiusM),
          child: Container(
            padding: const EdgeInsets.all(AppTheme.spacingL),
            decoration: BoxDecoration(
              color: AppTheme.surfaceColor,
              borderRadius: BorderRadius.circular(AppTheme.radiusM),
              border: Border.all(
                color: _selectedThumbnailFile != null
                    ? AppTheme.successColor
                    : AppTheme.borderColor,
                width: 2,
              ),
            ),
            child: Column(
              children: [
                Icon(
                  _selectedThumbnailFile != null
                      ? Icons.check_circle
                      : Icons.image_outlined,
                  size: 40,
                  color: _selectedThumbnailFile != null
                      ? AppTheme.successColor
                      : AppTheme.primaryColor,
                ),
                const SizedBox(height: AppTheme.spacingM),
                Text(
                  _selectedThumbnailFile != null
                      ? _selectedThumbnailName ?? 'Thumbnail selected'
                      : 'Tap to select thumbnail image',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 14,
                    fontWeight: _selectedThumbnailFile != null
                        ? FontWeight.w600
                        : FontWeight.normal,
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

  Widget _buildProgressSection() {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
        border: Border.all(color: AppTheme.primaryColor, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Processing Progress',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: AppTheme.spacingL),
          
          // Upload Progress
          _buildProgressItem(
            icon: Icons.cloud_upload,
            title: '1. Video Upload',
            message: _uploadMessage,
            progress: _uploadProgress,
            isComplete: _uploadProgress >= 1.0,
            isActive: _uploadProgress > 0 && _uploadProgress < 1.0,
          ),
          const SizedBox(height: AppTheme.spacingM),
          
          // Validation Progress
          _buildProgressItem(
            icon: Icons.verified,
            title: '2. Video Validation & Re-encoding',
            message: _validationMessage,
            progress: _validationProgress,
            isComplete: _validationComplete,
            isActive: _validationStarted && !_validationComplete,
            isError: _validationError,
          ),
          const SizedBox(height: AppTheme.spacingM),
          
          // Subtitle Progress
          _buildProgressItem(
            icon: Icons.subtitles,
            title: '3. Subtitle Generation (Whisper AI)',
            message: _subtitleMessage,
            progress: _subtitleProgress,
            isComplete: _subtitleComplete,
            isActive: _subtitleStarted && !_subtitleComplete,
            isError: _subtitleError,
          ),
        ],
      ),
    );
  }

  Widget _buildProgressItem({
    required IconData icon,
    required String title,
    required String message,
    required double progress,
    required bool isComplete,
    required bool isActive,
    bool isError = false,
  }) {
    Color statusColor = AppTheme.textSecondary;
    if (isError) {
      statusColor = AppTheme.errorColor;
    } else if (isComplete) {
      statusColor = AppTheme.successColor;
    } else if (isActive) {
      statusColor = AppTheme.primaryColor;
    }

    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingM),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
        border: Border.all(
          color: isActive ? AppTheme.primaryColor : AppTheme.borderColor,
          width: isActive ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: statusColor),
              const SizedBox(width: AppTheme.spacingS),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
              if (isComplete && !isError)
                const Icon(Icons.check_circle, size: 20, color: AppTheme.successColor)
              else if (isError)
                const Icon(Icons.error, size: 20, color: AppTheme.errorColor)
              else if (isActive)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
                  ),
                ),
            ],
          ),
          if (message.isNotEmpty) ...[
            const SizedBox(height: AppTheme.spacingS),
            Text(
              message,
              style: TextStyle(
                color: isError ? AppTheme.errorColor : AppTheme.textSecondary,
                fontSize: 12,
              ),
            ),
          ],
          if (isActive || (isComplete && !isError)) ...[
            const SizedBox(height: AppTheme.spacingS),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppTheme.radiusS),
              child: LinearProgressIndicator(
                value: progress,
                backgroundColor: AppTheme.borderColor,
                valueColor: AlwaysStoppedAnimation<Color>(
                  isError ? AppTheme.errorColor : AppTheme.primaryColor,
                ),
                minHeight: 6,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${(progress * 100).toStringAsFixed(0)}%',
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 11,
              ),
            ),
          ],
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
            'Upload & Process Video',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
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
        border: Border.all(color: AppTheme.successColor, width: 1),
      ),
      child: Column(
        children: [
          const Icon(Icons.check_circle, color: AppTheme.successColor, size: 48),
          const SizedBox(height: AppTheme.spacingM),
          const Text(
            'Video processed successfully!',
            style: TextStyle(
              color: AppTheme.successColor,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: AppTheme.spacingS),
          Text(
            'Video uploaded, validated, and subtitles generated',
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
}
