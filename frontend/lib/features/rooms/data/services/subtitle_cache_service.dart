import 'dart:io';
import 'dart:convert';
import 'package:path_provider/path_provider.dart';
import 'package:logging/logging.dart';

/// Service for caching generated subtitles locally
class SubtitleCacheService {
  static final SubtitleCacheService _instance = SubtitleCacheService._internal();
  factory SubtitleCacheService() => _instance;
  SubtitleCacheService._internal();

  final _logger = Logger('SubtitleCacheService');
  static const String _cacheDir = 'subtitle_cache';
  static const String _metadataFile = 'cache_metadata.json';
  static const int _maxCacheSizeBytes = 100 * 1024 * 1024; // 100MB

  /// Get the cache directory
  Future<Directory> _getCacheDirectory() async {
    final appDir = await getApplicationDocumentsDirectory();
    final cacheDir = Directory('${appDir.path}/$_cacheDir');
    
    if (!await cacheDir.exists()) {
      await cacheDir.create(recursive: true);
    }
    
    return cacheDir;
  }

  /// Get cache metadata file
  Future<File> _getMetadataFile() async {
    final cacheDir = await _getCacheDirectory();
    return File('${cacheDir.path}/$_metadataFile');
  }

  /// Load cache metadata
  Future<Map<String, CacheMetadata>> _loadMetadata() async {
    try {
      final metadataFile = await _getMetadataFile();
      
      if (!await metadataFile.exists()) {
        return {};
      }

      final content = await metadataFile.readAsString();
      final json = jsonDecode(content) as Map<String, dynamic>;
      
      return json.map((key, value) => 
        MapEntry(key, CacheMetadata.fromJson(value as Map<String, dynamic>))
      );
    } catch (e) {
      _logger.warning('Failed to load cache metadata: $e');
      return {};
    }
  }

  /// Save cache metadata
  Future<void> _saveMetadata(Map<String, CacheMetadata> metadata) async {
    try {
      final metadataFile = await _getMetadataFile();
      final json = metadata.map((key, value) => MapEntry(key, value.toJson()));
      await metadataFile.writeAsString(jsonEncode(json));
    } catch (e) {
      _logger.severe('Failed to save cache metadata: $e');
    }
  }

  /// Generate cache key
  String _getCacheKey(String videoId, String language) {
    return '${videoId}_${language}_auto';
  }

  /// Get cache file path
  Future<String> _getCacheFilePath(String videoId, String language) async {
    final cacheDir = await _getCacheDirectory();
    final key = _getCacheKey(videoId, language);
    return '${cacheDir.path}/$key.srt';
  }

  /// Save subtitle to cache
  Future<void> saveSubtitle(
    String videoId,
    String language,
    String srtContent,
  ) async {
    try {
      final filePath = await _getCacheFilePath(videoId, language);
      final file = File(filePath);
      
      await file.writeAsString(srtContent);
      
      final fileSize = await file.length();
      final metadata = await _loadMetadata();
      final key = _getCacheKey(videoId, language);
      
      metadata[key] = CacheMetadata(
        videoId: videoId,
        language: language,
        cachedAt: DateTime.now(),
        lastAccessed: DateTime.now(),
        fileSize: fileSize,
        filePath: filePath,
      );
      
      await _saveMetadata(metadata);
      
      _logger.info('Saved subtitle to cache: $key (${fileSize} bytes)');
      
      // Check and manage cache size
      await manageCacheSize();
    } catch (e) {
      _logger.severe('Failed to save subtitle to cache: $e');
      rethrow;
    }
  }

  /// Load subtitle from cache
  Future<String?> loadSubtitle(String videoId, String language) async {
    try {
      final filePath = await _getCacheFilePath(videoId, language);
      final file = File(filePath);
      
      if (!await file.exists()) {
        _logger.info('Subtitle not found in cache: ${_getCacheKey(videoId, language)}');
        return null;
      }

      // Update last accessed time
      final metadata = await _loadMetadata();
      final key = _getCacheKey(videoId, language);
      
      if (metadata.containsKey(key)) {
        metadata[key] = metadata[key]!.copyWith(lastAccessed: DateTime.now());
        await _saveMetadata(metadata);
      }

      final content = await file.readAsString();
      _logger.info('Loaded subtitle from cache: $key');
      
      return content;
    } catch (e) {
      _logger.warning('Failed to load subtitle from cache: $e');
      return null;
    }
  }

  /// Check if subtitle exists in cache
  Future<bool> hasSubtitle(String videoId, String language) async {
    try {
      final filePath = await _getCacheFilePath(videoId, language);
      final file = File(filePath);
      return await file.exists();
    } catch (e) {
      _logger.warning('Failed to check subtitle existence: $e');
      return false;
    }
  }

  /// Delete subtitle from cache
  Future<void> deleteSubtitle(String videoId, String language) async {
    try {
      final filePath = await _getCacheFilePath(videoId, language);
      final file = File(filePath);
      
      if (await file.exists()) {
        await file.delete();
      }

      final metadata = await _loadMetadata();
      final key = _getCacheKey(videoId, language);
      metadata.remove(key);
      await _saveMetadata(metadata);
      
      _logger.info('Deleted subtitle from cache: $key');
    } catch (e) {
      _logger.warning('Failed to delete subtitle from cache: $e');
    }
  }

