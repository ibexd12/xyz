import 'package:logging/logging.dart';
import '../models/srt_subtitle.dart';
import 'subtitle_cache_service.dart';
import 'audio_extractor_service.dart';
import 'speech_to_text_service.dart';

/// Orchestrates the complete subtitle generation process
/// Coordinates cache checking, audio extraction, speech recognition, and caching
class SubtitleGenerationOrchestrator {
  static final SubtitleGenerationOrchestrator _instance =
      SubtitleGenerationOrchestrator._internal();
  factory SubtitleGenerationOrchestrator() => _instance;
  SubtitleGenerationOrchestrator._internal();

  final _logger = Logger('SubtitleGenerationOrchestrator');
  final _cacheService = SubtitleCacheService();
  final _audioExtractor = AudioExtractorService();
  final _speechToText = SpeechToTextService();

  bool _isGenerating = false;
  String? _currentVideoId;

  bool get isGenerating => _isGenerating;
  String? get currentVideoId => _currentVideoId;

  /// Generate subtitles for a video
  /// Returns stream of generation states
  Stream<OrchestrationState> generateSubtitles({
    required String videoId,
    required String videoUrl,
    String language = 'en',
  }) async* {
    try {
      _logger.info('Starting subtitle generation for video: $videoId');
      _isGenerating = true;
      _currentVideoId = videoId;

      // Step 1: Check cache
      yield OrchestrationState(
        status: OrchestrationStatus.checkingCache,
        progress: 0.0,
        message: 'Checking cache...',
      );

      final cachedSubtitle = await _cacheService.loadSubtitle(videoId, language);
      if (cachedSubtitle != null) {
        _logger.info('Found cached subtitle for video: $videoId');
        
        yield OrchestrationState(
          status: OrchestrationStatus.completed,
          progress: 1.0,
          message: 'Loaded from cache',
          srtContent: cachedSubtitle,
          fromCache: true,
        );

        _isGenerating = false;
        _currentVideoId = null;
        return;
      }

      _logger.info('No cached subtitle found, generating new one');

      // Step 2: Initialize speech recognition
      yield OrchestrationState(
        status: OrchestrationStatus.initializing,
        progress: 0.1,
        message: 'Initializing speech recognition...',
      );

      final initialized = await _speechToText.initialize();
      if (!initialized) {
        throw Exception('Failed to initialize speech recognition');
      }

      // Step 3: Extract audio from video
      yield OrchestrationState(
        status: OrchestrationStatus.extractingAudio,
        progress: 0.2,
        message: 'Extracting audio from video...',
      );

      late String audioFilePath;
      try {
        audioFilePath = await _audioExtractor.extractAudioFile(videoUrl);
        _logger.info('Audio extracted: $audioFilePath');
      } catch (e) {
        _logger.severe('Failed to extract audio: $e');
        throw Exception('Failed to extract audio from video: $e');
      }

      // Step 4: Process audio with speech recognition
      yield OrchestrationState(
        status: OrchestrationStatus.processing,
        progress: 0.3,
        message: 'Processing audio...',
      );

      SrtSubtitle? subtitle;
      
      try {
        await for (final progress in _speechToText.generateSubtitlesWithProgress(audioFilePath)) {
          // Map speech-to-text progress to orchestration progress (30% - 90%)
          final mappedProgress = 0.3 + (progress.progress * 0.6);
          
          yield OrchestrationState(
            status: OrchestrationStatus.processing,
            progress: mappedProgress,
            message: progress.message,
          );

          if (progress.isCompleted && progress.subtitle != null) {
            subtitle = progress.subtitle;
          } else if (progress.isError) {
            throw Exception(progress.errorMessage ?? 'Speech recognition failed');
          }
        }
      } finally {
        // Clean up audio file
        await _audioExtractor.cleanupAudioFile(audioFilePath);
      }

      if (subtitle == null || subtitle.isEmpty) {
        throw Exception('No speech detected in video');
      }

      _logger.info('Generated ${subtitle.entries.length} subtitle entries');

      // Step 5: Format as SRT and save to cache
      yield OrchestrationState(
        status: OrchestrationStatus.caching,
        progress: 0.95,
        message: 'Saving to cache...',
      );

      final srtContent = subtitle.toSrtString();
      
      try {
        await _cacheService.saveSubtitle(videoId, language, srtContent);
        _logger.info('Subtitle saved to cache');
      } catch (e) {
        _logger.warning('Failed to save to cache: $e');
        // Continue anyway, we have the subtitle
      }

      // Step 6: Complete
      yield OrchestrationState(
        status: OrchestrationStatus.completed,
        progress: 1.0,
        message: 'Subtitles generated successfully',
        srtContent: srtContent,
        fromCache: false,
      );

      _isGenerating = false;
      _currentVideoId = null;

      _logger.info('Subtitle generation completed successfully');
    } catch (e) {
      _logger.severe('Subtitle generation failed: $e');
      
      _isGenerating = false;
      _currentVideoId = null;

      yield OrchestrationState(
        status: OrchestrationStatus.error,
        progress: 0.0,
        message: 'Failed to generate subtitles',
        errorMessage: e.toString(),
      );
    }
  }

