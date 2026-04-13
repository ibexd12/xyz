import 'content_item.dart';

/// Content List Response with pagination
class ContentListResponse {
  final List<ContentItem> content;
  final int total;
  final int page;
  final int pageSize;
  final int totalPages;

  ContentListResponse({
    required this.content,
    required this.total,
    required this.page,
    required this.pageSize,
    required this.totalPages,
  });

  factory ContentListResponse.fromJson(Map<String, dynamic> json) {
    return ContentListResponse(
      content: (json['content'] as List<dynamic>)
          .map((item) => ContentItem.fromJson(item as Map<String, dynamic>))
          .toList(),
      total: json['total'] as int,
      page: json['page'] as int,
      pageSize: json['pageSize'] as int,
      totalPages: json['totalPages'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'content': content.map((item) => item.toJson()).toList(),
      'total': total,
      'page': page,
      'pageSize': pageSize,
      'totalPages': totalPages,
    };
  }
}