  /// Clear all cached subtitles
  Future<void> clearCache() async {
    try {
      final cacheDir = await _getCacheDirectory();
      
      if (await cacheDir.exists()) {
        await cacheDir.delete(recursive: true);
        await cacheDir.create();
      }

      _logger.info('Cleared all subtitle cache');
    } catch (e) {
      _logger.severe('Failed to clear cache: $e');
    }
  }

  /// Get total cache size in bytes
  Future<int> getCacheSize() async {
    try {
      final cacheDir = await _getCacheDirectory();
      int totalSize = 0;

      await for (final entity in cacheDir.list(recursive: true)) {
        if (entity is File) {
          totalSize += await entity.length();
        }
      }

      return totalSize;
    } catch (e) {
      _logger.warning('Failed to calculate cache size: $e');
      return 0;
    }
  }

  /// Manage cache size - delete oldest entries if exceeding limit
  Future<void> manageCacheSize() async {
    try {
      final cacheSize = await getCacheSize();
      
      if (cacheSize <= _maxCacheSizeBytes) {
        return;
      }

      _logger.info('Cache size ($cacheSize bytes) exceeds limit ($_maxCacheSizeBytes bytes), cleaning up...');

      final metadata = await _loadMetadata();
      final entries = metadata.values.toList();
      
      // Sort by last accessed time (oldest first)
      entries.sort((a, b) => a.lastAccessed.compareTo(b.lastAccessed));

      // Delete oldest entries until under limit
      for (final entry in entries) {
        await deleteSubtitle(entry.videoId, entry.language);
        
        final newSize = await getCacheSize();
        if (newSize <= _maxCacheSizeBytes) {
          _logger.info('Cache cleaned up, new size: $newSize bytes');
          break;
        }
      }
    } catch (e) {
      _logger.severe('Failed to manage cache size: $e');
    }
  }

  /// Get cache statistics
  Future<CacheStatistics> getStatistics() async {
    try {
      final metadata = await _loadMetadata();
      final size = await getCacheSize();
      
      return CacheStatistics(
        totalEntries: metadata.length,
        totalSizeBytes: size,
        oldestEntry: metadata.values.isEmpty 
          ? null 
          : metadata.values.reduce((a, b) => 
              a.cachedAt.isBefore(b.cachedAt) ? a : b
            ).cachedAt,
        newestEntry: metadata.values.isEmpty 
          ? null 
          : metadata.values.reduce((a, b) => 
              a.cachedAt.isAfter(b.cachedAt) ? a : b
            ).cachedAt,
      );
    } catch (e) {
      _logger.warning('Failed to get cache statistics: $e');
      return CacheStatistics(
        totalEntries: 0,
        totalSizeBytes: 0,
        oldestEntry: null,
        newestEntry: null,
      );
    }
  }
}

/// Cache metadata for a single subtitle file
class CacheMetadata {
  final String videoId;
  final String language;
  final DateTime cachedAt;
  final DateTime lastAccessed;
  final int fileSize;
  final String filePath;

  CacheMetadata({
    required this.videoId,
    required this.language,
    required this.cachedAt,
    required this.lastAccessed,
    required this.fileSize,
    required this.filePath,
  });

  Map<String, dynamic> toJson() => {
    'videoId': videoId,
    'language': language,
    'cachedAt': cachedAt.toIso8601String(),
    'lastAccessed': lastAccessed.toIso8601String(),
    'fileSize': fileSize,
    'filePath': filePath,
  };

  factory CacheMetadata.fromJson(Map<String, dynamic> json) => CacheMetadata(
    videoId: json['videoId'] as String,
    language: json['language'] as String,
    cachedAt: DateTime.parse(json['cachedAt'] as String),
    lastAccessed: DateTime.parse(json['lastAccessed'] as String),
    fileSize: json['fileSize'] as int,
    filePath: json['filePath'] as String,
  );

  CacheMetadata copyWith({
    String? videoId,
    String? language,
    DateTime? cachedAt,
    DateTime? lastAccessed,
    int? fileSize,
    String? filePath,
  }) => CacheMetadata(
    videoId: videoId ?? this.videoId,
    language: language ?? this.language,
    cachedAt: cachedAt ?? this.cachedAt,
    lastAccessed: lastAccessed ?? this.lastAccessed,
    fileSize: fileSize ?? this.fileSize,
    filePath: filePath ?? this.filePath,
  );
}

/// Cache statistics
class CacheStatistics {
  final int totalEntries;
  final int totalSizeBytes;
  final DateTime? oldestEntry;
  final DateTime? newestEntry;

  CacheStatistics({
    required this.totalEntries,
    required this.totalSizeBytes,
    this.oldestEntry,
    this.newestEntry,
  });

  String get totalSizeMB => (totalSizeBytes / (1024 * 1024)).toStringAsFixed(2);
}
