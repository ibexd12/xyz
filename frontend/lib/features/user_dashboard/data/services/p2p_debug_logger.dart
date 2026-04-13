import 'dart:io';
import 'package:path_provider/path_provider.dart';

/// Debug logger for P2P that writes to file
class P2PDebugLogger {
  static final P2PDebugLogger _instance = P2PDebugLogger._internal();
  factory P2PDebugLogger() => _instance;
  P2PDebugLogger._internal();

  File? _logFile;
  bool _initialized = false;

  /// Initialize logger
  Future<void> initialize() async {
    if (_initialized) return;

    try {
      final directory = await getApplicationDocumentsDirectory();
      final timestamp = DateTime.now().toIso8601String().replaceAll(':', '-');
      _logFile = File('${directory.path}/p2p_debug_$timestamp.txt');
      await _logFile!.writeAsString('=== P2P Debug Log Started ===\n');
      _initialized = true;
      print('📝 P2P Logger: Logging to ${_logFile!.path}');
    } catch (e) {
      print('❌ P2P Logger: Failed to initialize: $e');
    }
  }

  /// Log message
  void log(String message) {
    final timestamp = DateTime.now().toIso8601String();
    final logMessage = '[$timestamp] $message';
    
    // Print to console
    print(logMessage);
    
    // Write to file
    if (_initialized && _logFile != null) {
      try {
        _logFile!.writeAsStringSync('$logMessage\n', mode: FileMode.append);
      } catch (e) {
        print('❌ P2P Logger: Failed to write: $e');
      }
    }
  }

  /// Get log file path
  String? getLogPath() {
    return _logFile?.path;
  }
}
