import 'dart:convert';
// import 'dart:math'; // Unused
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/room_model.dart';
import 'api_service.dart';

class RoomApiService {
  final String baseUrl = ApiService.baseUrl;
  final _secureStorage = const FlutterSecureStorage();

  Future<String?> _getToken() async {
    return await _secureStorage.read(key: 'access_token');
  }

  Future<Map<String, String>> _getHeaders() async {
    final token = await _getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Future<List<ActiveRoom>> getActiveRooms() async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse('$baseUrl/api/Room/active'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final rooms = (data['data'] as List<dynamic>)
            .map((json) => ActiveRoom.fromJson(json))
            .toList();
        return rooms;
      }
      return [];
    } catch (e) {
      // Debug print removed
      return [];
    }
  }

  Future<List<ActiveRoom>> getPublicRooms() async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse('$baseUrl/api/Room/public'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final rooms = (data['data'] as List<dynamic>)
            .map((json) => ActiveRoom.fromJson(json))
            .toList();
        return rooms;
      }
      return [];
    } catch (e) {
      // Debug print removed
      return [];
    }
  }

  Future<Room?> createRoom(String name, String videoId, int maxMembers, {String roomType = 'private'}) async {
    try {
      final headers = await _getHeaders();
      
      final response = await http.post(
        Uri.parse('$baseUrl/api/Room'),
        headers: headers,
        body: json.encode({
          'name': name,
          'videoId': videoId,
          'maxMembers': maxMembers,
          'roomType': roomType,
        }),
      );

      // Debug print removed
      // Debug print removed

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = json.decode(response.body);
        // Handle both wrapped and unwrapped responses
        if (data is Map<String, dynamic> && data.containsKey('data')) {
          return Room.fromJson(data['data']);
        } else {
          return Room.fromJson(data);
        }
      }
      return null;
    } catch (e) {
      // Debug print removed
      return null;
    }
  }

  Future<Room?> joinRoom({String? roomId, String? inviteCode}) async {
    try {
      final headers = await _getHeaders();
      
      // Use the correct endpoint based on whether we have roomId or inviteCode
      if (roomId != null && roomId.isNotEmpty) {
        final response = await http.post(
          Uri.parse('$baseUrl/api/Room/$roomId/join'),
          headers: headers,
        );

        if (response.statusCode == 200) {
          // Get room details after joining
          final roomResponse = await http.get(
            Uri.parse('$baseUrl/api/Room/$roomId'),
            headers: headers,
          );
          if (roomResponse.statusCode == 200) {
            final data = json.decode(roomResponse.body);
            return Room.fromJson(data);
          }
        }
      } else if (inviteCode != null && inviteCode.isNotEmpty) {
        print('🔑 Joining room with invite code: $inviteCode');
        final response = await http.post(
          Uri.parse('$baseUrl/api/Room/join-by-code'),
          headers: headers,
          body: json.encode({
            'inviteCode': inviteCode,
          }),
        );

        print('📡 Join by code response status: ${response.statusCode}');
        print('📡 Join by code response body: ${response.body}');

        if (response.statusCode == 200) {
          // Parse the ApiResponse wrapper
          final apiResponse = json.decode(response.body);
          
          // Extract roomId from the nested data structure
          // Response structure: { success, message, data: { roomId, userId, ... } }
          final memberData = apiResponse['data'];
          final roomId = memberData['roomId'];
          
          print('✅ Successfully joined room, roomId: $roomId');
          
          // Fetch full room details
          final roomResponse = await http.get(
            Uri.parse('$baseUrl/api/Room/$roomId'),
            headers: headers,
          );
          
          print('📡 Room details response status: ${roomResponse.statusCode}');
          
          if (roomResponse.statusCode == 200) {
            final data = json.decode(roomResponse.body);
            return Room.fromJson(data);
          }
        } else {
          print('❌ Join by code failed with status: ${response.statusCode}');
          print('❌ Error body: ${response.body}');
        }
      }
      
      return null;
    } catch (e) {
      // Debug print removed
      return null;
    }
  }

  Future<bool> updateRoomSyncState(
      String roomId, double position, bool isPlaying, double speed) async {
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse('$baseUrl/api/Room/$roomId/sync'),
        headers: headers,
        body: json.encode({
          'position': position,
          'isPlaying': isPlaying,
          'speed': speed,
        }),
      );

      return response.statusCode == 200;
    } catch (e) {
      // Debug print removed
      return false;
    }
  }

  Future<bool> removeMember(String roomId, String memberUserId) async {
    try {
      final headers = await _getHeaders();
      final response = await http.delete(
        Uri.parse('$baseUrl/api/Room/$roomId/members/$memberUserId'),
        headers: headers,
      );

      return response.statusCode == 200;
    } catch (e) {
      // Debug print removed
      return false;
    }
  }

  Future<bool> sendMessage(String roomId, RoomMessage message) async {
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse('$baseUrl/api/Room/$roomId/messages'),
        headers: headers,
        body: json.encode(message.toJson()),
      );

      return response.statusCode == 200;
    } catch (e) {
      // Debug print removed
      return false;
    }
  }

  Future<List<RoomMessage>> getRoomMessages(String roomId,
      {int limit = 50}) async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse('$baseUrl/api/Room/$roomId/messages?limit=$limit'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final messages = (data['data'] as List<dynamic>)
            .map((json) => RoomMessage.fromJson(json))
            .toList();
        return messages;
      }
      return [];
    } catch (e) {
      // Debug print removed
      return [];
    }
  }

  Future<Room?> getRoomById(String roomId) async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse('$baseUrl/api/Room/$roomId'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return Room.fromJson(data['data']);
      }
      return null;
    } catch (e) {
      // Debug print removed
      return null;
    }
  }

  Future<bool> leaveRoom(String roomId) async {
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse('$baseUrl/api/Room/$roomId/leave'),
        headers: headers,
      );

      return response.statusCode == 200;
    } catch (e) {
      // Debug print removed
      return false;
    }
  }

  Future<bool> updateRoomVideo(String roomId, String videoId) async {
    try {
      final headers = await _getHeaders();
      final response = await http.put(
        Uri.parse('$baseUrl/api/Room/$roomId/video'),
        headers: headers,
        body: json.encode({
          'videoId': videoId,
        }),
      );

      return response.statusCode == 200;
    } catch (e) {
      print('❌ Error updating room video: $e');
      return false;
    }
  }
}
