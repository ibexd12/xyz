import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/subtitle_model.dart';
import 'api_service.dart';

class SubtitleApiService {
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

  Future<List<Subtitle>> getSubtitlesByVideoId(String videoId) async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse('$baseUrl/api/Subtitle/video/$videoId'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final subtitles = (data['data'] as List<dynamic>)
            .map((json) => Subtitle.fromJson(json))
            .toList();
        return subtitles;
      }
      return [];
    } catch (e) {
      print('Error fetching subtitles: $e');
      return [];
    }
  }

  Future<Subtitle?> uploadSubtitle({
    required String videoId,
    required String language,
    required String languageName,
    required String filePath,
    bool isDefault = false,
  }) async {
    try {
      final token = await _getToken();
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/api/Subtitle/upload'),
      );

      if (token != null) {
        request.headers['Authorization'] = 'Bearer $token';
      }

      request.fields['VideoId'] = videoId;
      request.fields['Language'] = language;
      request.fields['LanguageName'] = languageName;
      request.fields['IsDefault'] = isDefault.toString();

      request.files.add(await http.MultipartFile.fromPath(
        'SubtitleFile',
        filePath,
      ));

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return Subtitle.fromJson(data['data']);
      }
      return null;
    } catch (e) {
      print('Error uploading subtitle: $e');
      return null;
    }
  }

  Future<bool> deleteSubtitle(String subtitleId) async {
    try {
      final headers = await _getHeaders();
      final response = await http.delete(
        Uri.parse('$baseUrl/api/Subtitle/$subtitleId'),
        headers: headers,
      );

      return response.statusCode == 200;
    } catch (e) {
      print('Error deleting subtitle: $e');
      return false;
    }
  }

  // Get subtitles for a video (alias for getSubtitlesByVideoId)
  Future<List<Subtitle>> getSubtitlesForVideo(String videoId) async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse('$baseUrl/api/Subtitle/video/$videoId'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final subtitles = (data['data'] as List<dynamic>)
            .map((json) => Subtitle.fromJson(json))
            .toList();
        return subtitles;
      }
      return [];
    } catch (e) {
      print('Error fetching subtitles: $e');
      return [];
    }
  }

  // Download subtitle content using API endpoint
  Future<String> downloadSubtitle(String subtitleId) async {
    try {
      print('📥 Downloading subtitle ID: $subtitleId');
      
      final response = await http.get(
        Uri.parse('$baseUrl/api/Subtitle/$subtitleId/download'),
      );

      if (response.statusCode == 200) {
        print('✅ Subtitle downloaded successfully (${response.body.length} characters)');
        return response.body;
      } else {
        print('❌ Download failed with status: ${response.statusCode}');
        print('❌ Response: ${response.body}');
        throw Exception('Failed to download subtitle: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error downloading subtitle: $e');
      rethrow;
    }
  }
}
