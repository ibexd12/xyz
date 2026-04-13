import 'package:logging/logging.dart';

/// Service for managing audio extraction metadata
/// Note: Actual audio extraction is handled by speech_to_text listening to device audio
class AudioExtractorService {
  static final AudioExtractorService _instance = AudioExtractorService._internal();
  factory AudioExtractorService() => _instance;
  AudioExtractorService._internal();

  final _logger = Logger('AudioExtractorService');

  /// Prepare for audio extraction (validation only)
  /// Returns the video URL if valid
  Future<String> extractAudioFile(String videoPath) async {
    try {
      _logger.info('Preparing audio extraction for video: $videoPath');
      
      // Validate video URL
      if (videoPath.isEmpty) {
        throw Exception('Video path is empty');
      }
      
      // Return video path - speech recognition will listen to device audio
      // while video plays
      _logger.info('Video path validated: $videoPath');
      return videoPath;
    } catch (e) {
      _logger.severe('Failed to prepare audio extraction: $e');
      rethrow;
    }
  }

  /// Clean up temporary files (no-op since we don't create temp files)
  Future<void> cleanupTempFiles() async {
    _logger.info('Cleanup called (no temp files to clean)');
  }

  /// Clean up specific audio file (no-op)
  Future<void> cleanupAudioFile(String audioPath) async {
    _logger.info('Cleanup audio file called: $audioPath (no-op)');
  }
}
