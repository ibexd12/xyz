class AudioTrack {
  final String id;
  final String videoId;
  final String language;
  final String languageName;
  final String url;
  final String fileName;
  final String format;
  final bool isDefault;
  final int bitrate;
  final DateTime createdAt;

  AudioTrack({
    required this.id,
    required this.videoId,
    required this.language,
    required this.languageName,
    required this.url,
    required this.fileName,
    required this.format,
    required this.isDefault,
    required this.bitrate,
    required this.createdAt,
  });

  factory AudioTrack.fromJson(Map<String, dynamic> json) {
    return AudioTrack(
      id: json['id'] ?? '',
      videoId: json['videoId'] ?? '',
      language: json['language'] ?? '',
      languageName: json['languageName'] ?? '',
      url: json['url'] ?? '',
      fileName: json['fileName'] ?? '',
      format: json['format'] ?? 'mp3',
      isDefault: json['isDefault'] ?? false,
      bitrate: json['bitrate'] ?? 128,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'videoId': videoId,
      'language': language,
      'languageName': languageName,
      'url': url,
      'fileName': fileName,
      'format': format,
      'isDefault': isDefault,
      'bitrate': bitrate,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}
