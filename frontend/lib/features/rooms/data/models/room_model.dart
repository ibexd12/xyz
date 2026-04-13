class Room {
  final String id;
  final String name;
  final String hostUserId;
  final String hostUserName;
  final String videoId;
  final String videoTitle;
  final String videoUrl;
  final String thumbnailUrl;
  final int videoDuration; // Video duration in seconds from database
  final DateTime createdAt;
  final bool isActive;
  final String inviteCode;
  final int maxMembers;
  final double currentPosition;
  final bool isPlaying;
  final double playbackSpeed;
  final String roomType;
  final bool isPublic;
  final List<RoomMember> members;

  Room({
    required this.id,
    required this.name,
    required this.hostUserId,
    required this.hostUserName,
    required this.videoId,
    required this.videoTitle,
    required this.videoUrl,
    required this.thumbnailUrl,
    this.videoDuration = 0, // Default to 0 if not provided
    required this.createdAt,
    required this.isActive,
    required this.inviteCode,
    required this.maxMembers,
    required this.currentPosition,
    required this.isPlaying,
    required this.playbackSpeed,
    this.roomType = 'private',
    this.isPublic = false,
    required this.members,
  });

  factory Room.fromJson(Map<String, dynamic> json) {
    return Room(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      hostUserId: json['hostUserId'] ?? '',
      hostUserName: json['hostUserName'] ?? '',
      videoId: json['videoId'] ?? '',
      videoTitle: json['videoTitle'] ?? '',
      videoUrl: json['videoUrl'] ?? '',
      thumbnailUrl: json['thumbnailUrl'] ?? '',
      videoDuration: json['videoDuration'] ?? 0, // Parse video duration from backend
      createdAt: DateTime.parse(json['createdAt']),
      isActive: json['isActive'] ?? false,
      inviteCode: json['inviteCode'] ?? '',
      maxMembers: json['maxMembers'] ?? 10,
      currentPosition: (json['currentPosition'] ?? 0).toDouble(),
      isPlaying: json['isPlaying'] ?? false,
      playbackSpeed: (json['playbackSpeed'] ?? 1.0).toDouble(),
      roomType: json['roomType'] ?? 'private',
      isPublic: json['isPublic'] ?? false,
      members: (json['members'] as List<dynamic>?)
              ?.map((m) => RoomMember.fromJson(m))
              .toList() ??
          [],
    );
  }
}

class ActiveRoom {
  final String id;
  final String name;
  final String hostUserName;
  final String videoTitle;
  final String thumbnailUrl;
  final int currentMembers;
  final int maxMembers;
  final String inviteCode;
  final String roomType;
  final bool isPublic;

  ActiveRoom({
    required this.id,
    required this.name,
    required this.hostUserName,
    required this.videoTitle,
    required this.thumbnailUrl,
    required this.currentMembers,
    required this.maxMembers,
    required this.inviteCode,
    this.roomType = 'private',
    this.isPublic = false,
  });

  factory ActiveRoom.fromJson(Map<String, dynamic> json) {
    return ActiveRoom(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      hostUserName: json['hostUserName'] ?? '',
      videoTitle: json['videoTitle'] ?? '',
      thumbnailUrl: json['thumbnailUrl'] ?? '',
      currentMembers: json['currentMembers'] ?? 0,
      maxMembers: json['maxMembers'] ?? 10,
      inviteCode: json['inviteCode'] ?? '',
      roomType: json['roomType'] ?? 'private',
      isPublic: json['isPublic'] ?? false,
    );
  }
}

class RoomMember {
  final String id;
  final String userId;
  final String userName;
  final String roomId;
  final DateTime joinedAt;
  final bool isHost;

  RoomMember({
    required this.id,
    required this.userId,
    required this.userName,
    required this.roomId,
    required this.joinedAt,
    required this.isHost,
  });

  factory RoomMember.fromJson(Map<String, dynamic> json) {
    return RoomMember(
      id: json['id'] ?? '',
      userId: json['userId'] ?? '',
      userName: json['userName'] ?? '',
      roomId: json['roomId'] ?? '',
      joinedAt: DateTime.parse(json['joinedAt']),
      isHost: json['isHost'] ?? false,
    );
  }
}

class RoomMessage {
  final String id;
  final String roomId;
  final String userId;
  final String userName;
  final String messageType; // text, emoji, voice, system
  final String? content;
  final String? voiceUrl;
  final String? replyToMessageId;
  final String? replyToUserName;
  final String? replyToContent;
  final DateTime createdAt;

  RoomMessage({
    required this.id,
    required this.roomId,
    required this.userId,
    required this.userName,
    required this.messageType,
    this.content,
    this.voiceUrl,
    this.replyToMessageId,
    this.replyToUserName,
    this.replyToContent,
    required this.createdAt,
  });

  factory RoomMessage.fromJson(Map<String, dynamic> json) {
    return RoomMessage(
      id: json['id'] ?? '',
      roomId: json['roomId'] ?? '',
      userId: json['userId'] ?? '',
      userName: json['userName'] ?? '',
      messageType: json['messageType'] ?? 'text',
      content: json['content'],
      voiceUrl: json['voiceUrl'],
      replyToMessageId: json['replyToMessageId'],
      replyToUserName: json['replyToUserName'],
      replyToContent: json['replyToContent'],
      createdAt: DateTime.parse(json['createdAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'messageType': messageType,
      'content': content,
      'voiceUrl': voiceUrl,
      'replyToMessageId': replyToMessageId,
      'replyToUserName': replyToUserName,
      'replyToContent': replyToContent,
    };
  }
}