  /// Cancel ongoing generation
  Future<void> cancelGeneration() async {
    if (_isGenerating) {
      _logger.info('Cancelling subtitle generation');
      
      await _speechToText.cancelGeneration();
      await _audioExtractor.cleanupTempFiles();
      
      _isGenerating = false;
      _currentVideoId = null;
    }
  }

  /// Check if subtitle exists in cache
  Future<bool> hasSubtitleInCache(String videoId, String language) async {
    return await _cacheService.hasSubtitle(videoId, language);
  }

  /// Load subtitle from cache only
  Future<String?> loadFromCache(String videoId, String language) async {
    return await _cacheService.loadSubtitle(videoId, language);
  }

  /// Clear subtitle cache
  Future<void> clearCache() async {
    await _cacheService.clearCache();
  }

  /// Get cache statistics
  Future<CacheStatistics> getCacheStatistics() async {
    return await _cacheService.getStatistics();
  }
}

/// Status of the orchestration process
enum OrchestrationStatus {
  idle,
  checkingCache,
  initializing,
  extractingAudio,
  processing,
  caching,
  completed,
  error,
}

/// State of the orchestration process
class OrchestrationState {
  final OrchestrationStatus status;
  final double progress; // 0.0 to 1.0
  final String message;
  final String? errorMessage;
  final String? srtContent;
  final bool fromCache;

  OrchestrationState({
    required this.status,
    required this.progress,
    required this.message,
    this.errorMessage,
    this.srtContent,
    this.fromCache = false,
  });

  bool get isCompleted => status == OrchestrationStatus.completed;
  bool get isError => status == OrchestrationStatus.error;
  bool get isProcessing => 
      status == OrchestrationStatus.processing ||
      status == OrchestrationStatus.extractingAudio ||
      status == OrchestrationStatus.initializing;

  int get progressPercentage => (progress * 100).toInt();

  String get statusMessage {
    switch (status) {
      case OrchestrationStatus.idle:
        return 'Idle';
      case OrchestrationStatus.checkingCache:
        return 'Checking cache';
      case OrchestrationStatus.initializing:
        return 'Initializing';
      case OrchestrationStatus.extractingAudio:
        return 'Extracting audio';
      case OrchestrationStatus.processing:
        return 'Processing';
      case OrchestrationStatus.caching:
        return 'Caching';
      case OrchestrationStatus.completed:
        return fromCache ? 'Loaded from cache' : 'Generated successfully';
      case OrchestrationStatus.error:
        return 'Error';
    }
  }

  @override
  String toString() => 'OrchestrationState($status, ${progressPercentage}%, $message)';
}
