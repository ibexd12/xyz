import 'package:speech_to_text/speech_to_text.dart';
import 'package:logging/logging.dart';

/// Service to initialize and manage speech recognition availability
/// Uses OS-level speech recognition (no manual model download needed)
class SpeechRecognitionInitializer {
  static final SpeechRecognitionInitializer _instance =
      SpeechRecognitionInitializer._internal();
  factory SpeechRecognitionInitializer() => _instance;
  SpeechRecognitionInitializer._internal();

  final _logger = Logger('SpeechRecognitionInitializer');
  final SpeechToText _speechToText = SpeechToText();
  
  bool _isInitialized = false;
  bool _isAvailable = false;
  String? _errorMessage;

  bool get isInitialized => _isInitialized;
  bool get isAvailable => _isAvailable;
  String? get errorMessage => _errorMessage;

  /// Initialize speech recognition and check availability
  Future<bool> initialize() async {
    if (_isInitialized) {
      return _isAvailable;
    }

    try {
      _logger.info('Initializing speech recognition...');
      
      // Initialize speech recognition
      _isAvailable = await _speechToText.initialize(
        onError: (error) {
          _logger.severe('Speech recognition error: ${error.errorMsg}');
          _errorMessage = error.errorMsg;
        },
        onStatus: (status) {
          _logger.info('Speech recognition status: $status');
        },
      );

      _isInitialized = true;

      if (_isAvailable) {
        _logger.info('Speech recognition initialized successfully');
        
        // Log available locales
        final locales = await _speechToText.locales();
        _logger.info('Available locales: ${locales.length}');
        
        // Check for English locale
        final englishLocale = locales.firstWhere(
          (locale) => locale.localeId.startsWith('en'),
          orElse: () => locales.first,
        );
        _logger.info('Using locale: ${englishLocale.localeId}');
      } else {
        _errorMessage = 'Speech recognition not available on this device';
        _logger.warning(_errorMessage);
      }

      return _isAvailable;
    } catch (e) {
      _logger.severe('Failed to initialize speech recognition: $e');
      _errorMessage = e.toString();
      _isInitialized = true;
      _isAvailable = false;
      return false;
    }
  }

  /// Check if speech recognition is available without initializing
  Future<bool> checkAvailability() async {
    if (_isInitialized) {
      return _isAvailable;
    }
    return await initialize();
  }

  /// Get the speech recognition instance
  SpeechToText get speechToText => _speechToText;

  /// Reset initialization state (for testing)
  void reset() {
    _isInitialized = false;
    _isAvailable = false;
    _errorMessage = null;
  }
}
