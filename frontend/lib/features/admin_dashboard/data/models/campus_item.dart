/// Campus Item Model
class CampusItem {
  final String id;
  final String name;
  final String location;
  final String? description;
  final int userCount;
  final int contentCount;
  final bool isActive;
  final DateTime createdAt;
  final DateTime? updatedAt;

  CampusItem({
    required this.id,
    required this.name,
    required this.location,
    this.description,
    required this.userCount,
    required this.contentCount,
    required this.isActive,
    required this.createdAt,
    this.updatedAt,
  });

  factory CampusItem.fromJson(Map<String, dynamic> json) {
    return CampusItem(
      id: json['id'] as String,
      name: json['name'] as String,
      location: json['location'] as String,
      description: json['description'] as String?,
      userCount: json['userCount'] as int? ?? 0,
      contentCount: json['contentCount'] as int? ?? 0,
      isActive: json['isActive'] as bool? ?? true,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'location': location,
      'description': description,
      'userCount': userCount,
      'contentCount': contentCount,
      'isActive': isActive,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }

  String get statusString => isActive ? 'Active' : 'Inactive';
}
