import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/hls_video_info.dart';

/// Service for HLS API communication
class HLSApiService {
  final String baseUrl;
  final http.Client client;

  HLSApiService({
    required this.baseUrl,
    http.Client? client,
  }) : client = client ?? http.Client();

  /// Get transcoding status and progress for a video
  /// GET /api/hls/status/{videoId}
  Future<HLSVideoInfo> getTranscodingStatus(String videoId) async {
    try {
      final response = await client.get(
        Uri.parse('$baseUrl/api/hls/status/$videoId'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return HLSVideoInfo.fromJson(data);
      } else if (response.statusCode == 404) {
        throw Exception('Video not found');
      } else {
        throw Exception('Failed to get transcoding status: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error getting transcoding status: $e');
    }
  }

  /// Get available quality variants for a video
  /// GET /api/hls/qualities/{videoId}
  Future<List<QualityOption>> getAvailableQualities(String videoId) async {
    try {
      final response = await client.get(
        Uri.parse('$baseUrl/api/hls/qualities/$videoId'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final qualities = (data['qualities'] as List)
            .map((q) => QualityOption.fromJson(q))
            .toList();
        return qualities;
      } else if (response.statusCode == 404) {
        throw Exception('Video not found');
      } else {
        throw Exception('Failed to get qualities: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error getting qualities: $e');
    }
  }

  /// Get master playlist URL or fallback video URL
  /// GET /api/hls/playlist/{videoId}
  Future<HLSPlaylistResponse> getMasterPlaylist(String videoId) async {
    try {
      final response = await client.get(
        Uri.parse('$baseUrl/api/hls/playlist/$videoId'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return HLSPlaylistResponse.fromJson(data);
      } else if (response.statusCode == 404) {
        throw Exception('Video not found');
      } else {
        throw Exception('Failed to get playlist: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error getting playlist: $e');
    }
  }

  /// Re-transcode a video (Admin only)
  /// POST /api/hls/retranscode/{videoId}
  Future<Map<String, dynamic>> retranscodeVideo(
    String videoId,
    String authToken,
  ) async {
    try {
      final response = await client.post(
        Uri.parse('$baseUrl/api/hls/retranscode/$videoId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $authToken',
        },
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else if (response.statusCode == 400) {
        final data = jsonDecode(response.body);
        throw Exception(data['message'] ?? 'Bad request');
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        throw Exception('Unauthorized: Admin access required');
      } else {
        throw Exception('Failed to retranscode: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error retranscoding video: $e');
    }
  }

  /// Get queue statistics (Admin only)
  /// GET /api/hls/queue/stats
  Future<Map<String, dynamic>> getQueueStats(String authToken) async {
    try {
      final response = await client.get(
        Uri.parse('$baseUrl/api/hls/queue/stats'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $authToken',
        },
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        throw Exception('Unauthorized: Admin access required');
      } else {
        throw Exception('Failed to get queue stats: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error getting queue stats: $e');
    }
  }

  /// Cancel a transcoding job (Admin only)
  /// POST /api/hls/cancel/{jobId}
  Future<void> cancelTranscodingJob(String jobId, String authToken) async {
    try {
      final response = await client.post(
        Uri.parse('$baseUrl/api/hls/cancel/$jobId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $authToken',
        },
      );

      if (response.statusCode == 200) {
        return;
      } else if (response.statusCode == 400) {
        final data = jsonDecode(response.body);
        throw Exception(data['message'] ?? 'Failed to cancel job');
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        throw Exception('Unauthorized: Admin access required');
      } else {
        throw Exception('Failed to cancel job: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error cancelling job: $e');
    }
  }

  /// Retry a failed transcoding job (Admin only)
  /// POST /api/hls/retry/{jobId}
  Future<void> retryTranscodingJob(String jobId, String authToken) async {
    try {
      final response = await client.post(
        Uri.parse('$baseUrl/api/hls/retry/$jobId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $authToken',
        },
      );

      if (response.statusCode == 200) {
        return;
      } else if (response.statusCode == 400) {
        final data = jsonDecode(response.body);
        throw Exception(data['message'] ?? 'Failed to retry job');
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        throw Exception('Unauthorized: Admin access required');
      } else {
        throw Exception('Failed to retry job: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error retrying job: $e');
    }
  }

  /// Get disk space information (Admin only)
  /// GET /api/hls/maintenance/diskspace
  Future<Map<String, dynamic>> getDiskSpaceInfo(String authToken) async {
    try {
      final response = await client.get(
        Uri.parse('$baseUrl/api/hls/maintenance/diskspace'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $authToken',
        },
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        throw Exception('Unauthorized: Admin access required');
      } else {
        throw Exception('Failed to get disk space info: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error getting disk space info: $e');
    }
  }

  /// Clean up orphaned HLS files (Admin only)
  /// POST /api/hls/maintenance/cleanup
  Future<Map<String, dynamic>> cleanupOrphanedFiles(String authToken) async {
    try {
      final response = await client.post(
        Uri.parse('$baseUrl/api/hls/maintenance/cleanup'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $authToken',
        },
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        throw Exception('Unauthorized: Admin access required');
      } else {
        throw Exception('Failed to cleanup files: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error cleaning up files: $e');
    }
  }

  void dispose() {
    client.close();
  }
}
