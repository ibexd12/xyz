import 'campus_item.dart';

/// Campus List Response
class CampusListResponse {
  final List<CampusItem> campuses;
  final int total;

  CampusListResponse({required this.campuses, required this.total});

  factory CampusListResponse.fromJson(Map<String, dynamic> json) {
    // Handle both array response and object with campuses property
    if (json is List) {
      return CampusListResponse(
        campuses: (json as List<dynamic>)
            .map((item) => CampusItem.fromJson(item as Map<String, dynamic>))
            .toList(),
        total: (json as List).length,
      );
    }

    return CampusListResponse(
      campuses: (json['campuses'] as List<dynamic>)
          .map((item) => CampusItem.fromJson(item as Map<String, dynamic>))
          .toList(),
      total: json['total'] as int? ?? (json['campuses'] as List).length,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'campuses': campuses.map((item) => item.toJson()).toList(),
      'total': total,
    };
  }
}
