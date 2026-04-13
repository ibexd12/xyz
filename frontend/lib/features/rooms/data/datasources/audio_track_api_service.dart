import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/audio_track_model.dart';
import 'api_service.dart';

class AudioTrackApiService {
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

  Future<List<AudioTrack>> getAudioTracksByVideoId(String videoId) async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse('$baseUrl/api/AudioTrack/video/$videoId'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final audioTracks = (data['data'] as List<dynamic>)
            .map((json) => AudioTrack.fromJson(json))
            .toList();
        return audioTracks;
      }
      return [];
    } catch (e) {
      print('Error fetching audio tracks: $e');
      return [];
    }
  }

  Future<AudioTrack?> uploadAudioTrack({
    required String videoId,
    required String language,
    required String languageName,
    required String filePath,
    bool isDefault = false,
    int bitrate = 128,
  }) async {
    try {
      final token = await _getToken();
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/api/AudioTrack/upload'),
      );

      if (token != null) {
        request.headers['Authorization'] = 'Bearer $token';
      }

      request.fields['VideoId'] = videoId;
      request.fields['Language'] = language;
      request.fields['LanguageName'] = languageName;
      request.fields['IsDefault'] = isDefault.toString();
      request.fields['Bitrate'] = bitrate.toString();

      request.files.add(await http.MultipartFile.fromPath(
        'AudioFile',
        filePath,
      ));

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return AudioTrack.fromJson(data['data']);
      }
      return null;
    } catch (e) {
      print('Error uploading audio track: $e');
      return null;
    }
  }

  Future<bool> deleteAudioTrack(String audioTrackId) async {
    try {
      final headers = await _getHeaders();
      final response = await http.delete(
        Uri.parse('$baseUrl/api/AudioTrack/$audioTrackId'),
        headers: headers,
      );

      return response.statusCode == 200;
    } catch (e) {
      print('Error deleting audio track: $e');
      return false;
    }
  }

  Future<Map<String, String>> getSupportedGttsLanguages() async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse('$baseUrl/api/AudioTrack/supported-languages'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final languages = Map<String, dynamic>.from(data['data'] ?? {});
        return languages.map((key, value) => MapEntry(key, value.toString()));
      }
      return {};
    } catch (e) {
      print('Error fetching gTTS supported languages: $e');
      return {};
    }
  }

  Future<List<Map<String, String>>> getAvailableVideos() async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse('$baseUrl/api/File'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final list = data is List
            ? data
            : (data is Map<String, dynamic> && data['data'] is List
                ? data['data'] as List<dynamic>
                : <dynamic>[]);

        return list.map((item) {
          final map = item as Map<String, dynamic>;
          final id = (map['id'] ?? map['Id'] ?? '').toString();
          final title = (map['title'] ?? map['Title'] ?? 'Untitled').toString();
          return {'id': id, 'title': title};
        }).where((v) => (v['id'] ?? '').isNotEmpty).toList();
      }

      return [];
    } catch (e) {
      print('Error fetching videos: $e');
      return [];
    }
  }

  Future<AudioTrack?> generateGttsAudioTrack({
    required String videoId,
    required String language,
    required String text,
    bool isDefault = false,
    int bitrate = 128,
  }) async {
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse('$baseUrl/api/AudioTrack/generate-gtts'),
        headers: headers,
        body: json.encode({
          'videoId': videoId,
          'language': language,
          'text': text,
          'isDefault': isDefault,
          'bitrate': bitrate,
        }),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['data'] != null) {
          return AudioTrack.fromJson(data['data']);
        }
      }

      return null;
    } catch (e) {
      print('Error generating gTTS audio track: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>> generateGttsAudioTracksFromSubtitles({
    required String videoId,
    required List<String> languages,
    bool isDefault = false,
    int bitrate = 128,
  }) async {
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse('$baseUrl/api/AudioTrack/generate-gtts-auto'),
        headers: headers,
        body: json.encode({
          'videoId': videoId,
          'languages': languages,
          'isDefault': isDefault,
          'bitrate': bitrate,
        }),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final payload = (data['data'] is Map<String, dynamic>)
            ? data['data'] as Map<String, dynamic>
            : <String, dynamic>{};

        final generated = (payload['generatedTracks'] as List<dynamic>? ?? [])
            .map((json) => AudioTrack.fromJson(json as Map<String, dynamic>))
            .toList();

        final failed = (payload['failedLanguages'] as List<dynamic>? ?? [])
            .map((e) => e.toString())
            .toList();

        return {
          'success': data['success'] == true,
          'message': data['message']?.toString() ?? '',
          'generatedTracks': generated,
          'failedLanguages': failed,
        };
      }

      return {
        'success': false,
        'message': 'Request failed (${response.statusCode})',
        'generatedTracks': <AudioTrack>[],
        'failedLanguages': <String>[],
      };
    } catch (e) {
      print('Error auto-generating gTTS audio tracks: $e');
      return {
        'success': false,
        'message': e.toString(),
        'generatedTracks': <AudioTrack>[],
        'failedLanguages': <String>[],
      };
    }
  }

  Future<List<AudioTrack>> getGTtsAudioTracksByVideoId(String videoId) async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse('$baseUrl/api/AudioTrack/gtts/video/$videoId'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['data'] != null) {
          final audioTracks = (data['data'] as List<dynamic>)
              .map((json) => AudioTrack.fromJson(json))
              .toList();
          return audioTracks;
        }
      }
      return [];
    } catch (e) {
      print('Error fetching gTTS audio tracks: $e');
      return [];
    }
  }

  Future<bool> deleteGTtsAudioTrack(String audioTrackId) async {
    try {
      final headers = await _getHeaders();
      final response = await http.delete(
        Uri.parse('$baseUrl/api/AudioTrack/gtts/$audioTrackId'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['success'] == true;
      }
      return false;
    } catch (e) {
      print('Error deleting gTTS audio track: $e');
      return false;
    }
  }
}
