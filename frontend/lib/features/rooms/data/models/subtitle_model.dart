class Subtitle {
  final String id;
  final String videoId;
  final String language;
  final String languageName;
  final String url;
  final String fileName;
  final String format;
  final bool isDefault;
  final DateTime createdAt;

  Subtitle({
    required this.id,
    required this.videoId,
    required this.language,
    required this.languageName,
    required this.url,
    required this.fileName,
    required this.format,
    required this.isDefault,
    required this.createdAt,
  });

  factory Subtitle.fromJson(Map<String, dynamic> json) {
    return Subtitle(
      id: json['id'] ?? '',
      videoId: json['videoId'] ?? '',
      language: json['language'] ?? '',
      languageName: json['languageName'] ?? '',
      url: json['url'] ?? '',
      fileName: json['fileName'] ?? '',
      format: json['format'] ?? 'srt',
      isDefault: json['isDefault'] ?? false,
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
      'createdAt': createdAt.toIso8601String(),
    };
  }
}
