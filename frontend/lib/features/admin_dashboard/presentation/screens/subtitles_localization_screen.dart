import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../../../../core/widgets/admin_navigation_drawer.dart';
import '../../../../core/navigation/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../rooms/data/datasources/subtitle_api_service.dart';
import '../../../rooms/data/datasources/audio_track_api_service.dart';

import '../../../rooms/data/models/subtitle_model.dart';
import '../../../rooms/data/models/audio_track_model.dart';

class SubtitlesLocalizationScreen extends StatefulWidget {
  const SubtitlesLocalizationScreen({super.key});

  @override
  State<SubtitlesLocalizationScreen> createState() =>
      _SubtitlesLocalizationScreenState();
}

class _SubtitlesLocalizationScreenState
    extends State<SubtitlesLocalizationScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _isDarkMode = true;
  
  // API Services
  final SubtitleApiService _subtitleApiService = SubtitleApiService();
  final AudioTrackApiService _audioTrackApiService = AudioTrackApiService();
  
  // Real data from API
  List<Subtitle> _subtitles = [];
  List<AudioTrack> _audioTracks = [];
  List<AudioTrack> _gttsAudioTracks = [];
  List<Map<String, String>> _availableVideos = [];
  bool _isLoading = true;
  String? _selectedVideoId;
  
  @override
  void initState() {
    super.initState();
    _loadData();
  }
  
  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    
    try {
      final videos = await _audioTrackApiService.getAvailableVideos();

      setState(() {
        _availableVideos = videos;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading data: $e');
      setState(() => _isLoading = false);
    }
  }
  
  Future<void> _uploadSubtitle() async {
    try {
      // Pick subtitle file
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['srt', 'vtt'],
        allowMultiple: false,
      );

      if (result != null && result.files.single.path != null) {
        // Show language selector
        final language = await _showLanguageSelector();
        if (language != null) {
          final selectedVideo = await _showVideoSelector();
          if (selectedVideo != null) {
            final subtitle = await _subtitleApiService.uploadSubtitle(
              videoId: selectedVideo['id']!,
              language: language['code']!,
              languageName: language['name']!,
              filePath: result.files.single.path!,
            );
            
            if (subtitle != null && mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Subtitle uploaded: ${language['name']}'),
                  backgroundColor: AppTheme.successColor,
                  behavior: SnackBarBehavior.floating,
                ),
              );
              _loadData();
            }
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error uploading subtitle: $e'),
            backgroundColor: AppTheme.errorColor,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }
  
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
        backgroundColor: _isDarkMode ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor,
        title: Text(
          'Select Language',
          style: TextStyle(color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary),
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
                  style: TextStyle(color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary),
                ),
                subtitle: Text(
                  lang['code']!,
                  style: TextStyle(color: _isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary),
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
  
  Future<Map<String, String>?> _showVideoSelector() async {
    if (_availableVideos.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No videos found in database'),
            backgroundColor: AppTheme.errorColor,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return null;
    }

    return showDialog<Map<String, String>>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _isDarkMode ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor,
        title: Text(
          'Select Video',
          style: TextStyle(color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary),
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: _availableVideos.length,
            itemBuilder: (context, index) {
              final video = _availableVideos[index];
              return ListTile(
                title: Text(
                  video['title'] ?? 'Untitled Video',
                  style: TextStyle(color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary),
                ),
                subtitle: Text(
                  video['id'] ?? '',
                  style: TextStyle(color: _isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () => Navigator.pop(context, video),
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

  Future<List<String>?> _showGttsMultiLanguageSelector() async {
    final languages = [
      {'code': 'ur', 'name': 'Urdu'},
      {'code': 'en', 'name': 'English'},
      {'code': 'fr', 'name': 'French'},
      {'code': 'ar', 'name': 'Arabic'},
    ];
    final selected = <String>{};

    return showDialog<List<String>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: _isDarkMode ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor,
          title: Text(
            'Select One or More Languages',
            style: TextStyle(color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: languages.length,
              itemBuilder: (context, index) {
                final lang = languages[index];
                final code = lang['code']!;
                final isSelected = selected.contains(code);
                return CheckboxListTile(
                  value: isSelected,
                  activeColor: AppTheme.primaryColor,
                  title: Text(
                    lang['name']!,
                    style: TextStyle(color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary),
                  ),
                  subtitle: Text(
                    code,
                    style: TextStyle(color: _isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary),
                  ),
                  onChanged: (checked) {
                    setDialogState(() {
                      if (checked == true) {
                        selected.add(code);
                      } else {
                        selected.remove(code);
                      }
                    });
                  },
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: selected.isEmpty
                  ? null
                  : () => Navigator.pop(context, selected.toList()),
              child: const Text('Generate'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _generateGttsAudioTrack() async {
    try {
      final selectedVideo = await _showVideoSelector();
      if (selectedVideo == null) {
        return;
      }

      final selectedLanguages = await _showGttsMultiLanguageSelector();
      if (selectedLanguages == null || selectedLanguages.isEmpty) {
        return;
      }

      final result = await _audioTrackApiService.generateGttsAudioTracksFromSubtitles(
        videoId: selectedVideo['id']!,
        languages: selectedLanguages,
      );

      if (!mounted) {
        return;
      }

      final generated = (result['generatedTracks'] as List<AudioTrack>? ?? []);
      final failed = (result['failedLanguages'] as List<String>? ?? []);

      if (generated.isNotEmpty) {
        final summary = failed.isEmpty
            ? 'Generated ${generated.length} audio track(s)'
            : 'Generated ${generated.length}, Failed ${failed.length}';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(summary),
            backgroundColor: AppTheme.successColor,
            behavior: SnackBarBehavior.floating,
          ),
        );

        await _loadGTtsTracksForVideo(selectedVideo['id']!);
      } else {
        final failMessage = failed.isNotEmpty ? failed.join(' | ') : 'No tracks generated';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(failMessage),
            backgroundColor: AppTheme.errorColor,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error generating gTTS audio track(s): $e'),
            backgroundColor: AppTheme.errorColor,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _loadGTtsTracksForVideo(String videoId) async {
    try {
      final tracks = await _audioTrackApiService.getGTtsAudioTracksByVideoId(videoId);
      if (mounted) {
        setState(() {
          _gttsAudioTracks = tracks;
          _selectedVideoId = videoId;
        });
      }
    } catch (e) {
      print('Error loading gTTS tracks: $e');
    }
  }

  Future<void> _deleteGTtsTrack(String trackId, String trackLanguage) async {
    try {
      final success = await _audioTrackApiService.deleteGTtsAudioTrack(trackId);
      if (mounted) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Deleted gTTS track: $trackLanguage'),
              backgroundColor: AppTheme.successColor,
              behavior: SnackBarBehavior.floating,
            ),
          );
          if (_selectedVideoId != null) {
            _loadGTtsTracksForVideo(_selectedVideoId!);
          }
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Failed to delete gTTS track'),
              backgroundColor: AppTheme.errorColor,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error deleting gTTS track: $e'),
            backgroundColor: AppTheme.errorColor,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _regenerateGTtsTrack(AudioTrack track) async {
    try {
      final result = await _audioTrackApiService.generateGttsAudioTracksFromSubtitles(
        videoId: track.videoId,
        languages: [track.language],
        isDefault: false,
        bitrate: track.bitrate,
      );
      final generated = (result['generatedTracks'] as List<AudioTrack>? ?? []);

      if (mounted) {
        if (generated.isNotEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Regenerated gTTS track: ${track.languageName}'),
              backgroundColor: AppTheme.successColor,
              behavior: SnackBarBehavior.floating,
            ),
          );
          if (_selectedVideoId != null) {
            _loadGTtsTracksForVideo(_selectedVideoId!);
          }
        } else {
          final failed = (result['failedLanguages'] as List<String>? ?? []);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(failed.isNotEmpty ? failed.join(' | ') : 'Failed to regenerate gTTS track'),
              backgroundColor: AppTheme.errorColor,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error regenerating gTTS track: $e'),
            backgroundColor: AppTheme.errorColor,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: _isDarkMode ? AppTheme.backgroundColor : Colors.white,
      drawer: AdminNavigationDrawer(
        currentRoute: AppRouter.subtitlesLocalization,
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildTopHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSubtitlesTitle(),
                    const SizedBox(height: 24),
                    _buildUploadButton(),
                    const SizedBox(height: 12),
                    _buildGenerateGttsButton(),
                    const SizedBox(height: 24),
                    _buildGTtsTracksPanel(),
                    const SizedBox(height: 24),
                    _buildStatsGrid(),
                    const SizedBox(height: 24),
                    _buildLanguageSupport(),
                    const SizedBox(height: 24),
                    _buildSubtitleFiles(),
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
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: _isDarkMode ? AppTheme.surfaceColor : AppTheme.lightSurfaceVariant,
        border: Border(
          bottom: BorderSide(
            color: _isDarkMode ? AppTheme.cardColor : AppTheme.lightBorderColor,
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            icon: Icon(
              Icons.menu,
              color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
              size: 20,
            ),
            onPressed: () => _scaffoldKey.currentState?.openDrawer(),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              height: 36,
              decoration: BoxDecoration(
                color: _isDarkMode ? AppTheme.cardColor : AppTheme.lightCardColor,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: _isDarkMode
                      ? AppTheme.borderLight
                      : AppTheme.lightBorderColor,
                ),
              ),
              child: TextField(
                style: TextStyle(
                  color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                  fontSize: 12,
                ),
                decoration: InputDecoration(
                  hintText: 'Search subtitles...',
                  hintStyle: TextStyle(
                    color: _isDarkMode ? AppTheme.textTertiary : AppTheme.lightTextSecondary,
                    fontSize: 12,
                  ),
                  prefixIcon: Icon(
                    Icons.search,
                    color: _isDarkMode ? AppTheme.textTertiary : AppTheme.lightTextSecondary,
                    size: 16,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 8),
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          PopupMenuButton(
            icon: Icon(
              Icons.more_vert,
              color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
              size: 20,
            ),
            onSelected: (value) {
              switch (value) {
                case 'theme':
                  setState(() {
                    _isDarkMode = !_isDarkMode;
                  });
                  break;
                case 'notifications':
                  break;
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'theme',
                child: Row(
                  children: [
                    Icon(
                      _isDarkMode ? Icons.light_mode : Icons.dark_mode,
                      size: 18,
                      color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                    ),
                    const SizedBox(width: 8),
                    Text(_isDarkMode ? 'Light Mode' : 'Dark Mode'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'notifications',
                child: Row(
                  children: [
                    Icon(
                      Icons.notifications_outlined,
                      size: 18,
                      color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                    ),
                    const SizedBox(width: 8),
                    const Text('Notifications'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSubtitlesTitle() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Subtitles & Localization',
          style: TextStyle(
            color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Manage subtitle files and language support',
          style: TextStyle(
            color: _isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  Widget _buildUploadButton() {
    return InkWell(
      onTap: _uploadSubtitle,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _isDarkMode ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _isDarkMode ? AppTheme.cardColor : AppTheme.lightBorderColor,
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.upload,
              color: _isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Upload Subtitle Files',
                style: TextStyle(
                  color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor,
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                'Upload',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGenerateGttsButton() {
    return InkWell(
      onTap: _generateGttsAudioTrack,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _isDarkMode ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _isDarkMode ? AppTheme.cardColor : AppTheme.lightBorderColor,
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.record_voice_over,
              color: _isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Generate gTTS Audio (Urdu, English, French, Arabic)',
                style: TextStyle(
                  color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor,
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                'Generate',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGTtsTracksPanel() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Generated gTTS Audio Tracks',
              style: TextStyle(
                color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            TextButton.icon(
              onPressed: () async {
                final selectedVideo = await _showVideoSelector();
                if (selectedVideo != null) {
                  _loadGTtsTracksForVideo(selectedVideo['id']!);
                }
              },
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Load'),
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.primaryColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_selectedVideoId == null)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _isDarkMode ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _isDarkMode ? AppTheme.cardColor : AppTheme.lightBorderColor,
                width: 1,
              ),
            ),
            child: Center(
              child: Text(
                'Load gTTS tracks for a video by clicking "Load" above',
                style: TextStyle(
                  color: _isDarkMode ? AppTheme.textTertiary : AppTheme.lightTextSecondary,
                  fontSize: 13,
                ),
              ),
            ),
          )
        else if (_gttsAudioTracks.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _isDarkMode ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _isDarkMode ? AppTheme.cardColor : AppTheme.lightBorderColor,
                width: 1,
              ),
            ),
            child: Center(
              child: Text(
                'No gTTS tracks generated yet for this video',
                style: TextStyle(
                  color: _isDarkMode ? AppTheme.textTertiary : AppTheme.lightTextSecondary,
                  fontSize: 13,
                ),
              ),
            ),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _gttsAudioTracks.length,
            itemBuilder: (context, index) {
              final track = _gttsAudioTracks[index];
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _isDarkMode ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _isDarkMode ? AppTheme.cardColor : AppTheme.lightBorderColor,
                    width: 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                track.languageName,
                                style: TextStyle(
                                  color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Format: ${track.format?.toUpperCase()} | Bitrate: ${track.bitrate} kbps',
                                style: TextStyle(
                                  color: _isDarkMode ? AppTheme.textTertiary : AppTheme.lightTextSecondary,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Created: ${track.createdAt?.toString().split('.')[0] ?? 'N/A'}',
                                style: TextStyle(
                                  color: _isDarkMode ? AppTheme.textTertiary : AppTheme.lightTextSecondary,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.refresh, size: 18),
                              tooltip: 'Regenerate',
                              onPressed: () => _regenerateGTtsTrack(track),
                              iconSize: 18,
                              padding: const EdgeInsets.all(8),
                              constraints: const BoxConstraints(),
                              color: AppTheme.primaryColor,
                            ),
                            const SizedBox(height: 4),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, size: 18),
                              tooltip: 'Delete',
                              onPressed: () => _deleteGTtsTrack(track.id, track.languageName),
                              iconSize: 18,
                              padding: const EdgeInsets.all(8),
                              constraints: const BoxConstraints(),
                              color: AppTheme.errorColor,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _buildStatsGrid() {
    return Column(
      children: [
        // Info banner
        Container(
          padding: const EdgeInsets.all(16),
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: AppTheme.primaryColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppTheme.primaryColor.withValues(alpha: 0.3),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.info_outline,
                color: AppTheme.primaryColor,
                size: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Upload subtitles and audio tracks when uploading videos in the Upload Video screen for best results.',
                  style: TextStyle(
                    color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
        // First row with 2 cards
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                'Total Languages',
                '11',
                'Supported languages',
                Icons.language,
                0.0,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildStatCard(
                'Subtitle Files',
                '${_subtitles.length}',
                'Total subtitle files',
                Icons.subtitles,
                0.0,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        // Second row with 2 cards
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                'Audio Tracks',
                '${_audioTracks.length}',
                'Total audio tracks',
                Icons.audiotrack,
                0.0,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildStatCard(
                'API Status',
                'Ready',
                'Backend connected',
                Icons.check_circle,
                0.0,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    String subtitle,
    IconData icon,
    double trend,
  ) {
    return Container(
      height: 120,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _isDarkMode ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _isDarkMode ? AppTheme.cardColor : AppTheme.lightBorderColor,
          width: 1,
        ),
        boxShadow: [
          if (!_isDarkMode)
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: _isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Icon(
                icon,
                color: AppTheme.textTertiary,
                size: 16,
              ),
            ],
          ),
          Text(
            value,
            style: TextStyle(
              color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
              fontSize: 24,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
              height: 1.1,
            ),
          ),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: trend >= 0
                      ? AppTheme.successColor.withValues(alpha: 0.1)
                      : AppTheme.errorColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      trend >= 0 ? Icons.trending_up : Icons.trending_down,
                      color: trend >= 0
                          ? AppTheme.successColor
                          : AppTheme.errorColor,
                      size: 10,
                    ),
                    const SizedBox(width: 2),
                    Text(
                      '${trend >= 0 ? '+' : ''}${trend.toStringAsFixed(1)}%',
                      style: TextStyle(
                        color: trend >= 0
                            ? AppTheme.successColor
                            : AppTheme.errorColor,
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  subtitle,
                  style: TextStyle(
                    color: _isDarkMode ? AppTheme.textSecondary : AppTheme.textTertiary,
                    fontSize: 10,
                    fontWeight: FontWeight.w400,
                    height: 1.2,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLanguageSupport() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _isDarkMode ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _isDarkMode ? AppTheme.cardColor : AppTheme.lightBorderColor,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Language Support Matrix',
            style: TextStyle(
              color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _buildLanguageItem(
                      'English',
                      '100%',
                      AppTheme.successColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildLanguageItem(
                      'Spanish',
                      '95%',
                      AppTheme.successColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildLanguageItem(
                      'French',
                      '87%',
                      AppTheme.primaryColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildLanguageItem(
                      'German',
                      '82%',
                      AppTheme.primaryColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildLanguageItem(
                      'Italian',
                      '75%',
                      AppTheme.warningColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildLanguageItem(
                      'Portuguese',
                      '68%',
                      AppTheme.warningColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildLanguageItem(
                      'Arabic',
                      '90%',
                      AppTheme.successColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildLanguageItem(
                      'Urdu',
                      '88%',
                      AppTheme.primaryColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildLanguageItem(
                      'Japanese',
                      '45%',
                      AppTheme.errorColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildLanguageItem(
                      'Korean',
                      '32%',
                      AppTheme.errorColor,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLanguageItem(String language, String coverage, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _isDarkMode ? AppTheme.cardColor : AppTheme.lightSurfaceVariant,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Text(
            language,
            style: TextStyle(
              color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            coverage,
            style: TextStyle(
              color: color,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubtitleFiles() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _isDarkMode ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _isDarkMode ? AppTheme.cardColor : AppTheme.lightBorderColor,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Recent Subtitle Files',
                style: TextStyle(
                  color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Text(
                '${_subtitles.length} files',
                style: TextStyle(
                  color: _isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(32.0),
                child: CircularProgressIndicator(),
              ),
            )
          else if (_subtitles.isEmpty)
            Container(
              padding: const EdgeInsets.all(32),
              child: Column(
                children: [
                  Icon(
                    Icons.subtitles_off,
                    size: 48,
                    color: _isDarkMode ? AppTheme.lightTextSecondary : AppTheme.textSecondary,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No subtitle files yet',
                    style: TextStyle(
                      color: _isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Upload subtitles when adding videos in the Upload Video screen',
                    style: TextStyle(
                      color: AppTheme.textTertiary,
                      fontSize: 12,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          else
            Column(
              children: _subtitles
                  .map((subtitle) => _buildRealSubtitleCard(subtitle))
                  .toList(),
            ),
        ],
      ),
    );
  }
  
  Widget _buildRealSubtitleCard(Subtitle subtitle) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _isDarkMode ? AppTheme.cardColor : AppTheme.lightSurfaceVariant,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: _isDarkMode ? AppTheme.borderLight : AppTheme.lightBorderColor,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      subtitle.languageName,
                      style: TextStyle(
                        color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${subtitle.language.toUpperCase()} • ${subtitle.format.toUpperCase()} • ${subtitle.fileName}',
                      style: TextStyle(
                        color: _isDarkMode
                            ? AppTheme.textSecondary
                            : AppTheme.lightTextSecondary,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.successColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  'Active',
                  style: TextStyle(
                    color: AppTheme.successColor,
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'View',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: _isDarkMode ? AppTheme.lightTextSecondary! : AppTheme.textSecondary!,
                  ),
                ),
                child: Text(
                  'Delete',
                  style: TextStyle(
                    color: _isDarkMode ? AppTheme.lightBorderColor : AppTheme.lightTextPrimary,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSubtitleFileCard(SubtitleFile file) { // ignore: unused_element
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _isDarkMode ? AppTheme.cardColor : AppTheme.lightSurfaceVariant,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: _isDarkMode ? AppTheme.borderLight : AppTheme.lightBorderColor,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      file.contentTitle,
                      style: TextStyle(
                        color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${file.language} • ${file.fileSize} • ${file.uploadDate}',
                      style: TextStyle(
                        color: _isDarkMode
                            ? AppTheme.textSecondary
                            : AppTheme.lightTextSecondary,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: _getStatusColor(file.status).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      file.status,
                      style: TextStyle(
                        color: _getStatusColor(file.status),
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: _getQualityColor(file.quality).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      file.quality,
                      style: TextStyle(
                        color: _getQualityColor(file.quality),
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'View',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: _isDarkMode ? AppTheme.lightTextSecondary! : AppTheme.textSecondary!,
                  ),
                ),
                child: Text(
                  'Edit',
                  style: TextStyle(
                    color: _isDarkMode ? AppTheme.lightBorderColor : AppTheme.lightTextPrimary,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Spacer(),
              Icon(
                Icons.more_vert,
                color: AppTheme.textTertiary,
                size: 16,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Complete':
        return AppTheme.successColor;
      case 'In Progress':
        return AppTheme.warningColor;
      case 'Pending':
        return AppTheme.primaryColor;
      default:
        return _isDarkMode ? AppTheme.textSecondary! : AppTheme.lightTextSecondary!;
    }
  }

  Color _getQualityColor(String quality) {
    switch (quality) {
      case 'High':
        return AppTheme.successColor;
      case 'Medium':
        return AppTheme.warningColor;
      case 'Low':
        return AppTheme.errorColor;
      default:
        return _isDarkMode ? AppTheme.textSecondary! : AppTheme.lightTextSecondary!;
    }
  }
}

class SubtitleFile {
  final String id;
  final String contentTitle;
  final String language;
  final String status;
  final String quality;
  final String uploadDate;
  final String fileSize;

  SubtitleFile({
    required this.id,
    required this.contentTitle,
    required this.language,
    required this.status,
    required this.quality,
    required this.uploadDate,
    required this.fileSize,
  });
}
