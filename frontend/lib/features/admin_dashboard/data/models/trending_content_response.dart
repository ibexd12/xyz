import 'content_item.dart';

/// Trending Content Response
class TrendingContentResponse {
  final List<ContentItem> content;
  final int total;

  TrendingContentResponse({required this.content, required this.total});

  factory TrendingContentResponse.fromJson(Map<String, dynamic> json) {
    // Handle both array response and object with content property
    if (json is List) {
      return TrendingContentResponse(
        content: (json as List<dynamic>)
            .map((item) => ContentItem.fromJson(item as Map<String, dynamic>))
            .toList(),
        total: (json as List).length,
      );
    }

    return TrendingContentResponse(
      content: (json['content'] as List<dynamic>)
          .map((item) => ContentItem.fromJson(item as Map<String, dynamic>))
          .toList(),
      total: json['total'] as int? ?? (json['content'] as List).length,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'content': content.map((item) => item.toJson()).toList(),
      'total': total,
    };
  }
}
