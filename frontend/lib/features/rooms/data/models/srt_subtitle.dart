import 'package:logging/logging.dart';

/// Represents a complete SRT subtitle file
class SrtSubtitle {
  final List<SrtEntry> entries;

  SrtSubtitle(this.entries);

  static final _logger = Logger('SrtSubtitle');

  /// Parse SRT string to SrtSubtitle object
  factory SrtSubtitle.parse(String srtContent) {
    final entries = <SrtEntry>[];
    
    try {
      // Split by double newline to get individual entries
      final blocks = srtContent.trim().split(RegExp(r'\n\s*\n'));
      
      for (final block in blocks) {
        if (block.trim().isEmpty) continue;
        
        final lines = block.trim().split('\n');
        if (lines.length < 3) continue;
        
        try {
          // Parse index
          final index = int.parse(lines[0].trim());
          
          // Parse timestamp line
          final timestampLine = lines[1].trim();
          final timestamps = timestampLine.split('-->');
          if (timestamps.length != 2) continue;
          
          final startTime = _parseTimestamp(timestamps[0].trim());
          final endTime = _parseTimestamp(timestamps[1].trim());
          
          // Parse text (can be multiple lines)
          final text = lines.sublist(2).join('\n').trim();
          
          if (text.isNotEmpty) {
            entries.add(SrtEntry(
              index: index,
              startTime: startTime,
              endTime: endTime,
              text: text,
            ));
          }
        } catch (e) {
          _logger.warning('Failed to parse SRT entry: $e');
          continue;
        }
      }
    } catch (e) {
      _logger.severe('Failed to parse SRT content: $e');
    }
    
    return SrtSubtitle(entries);
  }

  /// Parse timestamp string (HH:MM:SS,mmm) to Duration
  static Duration _parseTimestamp(String timestamp) {
    // Format: HH:MM:SS,mmm or HH:MM:SS.mmm
    final parts = timestamp.replaceAll(',', '.').split(':');
    if (parts.length != 3) {
      throw FormatException('Invalid timestamp format: $timestamp');
    }
    
    final hours = int.parse(parts[0]);
    final minutes = int.parse(parts[1]);
    final secondsParts = parts[2].split('.');
    final seconds = int.parse(secondsParts[0]);
    final milliseconds = secondsParts.length > 1 
      ? int.parse(secondsParts[1].padRight(3, '0').substring(0, 3))
      : 0;
    
    return Duration(
      hours: hours,
      minutes: minutes,
      seconds: seconds,
      milliseconds: milliseconds,
    );
  }

  /// Convert to SRT string format
  String toSrtString() {
    return entries.map((entry) => entry.toSrtFormat()).join('\n\n');
  }

  /// Get subtitle text at specific timestamp
  String? getTextAtTime(Duration timestamp) {
    for (final entry in entries) {
      if (timestamp >= entry.startTime && timestamp <= entry.endTime) {
        return entry.text;
      }
    }
    return null;
  }

  /// Get subtitle entry at specific timestamp
  SrtEntry? getEntryAtTime(Duration timestamp) {
    for (final entry in entries) {
      if (timestamp >= entry.startTime && timestamp <= entry.endTime) {
        return entry;
      }
    }
    return null;
  }

  /// Check if subtitle is empty
  bool get isEmpty => entries.isEmpty;

  /// Get total duration
  Duration? get totalDuration {
    if (entries.isEmpty) return null;
    return entries.last.endTime;
  }

  @override
  String toString() => 'SrtSubtitle(${entries.length} entries)';
}

/// Represents a single SRT subtitle entry
class SrtEntry {
  final int index;
  final Duration startTime;
  final Duration endTime;
  final String text;

  SrtEntry({
    required this.index,
    required this.startTime,
    required this.endTime,
    required this.text,
  });

  /// Format timestamp as HH:MM:SS,mmm
  static String formatTimestamp(Duration duration) {
    final hours = duration.inHours.toString().padLeft(2, '0');
    final minutes = (duration.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    final milliseconds = (duration.inMilliseconds % 1000).toString().padLeft(3, '0');
    
    return '$hours:$minutes:$seconds,$milliseconds';
  }

  /// Format timestamp range (start --> end)
  String formatTimestampRange() {
    return '${formatTimestamp(startTime)} --> ${formatTimestamp(endTime)}';
  }

  /// Format complete SRT entry
  String toSrtFormat() {
    return '$index\n${formatTimestampRange()}\n$text';
  }

  /// Get duration of this subtitle entry
  Duration get duration => endTime - startTime;

  /// Check if timestamp is within this entry's time range
  bool containsTimestamp(Duration timestamp) {
    return timestamp >= startTime && timestamp <= endTime;
  }

  /// Create a copy with modified fields
  SrtEntry copyWith({
    int? index,
    Duration? startTime,
    Duration? endTime,
    String? text,
  }) {
    return SrtEntry(
      index: index ?? this.index,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      text: text ?? this.text,
    );
  }

  @override
  String toString() => 'SrtEntry($index: ${formatTimestampRange()})';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SrtEntry &&
        other.index == index &&
        other.startTime == startTime &&
        other.endTime == endTime &&
        other.text == text;
  }

  @override
  int get hashCode => Object.hash(index, startTime, endTime, text);
}

/// Builder class for creating SRT subtitles programmatically
class SrtSubtitleBuilder {
  final List<SrtEntry> _entries = [];
  int _nextIndex = 1;

  /// Add a subtitle entry
  void addEntry({
    required Duration startTime,
    required Duration endTime,
    required String text,
  }) {
    if (text.trim().isEmpty) return;
    
    _entries.add(SrtEntry(
      index: _nextIndex++,
      startTime: startTime,
      endTime: endTime,
      text: text.trim(),
    ));
  }

  /// Add entry with automatic index
  void add(Duration startTime, Duration endTime, String text) {
    addEntry(startTime: startTime, endTime: endTime, text: text);
  }

  /// Build the SrtSubtitle
  SrtSubtitle build() {
    // Sort entries by start time
    _entries.sort((a, b) => a.startTime.compareTo(b.startTime));
    
    // Reindex entries
    for (int i = 0; i < _entries.length; i++) {
      _entries[i] = _entries[i].copyWith(index: i + 1);
    }
    
    return SrtSubtitle(_entries);
  }

  /// Clear all entries
  void clear() {
    _entries.clear();
    _nextIndex = 1;
  }

  /// Get current entry count
  int get entryCount => _entries.length;
}
